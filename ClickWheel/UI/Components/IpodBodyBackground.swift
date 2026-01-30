//
//  IpodBodyBackground.swift
//  ClickWheel
//
//  Created by Tomás Santos on 12/7/25.
//

import SwiftUI

struct IpodBodyBackground: View {
    @EnvironmentObject private var playbackVM: PlaybackViewModel

    var body: some View {
        ZStack {
            let theme = playbackVM.theme

            LinearGradient(
                colors: theme.bodyGradient,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            // Very subtle vignette so edges feel rounded / worn
            RadialGradient(
                colors: [
                    Color.black.opacity(0.18),
                    Color.clear
                ],
                center: .center,
                startRadius: 0,
                endRadius: 450
            )
            .blendMode(.multiply)
            .ignoresSafeArea()

            // Placeholder for future texture (brushed / worn metal)
            // Later you can drop a texture image into Assets
            // and uncomment this:
            /*
            Image("IpodTexture")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
                .opacity(0.35)
                .blendMode(.overlay)
            */
        }
    }
}
