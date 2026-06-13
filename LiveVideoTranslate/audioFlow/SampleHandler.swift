//
//  SampleHandler.swift
//  audioFlow
//
//  Created by Yordan Tuparov on 4.04.26.
//

import ReplayKit
import AVFoundation

class SampleHandler: RPBroadcastSampleHandler {
    
    private var fileHandle: FileHandle?
    private let targetSampleRate: Double = 16000
    private var writeOffset: Int64 = 0
    
    override func broadcastStarted(withSetupInfo setupInfo: [String : NSObject]?) {
        NSLog("BROADCAST STARTED — setting up shared audio file")
        
        guard let url = SharedData.sharedAudioFileURL else {
            NSLog("Failed to get shared audio file URL")
            return
        }
        
        FileManager.default.createFile(atPath: url.path, contents: nil)
        fileHandle = try? FileHandle(forWritingTo: url)
        writeOffset = 0

        SharedData.broadcastAudioWriteOffset = 0
        SharedData.isBroadcastActive = true

        observeStopRequest()

        // Push a cross-process signal so the app starts its poll loop only
        // after the broadcast has already started.
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName("LVT.broadcast.started" as CFString),
            nil, nil, true)
    }

    private func observeStopRequest() {
        let observer = Unmanaged.passUnretained(self).toOpaque()
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            observer,
            { _, observer, _, _, _ in
                guard let observer else { return }
                let handler = Unmanaged<SampleHandler>.fromOpaque(observer).takeUnretainedValue()
                handler.stopRequestedByApp()
            },
            "LVT.broadcast.stopRequest" as CFString,
            nil,
            .deliverImmediately)
    }

    private func stopRequestedByApp() {
        NSLog("[audioFlow] Stop requested by app — finishing broadcast")
        let error = NSError(
            domain: "LiveVideoTranslate",
            code: 0,
            userInfo: [NSLocalizedDescriptionKey: "Translation stopped"])
        finishBroadcastWithError(error)
    }
    
    override func broadcastPaused() {
        NSLog("BROADCAST PAUSED")
    }
    
    override func broadcastResumed() {
        NSLog("BROADCAST RESUMED")
    }
    
    override func broadcastFinished() {
        NSLog("BROADCAST FINISHED")
        SharedData.isBroadcastActive = false
        fileHandle?.closeFile()
        fileHandle = nil

        CFNotificationCenterRemoveEveryObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            Unmanaged.passUnretained(self).toOpaque())

        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName("LVT.broadcast.finished" as CFString),
            nil, nil, true)
    }
    
    private var sampleCount = 0
    
    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        guard sampleBufferType == .audioApp else { return }
        
        guard let data = convertToMono16kInt16(sampleBuffer: sampleBuffer) else {
            NSLog("[audioFlow] convertToMono16kInt16 returned nil")
            return
        }
        guard data.count > 0 else { return }
        
        fileHandle?.seekToEndOfFile()
        fileHandle?.write(data)
        
        writeOffset += Int64(data.count)
        SharedData.broadcastAudioWriteOffset = writeOffset
        
        sampleCount += 1
        if sampleCount % 50 == 0 {
            NSLog("[audioFlow] Written %lld bytes total (%d chunks)", writeOffset, sampleCount)
        }
    }
    
    private var didLogFormat = false
    
    private func convertToMono16kInt16(sampleBuffer: CMSampleBuffer) -> Data? {
        guard let formatDesc = CMSampleBufferGetFormatDescription(sampleBuffer),
              let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(formatDesc) else {
            return nil
        }
        
        let sourceSampleRate = asbd.pointee.mSampleRate
        let sourceChannels = Int(asbd.pointee.mChannelsPerFrame)
        let isFloat = (asbd.pointee.mFormatFlags & kAudioFormatFlagIsFloat) != 0
        let isBigEndian = (asbd.pointee.mFormatFlags & kAudioFormatFlagIsBigEndian) != 0
        let bitsPerChannel = asbd.pointee.mBitsPerChannel
        
        if !didLogFormat {
            didLogFormat = true
            NSLog("[audioFlow] Audio format: rate=%.0f ch=%d float=%d bigEndian=%d bits=%d bytesPerFrame=%d flags=0x%X",
                  sourceSampleRate, sourceChannels, isFloat ? 1 : 0, isBigEndian ? 1 : 0,
                  bitsPerChannel, asbd.pointee.mBytesPerFrame, asbd.pointee.mFormatFlags)
        }
        
        guard let blockBuffer = CMSampleBufferGetDataBuffer(sampleBuffer) else { return nil }
        var length = 0
        var dataPointer: UnsafeMutablePointer<Int8>?
        let status = CMBlockBufferGetDataPointer(
            blockBuffer, atOffset: 0, lengthAtOffsetOut: nil,
            totalLengthOut: &length, dataPointerOut: &dataPointer
        )
        guard status == kCMBlockBufferNoErr, let rawData = dataPointer else { return nil }
        
        let bytesPerFrame = Int(asbd.pointee.mBytesPerFrame)
        guard bytesPerFrame > 0 else { return nil }
        let sourceFrameCount = length / bytesPerFrame
        guard sourceFrameCount > 0 else { return nil }
        
        var monoFloat = [Float](repeating: 0, count: sourceFrameCount)
        
        if isFloat && bitsPerChannel == 32 {
            let floatData = UnsafeRawPointer(rawData).assumingMemoryBound(to: Float.self)
            for i in 0..<sourceFrameCount {
                var sum: Float = 0
                for ch in 0..<sourceChannels {
                    var raw = floatData[i * sourceChannels + ch]
                    if isBigEndian { raw = Float(bitPattern: raw.bitPattern.bigEndian) }
                    sum += raw
                }
                monoFloat[i] = sum / Float(sourceChannels)
            }
        } else if !isFloat && bitsPerChannel == 16 {
            let int16Data = UnsafeRawPointer(rawData).assumingMemoryBound(to: Int16.self)
            for i in 0..<sourceFrameCount {
                var sum: Float = 0
                for ch in 0..<sourceChannels {
                    var raw = int16Data[i * sourceChannels + ch]
                    if isBigEndian { raw = Int16(bigEndian: raw) }
                    sum += Float(raw) / 32768.0
                }
                monoFloat[i] = sum / Float(sourceChannels)
            }
        } else {
            NSLog("Unsupported audio format: float=%d bits=%d", isFloat ? 1 : 0, bitsPerChannel)
            return nil
        }
        
        let ratio = sourceSampleRate / targetSampleRate
        let outputFrameCount = Int(Double(sourceFrameCount) / ratio)
        guard outputFrameCount > 0 else { return nil }
        
        var outputData = Data(capacity: outputFrameCount * MemoryLayout<Int16>.size)
        
        for i in 0..<outputFrameCount {
            let srcIdx = Double(i) * ratio
            let idx0 = Int(srcIdx)
            let idx1 = min(idx0 + 1, sourceFrameCount - 1)
            let frac = Float(srcIdx - Double(idx0))
            
            let sample = monoFloat[idx0] * (1.0 - frac) + monoFloat[idx1] * frac
            var int16Sample = Int16(clamping: Int(sample * 32767.0))
            
            withUnsafeBytes(of: &int16Sample) { bytes in
                outputData.append(contentsOf: bytes)
            }
        }
        
        return outputData
    }
}
