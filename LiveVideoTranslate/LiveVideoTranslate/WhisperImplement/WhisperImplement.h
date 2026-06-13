//
//  WhisperImplement.h
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 8.03.26.
//

#import <Foundation/Foundation.h>

typedef void(^TranscriptionCallback)(NSString * _Nonnull result);
typedef void(^StatusCallback)(BOOL isCapturing);

@interface WhisperImplement : NSObject

@property (nonatomic, assign) BOOL isRealtime;
@property (nonatomic, copy) NSString * _Nonnull languageCode;
@property (nonatomic, copy) TranscriptionCallback onTranscription;
@property (nonatomic, copy) StatusCallback onStatusChange;

- (instancetype)init NS_DESIGNATED_INITIALIZER;
- (void)startCapturing;
- (void)stopCapturing;
- (void)transcribe;
- (void)feedPCMData:(NSData * _Nonnull)data;
- (void)resetBuffer;

@end
