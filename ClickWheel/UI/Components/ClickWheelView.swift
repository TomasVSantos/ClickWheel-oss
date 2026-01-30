//
//  ClickWheelView.swift
//  ClickWheel
//
//  Created by Tomás Santos on 12/7/25.
//

import SwiftUI

struct ClickWheelView: View {
    // State for wheel rotation and haptic ticking
    @State private var lastAngle: CGFloat? = nil
    @State private var accumulatedAngle: CGFloat = 0
    private let tickStep: CGFloat = .pi / 12 // 15 degrees per tick
    var diameter: CGFloat = 220
    @EnvironmentObject private var playbackVM: PlaybackViewModel
    
    var onMenu: () -> Void = {}
    var onCenter: () -> Void = {}
    var onPlayPause: () -> Void = {}
    var onNext: () -> Void = {}
    var onPrevious: () -> Void = {}
    /// +1 for clockwise, -1 for counter-clockwise
    var onScrollTick: (Int) -> Void = { _ in }
    var onScrollEnded: () -> Void = {}

    var body: some View {
        let theme = playbackVM.theme
        let center = diameter / 2
        let innerDiameter = diameter * 0.545 // 120 on a 220 base
        let centerButton = diameter * 0.364 // 80 on a 220 base
        let topPadding = diameter * 0.055 // 12 on a 220 base
        let edgePadding = diameter * 0.073 // 16 on a 220 base
        let iconSize = diameter * 0.082 // 18 on a 220 base
        let labelSize = diameter * 0.055 // 12 on a 220 base
        let dragCenter = CGPoint(x: center, y: center)

        ZStack {
            // Outer wheel
            Circle()
                .fill(theme.wheelOuter)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            // Convert drag location to angle around center
                            let location = value.location
                            let dx = location.x - dragCenter.x
                            let dy = location.y - dragCenter.y
                            let angle = atan2(dy, dx)

                            if let last = lastAngle {
                                var delta = angle - last
                                // Normalize delta to [-pi, pi]
                                if delta > .pi { delta -= 2 * .pi }
                                if delta < -.pi { delta += 2 * .pi }
                                accumulatedAngle += delta

                                // Emit selection ticks per step
                                while abs(accumulatedAngle) >= tickStep {
                                    let dir = accumulatedAngle > 0 ? 1 : -1
                                    Haptics.shared.selectionChanged()
                                    onScrollTick(dir)
                                    accumulatedAngle += (accumulatedAngle > 0 ? -tickStep : tickStep)
                                }
                            }
                            lastAngle = angle
                        }
                        .onEnded { _ in
                            lastAngle = nil
                            accumulatedAngle = 0
                            onScrollEnded()
                        }
                )

            // Inner circle
            Circle()
                .fill(theme.wheelInner)
                .frame(width: innerDiameter, height: innerDiameter)

            // Labels / buttons
            VStack {
                Text("MENU")
                    .font(.system(size: labelSize, weight: .semibold))
                    .foregroundStyle(theme.wheelText)
                    .padding(.top, topPadding)
                    .onTapGesture {
                        Haptics.shared.impact(.rigid)
                        onMenu()
                    }

                Spacer()

                Image(systemName: "playpause.fill")
                    .font(.system(size: iconSize, weight: .semibold))
                    .foregroundStyle(theme.wheelText)
                    .padding(.bottom, topPadding)
                    .onTapGesture {
                        Haptics.shared.impact(.rigid)
                        onPlayPause()
                    }
            }

            HStack {
                Image(systemName: "backward.end.fill")
                    .font(.system(size: iconSize, weight: .semibold))
                    .foregroundStyle(theme.wheelText)
                    .padding(.leading, edgePadding)
                    .onTapGesture {
                        Haptics.shared.impact(.rigid)
                        onPrevious()
                    }

                Spacer()

                Image(systemName: "forward.end.fill")
                    .font(.system(size: iconSize, weight: .semibold))
                    .foregroundStyle(theme.wheelText)
                    .padding(.trailing, edgePadding)
                    .onTapGesture {
                        Haptics.shared.impact(.rigid)
                        onNext()
                    }
            }

            // Center button
            Circle()
                .fill(theme.wheelCenter)
                .frame(width: centerButton, height: centerButton)
                .onTapGesture {
                    Haptics.shared.impact(.rigid)
                    onCenter()
                }
        }
        .frame(width: diameter, height: diameter)
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        ClickWheelView()
    }
    .environmentObject(PlaybackViewModel())
}
