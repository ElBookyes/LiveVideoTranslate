//
//  WhisperImplement.m
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 8.03.26.
//

#import <Foundation/Foundation.h>
#import "WhisperImplement.h"
#import <AudioToolbox/AudioToolbox.h>
#import <AVFoundation/AVFoundation.h>
#import <whisper/whisper.h>

#define NUM_BUFFERS         3
#define NUM_BYTES_PER_BUFFER 16*1024
#define MAX_AUDIO_SEC       30
#define SLIDING_WINDOW_SEC  30
#define SAMPLE_RATE         16000

// Internal state struct — same as the original demo
typedef struct {
    int                 n_samples;
    int16_t *           audioBufferI16;
    float   *           audioBufferF32;
    AudioQueueRef       queue;
    AudioQueueBufferRef buffers[NUM_BUFFERS];
    AudioStreamBasicDescription dataFormat;
    struct whisper_context * ctx;
    BOOL                isCapturing;
    BOOL                isRealtime;
    BOOL                isTranscribing;
    void *              bridge; // __bridge reference back to WhisperImplement
} StateInp;

// Forward declare the callback
void AudioInputCallback(void * inUserData,
                        AudioQueueRef inAQ,
                        AudioQueueBufferRef inBuffer,
                        const AudioTimeStamp * inStartTime,
                        UInt32 inNumberPacketDescriptions,
                        const AudioStreamPacketDescription * inPacketDescs);

@implementation WhisperImplement {
    StateInp _stateInp;
    const char * _vadModelPath;
    NSString * _vadPathString;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _languageCode = @"en";
        [self loadModel];
        [self setupAudioSession];
        [self setupAudioFormat:&_stateInp.dataFormat];

        _stateInp.n_samples      = 0;
        _stateInp.isCapturing    = false;
        _stateInp.isRealtime     = false;
        _stateInp.isTranscribing = false;
        _stateInp.audioBufferI16 = malloc(MAX_AUDIO_SEC * SAMPLE_RATE * sizeof(int16_t));
        _stateInp.audioBufferF32 = malloc(MAX_AUDIO_SEC * SAMPLE_RATE * sizeof(float));
    }
    return self;
}

- (void)loadModel {
    NSString *modelPath = [[NSBundle mainBundle] pathForResource:@"ggml-small" ofType:@"bin"];
    if (!modelPath || ![[NSFileManager defaultManager] fileExistsAtPath:modelPath]) {
        NSLog(@"Model not found");
        return;
    }
    struct whisper_context_params cparams = whisper_context_default_params();
#if TARGET_OS_SIMULATOR
    cparams.use_gpu = false;
#endif
    _stateInp.ctx = whisper_init_from_file_with_params([modelPath UTF8String], cparams);
    if (!_stateInp.ctx) NSLog(@"Failed to load model");
    
    // Load VAD model path - whisper.cpp uses it via whisper_full_params
    NSString *vadPath = [[NSBundle mainBundle] pathForResource:@"ggml-silero-v6.2.0" ofType:@"bin"];
    if (!vadPath || ![[NSFileManager defaultManager] fileExistsAtPath:vadPath]) {
        NSLog(@"VAD model not found - transcription will work without VAD");
    } else {
        NSLog(@"Loading VAD model from %@", vadPath);
        _vadPathString = vadPath;
        _vadModelPath = [_vadPathString UTF8String];
    }
}

- (void)setupAudioSession {
    NSError *error = nil;
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayAndRecord
                                     withOptions:AVAudioSessionCategoryOptionDefaultToSpeaker
                                           error:&error];
    [[AVAudioSession sharedInstance] setActive:YES error:&error];
}

- (void)setupAudioFormat:(AudioStreamBasicDescription *)format {
    format->mSampleRate       = SAMPLE_RATE;
    format->mFormatID         = kAudioFormatLinearPCM;
    format->mFramesPerPacket  = 1;
    format->mChannelsPerFrame = 1;
    format->mBytesPerFrame    = 2;
    format->mBytesPerPacket   = 2;
    format->mBitsPerChannel   = 16;
    format->mReserved         = 0;
    format->mFormatFlags      = kLinearPCMFormatFlagIsSignedInteger;
}

// MARK: - Capture Control

- (void)startCapturing {
    _stateInp.n_samples = 0;
    _stateInp.bridge    = (__bridge void *)(self);

    OSStatus status = AudioQueueNewInput(
        &_stateInp.dataFormat,
        AudioInputCallback,
        &_stateInp,
        CFRunLoopGetCurrent(),
        kCFRunLoopCommonModes,
        0,
        &_stateInp.queue
    );

    if (status == 0) {
        for (int i = 0; i < NUM_BUFFERS; i++) {
            AudioQueueAllocateBuffer(_stateInp.queue, NUM_BYTES_PER_BUFFER, &_stateInp.buffers[i]);
            AudioQueueEnqueueBuffer(_stateInp.queue, _stateInp.buffers[i], 0, NULL);
        }
        _stateInp.isCapturing = true;
        status = AudioQueueStart(_stateInp.queue, NULL);
    }

    if (status != 0) [self stopCapturing];
    else if (self.onStatusChange) self.onStatusChange(YES);
}

- (void)stopCapturing {
    _stateInp.isCapturing = false;
    AudioQueueStop(_stateInp.queue, true);
    for (int i = 0; i < NUM_BUFFERS; i++) {
        AudioQueueFreeBuffer(_stateInp.queue, _stateInp.buffers[i]);
    }
    AudioQueueDispose(_stateInp.queue, true);
    if (self.onStatusChange) self.onStatusChange(NO);
}

// MARK: - Transcription

- (void)transcribe {
    if (_stateInp.isTranscribing) return;

    NSLog(@"Processing %d samples", _stateInp.n_samples);
    _stateInp.isTranscribing = true;

    NSString *langCode = self.languageCode.length ? self.languageCode : @"en";

    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        
        // In realtime mode, only process last MAX_AUDIO_SEC of audio
        int samplesToProcess = self->_stateInp.n_samples;
        int offset = 0;
        if (self->_stateInp.isRealtime) {
            int maxSamples = MAX_AUDIO_SEC * SAMPLE_RATE;
            if (samplesToProcess > maxSamples) {
                offset = samplesToProcess - maxSamples;
                samplesToProcess = maxSamples;
            }
        }
        
        // Convert I16 → F32
        for (int i = 0; i < self->_stateInp.n_samples; i++) {
            self->_stateInp.audioBufferF32[i] = (float)self->_stateInp.audioBufferI16[i] / 32768.0f;
        }

        struct whisper_full_params params = whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
        const int max_threads = MIN(8, (int)[[NSProcessInfo processInfo] processorCount]);

        params.print_realtime   = true;
        params.vad              = true;
        params.vad_model_path   = self->_vadModelPath;
        params.print_progress   = false;
        params.print_timestamps = true;
        params.print_special    = false;
        params.translate        = false;
        params.language         = [langCode UTF8String];
        params.n_threads        = max_threads;
        params.offset_ms        = 0;
        params.no_context       = true;
        params.single_segment   = self->_stateInp.isRealtime;
        params.no_timestamps    = self->_stateInp.isRealtime;
        params.tdrz_enable      = false;

        if (whisper_full(self->_stateInp.ctx, params, self->_stateInp.audioBufferF32, samplesToProcess) != 0) {
            NSLog(@"Failed to run the model");
            dispatch_async(dispatch_get_main_queue(), ^{
                if (self.onTranscription) self.onTranscription(@"Failed to run the model");
                self->_stateInp.isTranscribing = false;
            });
            return;
        }

        NSMutableString *result = [NSMutableString string];
        int n_segments = whisper_full_n_segments(self->_stateInp.ctx);
        for (int i = 0; i < n_segments; i++) {
            const char *text = whisper_full_get_segment_text(self->_stateInp.ctx, i);
            [result appendString:[NSString stringWithUTF8String:text]];
        }

        NSString *trimmed = [result stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];

        dispatch_async(dispatch_get_main_queue(), ^{
            if (self.onTranscription && trimmed.length > 0) self.onTranscription(result);
            self->_stateInp.isTranscribing = false;
        });
    });
}

// MARK: - Broadcast Audio Feed

- (void)resetBuffer {
    _stateInp.n_samples = 0;
    _stateInp.isTranscribing = false;
    NSLog(@"Audio buffer reset");
}

- (void)feedPCMData:(NSData *)data {
    if (data.length == 0) return;
    
    int sampleCount = (int)(data.length / sizeof(int16_t));
    const int16_t *samples = (const int16_t *)data.bytes;
    
    if (_stateInp.n_samples + sampleCount > SLIDING_WINDOW_SEC * SAMPLE_RATE) {
        int overflow = (_stateInp.n_samples + sampleCount) - (SLIDING_WINDOW_SEC * SAMPLE_RATE);
        memmove(_stateInp.audioBufferI16,
                _stateInp.audioBufferI16 + overflow,
                (_stateInp.n_samples - overflow) * sizeof(int16_t));
        _stateInp.n_samples -= overflow;
    }
    
    memcpy(_stateInp.audioBufferI16 + _stateInp.n_samples, samples, sampleCount * sizeof(int16_t));
    _stateInp.n_samples += sampleCount;
    
    NSLog(@"Fed %d broadcast samples (total buffer: %d, isTranscribing: %d)",
          sampleCount, _stateInp.n_samples, _stateInp.isTranscribing);
}

- (void)setIsRealtime:(BOOL)isRealtime {
    _isRealtime = isRealtime;
    _stateInp.isRealtime = isRealtime;
}

- (void)dealloc {
    if (_stateInp.isCapturing) [self stopCapturing];
    if (_stateInp.ctx) whisper_free(_stateInp.ctx);
    free(_stateInp.audioBufferI16);
    free(_stateInp.audioBufferF32);
}

@end

// MARK: - Audio Callback (identical to original demo)

void AudioInputCallback(void * inUserData,
                        AudioQueueRef inAQ,
                        AudioQueueBufferRef inBuffer,
                        const AudioTimeStamp * inStartTime,
                        UInt32 inNumberPacketDescriptions,
                        const AudioStreamPacketDescription * inPacketDescs)
{
    StateInp *stateInp = (StateInp *)inUserData;

    if (!stateInp->isCapturing) {
        NSLog(@"Not capturing, ignoring audio");
        return;
    }

    const int n = inBuffer->mAudioDataByteSize / 2;
    NSLog(@"Captured %d new samples", n);

//    if (stateInp->n_samples + n > MAX_AUDIO_SEC * SAMPLE_RATE) {
//        NSLog(@"Too much audio data, ignoring");
//        dispatch_async(dispatch_get_main_queue(), ^{
//            WhisperImplement *bridge = (__bridge WhisperImplement *)(stateInp->bridge);
//            [bridge stopCapturing];
//        });
//        return;
//    }
    
    if (stateInp->n_samples + n > SLIDING_WINDOW_SEC * SAMPLE_RATE) {
        // Shift the buffer left — drop the oldest audio, keep the newest
        int overflow = (stateInp->n_samples + n) - (SLIDING_WINDOW_SEC * SAMPLE_RATE);
        memmove(stateInp->audioBufferI16,
                stateInp->audioBufferI16 + overflow,
                (stateInp->n_samples - overflow) * sizeof(int16_t));
        stateInp->n_samples -= overflow;
        NSLog(@"Sliding window: dropped %d old samples", overflow);
    }

    for (int i = 0; i < n; i++) {
        stateInp->audioBufferI16[stateInp->n_samples + i] = ((short *)inBuffer->mAudioData)[i];
    }
    stateInp->n_samples += n;

    // Keep the conveyor belt running
    AudioQueueEnqueueBuffer(stateInp->queue, inBuffer, 0, NULL);

    if (stateInp->isRealtime) {
        dispatch_async(dispatch_get_main_queue(), ^{
            WhisperImplement *bridge = (__bridge WhisperImplement *)(stateInp->bridge);
            [bridge transcribe];
        });
    }
}
