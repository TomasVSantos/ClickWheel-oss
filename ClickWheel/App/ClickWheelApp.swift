//
//  ClickWheelApp.swift
//  ClickWheel
//
//  Created by Tomás Santos on 12/7/25.
//

import SwiftUI

@main
struct ClickWheelApp: App {
    @StateObject private var playbackVM = PlaybackViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(playbackVM)
                .onAppear {
                    playbackVM.setup()
                }
        }
    }
}
