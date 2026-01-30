//
//  ArtworkView.swift
//  ClickWheel
//
//  Created by Codex on 2/22/24.
//

import SwiftUI
import MusicKit

struct LibraryArtworkView: View {
    let artwork: Artwork?
    let url: URL?
    var size: CGFloat = 44
    var cornerRadius: CGFloat = 6
    var placeholderColors: [Color] = [Color(white: 0.22), Color(white: 0.16)]

    init(
        artwork: Artwork?,
        url: URL? = nil,
        size: CGFloat = 44,
        cornerRadius: CGFloat = 6,
        placeholderColors: [Color] = [Color(white: 0.22), Color(white: 0.16)]
    ) {
        self.artwork = artwork
        self.url = url
        self.size = size
        self.cornerRadius = cornerRadius
        self.placeholderColors = placeholderColors
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: placeholderColors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            if let resolvedURL = resolvedURL {
                AsyncImage(url: resolvedURL) { phase in
                    switch phase {
                    case .empty:
                        EmptyView()
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(1, contentMode: .fit)
                    case .failure:
                        EmptyView()
                    @unknown default:
                        EmptyView()
                    }
                }
            } else {
                Image(systemName: "music.note")
                    .font(.title)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }

    private var resolvedURL: URL? {
        if let url { return url }
        if let artwork {
            let dimension = Int(size * 2)
            return artwork.url(width: dimension, height: dimension)
        }
        return nil
    }
}

#Preview {
    LibraryArtworkView(artwork: nil, size: 60)
        .padding()
        .background(Color.black)
}
