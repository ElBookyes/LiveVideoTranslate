//
//  WhisperBridge.h
//  LiveVideoTranslate
//
//  Created by Yordan Tuparov on 8.03.26.
//

#ifndef WhisperBridge_h
#define WhisperBridge_h

#import <Foundation/Foundation.h>

@interface WhisperBridge : NSObject

- (instancetype)initWithModelPath:(NSString *)modelPath;
- (NSString *)transcribeAudio:(float *)samples count:(int)count;
- (void)dealloc;

@end


#endif /* WhisperBridge_h */
