//
//  WhisperBridge.m
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 8.03.26.
//

#import <Foundation/Foundation.h>
#import "WhisperBridge.h"
#import <whisper/whisper.h>

@implementation WhisperBridge {
    struct whisper_context *_ctx;
}

- (instancetype)initWithModelPath:(NSString *)modelPath {
    self = [super init];
    if (self) {
        struct whisper_context_params cparams = whisper_context_default_params();
        _ctx = whisper_init_from_file_with_params([modelPath UTF8String], cparams);
    }
    return self;
}

- (NSString *)transcribeAudio:(float *)samples count:(int)count {
    if (!_ctx || count == 0) return @"";

    struct whisper_full_params params = whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
    params.print_realtime   = false;
    params.print_progress   = false;
    params.print_timestamps = false;
    params.language         = "en";
    params.n_threads        = MIN(8, (int)[[NSProcessInfo processInfo] processorCount]);
    params.no_context       = true;

    if (whisper_full(_ctx, params, samples, count) != 0) {
        return @"Transcription failed";
    }

    NSMutableString *result = [NSMutableString string];
    int n_segments = whisper_full_n_segments(_ctx);
    for (int i = 0; i < n_segments; i++) {
        const char *text = whisper_full_get_segment_text(_ctx, i);
        [result appendString:[NSString stringWithUTF8String:text]];
    }
    return result;
}

- (void)dealloc {
    if (_ctx) whisper_free(_ctx);
}

@end
