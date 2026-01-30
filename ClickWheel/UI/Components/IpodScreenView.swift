//
//  IpodScreenView.swift
//  ClickWheel
//
//  Created by Tomás Santos on 12/7/25.
//

import SwiftUI
import MusicKit
import MarqueeLabel

struct IpodScreenView<Content: View>: View {
    let title: String
    let isNowPlaying: Bool
    let content: () -> Content

    @EnvironmentObject var viewModel: PlaybackViewModel

    var body: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(viewModel.theme.screenBackground)
            .overlay {
                VStack(spacing: 8) {
                    ScreenTitleBar(title: title)

                    if let message = viewModel.accessMessage {
                        AccessStatusBanner(text: message)
                    }

                    if isNowPlaying {
                        NowPlayingScreen()
                    } else {
                        VStack(alignment: .leading, spacing: 0) {
                            content()
                        }
                        .padding(.vertical, 8)
                        .padding(.horizontal, 8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.horizontal, 10)
                .padding(.vertical, 10)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
    }
}

private struct NowPlayingScreen: View {
    @EnvironmentObject var viewModel: PlaybackViewModel

    var body: some View {
        VStack(spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                let artSize: CGFloat = 130
                LibraryArtworkView(
                    artwork: nil,
                    url: viewModel.nowPlayingAlbumCoverURL,
                    size: artSize,
                    cornerRadius: 10
                )

                VStack(alignment: .leading) {
                    HStack(spacing: 4) {
                        if viewModel.nowPlayingContentRating == .explicit {
                            ExplicitBadge()
                        }
                        MarqueeText(
                            text: viewModel.nowPlayingTitle ?? "Not Playing",
                            font: UIFont.preferredFont(forTextStyle: .headline),
                            color: .white
                        )
                        .lineLimit(1)
                    }

                    if let artist = viewModel.nowPlayingArtist, !artist.isEmpty {
                        MarqueeText(
                            text: artist,
                            font: UIFont.systemFont(ofSize: 14),
                            color: .gray
                        )
                        .lineLimit(1)
                    }

                    if let album = viewModel.nowPlayingAlbum, !album.isEmpty {
                        MarqueeText(
                            text: album,
                            font: UIFont.systemFont(ofSize: 14),
                            color: .gray
                        )
                        .lineLimit(1)
                    }
                }
                .frame(maxHeight: artSize, alignment: .topLeading)

                Spacer()
            }
            .padding(.horizontal, 16)
            .frame(alignment: .topLeading)

            Spacer(minLength: 0)

            // Progress bar + times (anchored toward the bottom)
        let barHeight: CGFloat = viewModel.isScrubbing ? 6 : 4
        let accent = viewModel.theme.accentColor
        let barFill = accent
        let barBackground = viewModel.isScrubbing ? accent.opacity(0.35) : accent.opacity(0.18)

            VStack(spacing: 4) {
                RoundedRectangle(cornerRadius: barHeight / 2)
                    .fill(barBackground)
                    .frame(height: barHeight)
                    .overlay(
                        GeometryReader { geo in
                            let p = max(0, min(1, viewModel.playbackProgress))
                            RoundedRectangle(cornerRadius: barHeight / 2)
                                .fill(barFill)
                                .frame(width: geo.size.width * CGFloat(p))
                        }
                    )
                    .animation(.easeInOut(duration: 0.2), value: viewModel.isScrubbing)

                HStack {
                    Text(viewModel.elapsedString)
                        .font(.caption2)
                        .foregroundStyle(.gray)
                    Spacer()
                    Text(viewModel.remainingString)
                        .font(.caption2)
                        .foregroundStyle(.gray)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.vertical, 4)
    }
}

private struct ScreenTitleBar: View {
    let title: String

    var body: some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
            Spacer()
        }
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct AccessStatusBanner: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.vertical, 6)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.red.opacity(0.35))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
