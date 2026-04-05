//
//  SampleHandler.swift
//  audioFlow
//
//  Created by Yordan Tuparov on 4.04.26.
//

import ReplayKit

class SampleHandler: RPBroadcastSampleHandler {

    override func broadcastStarted(withSetupInfo setupInfo: [String : NSObject]?) {
        // User has requested to start the broadcast. Setup info from the UI extension can be supplied but optional.
        NSLog("BROADCAST STARTED YES")
//        testWebHook()
        SharedData.defaultsGroup?.set(502, forKey: SharedData.Keys.testNumber.rawValue)
    }
    
    override func broadcastPaused() {
        // User has requested to pause the broadcast. Samples will stop being delivered.
    }
    
    override func broadcastResumed() {
        // User has requested to resume the broadcast. Samples delivery will resume.
    }
    
    override func broadcastFinished() {
        // User has requested to finish the broadcast.
    }
    
    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        switch sampleBufferType {
        case RPSampleBufferType.video:
            // Handle video sample buffer
            break
        case RPSampleBufferType.audioApp:
            // Handle audio sample buffer for app audio
            break
        case RPSampleBufferType.audioMic:
            // Handle audio sample buffer for mic audio
            break
        @unknown default:
            // Handle other sample buffer types
            fatalError("Unknown type of sample buffer")
        }
    }
    
    func testWebHook() {
        let url = URL(string: "https://webhook.site/f6c912aa-de4a-4478-b34e-d7029edce550")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.httpBody = "Hello from BROADCAST EXTENSION!".data(using: .utf8)
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("Error: \(error)")
            } else {
                print("Success!")
            }
        }.resume()
    }
}
