//
//  MenuViews.swift
//  ClickWheel
//
//  Created by Tomás Santos on 12/8/25.
//

import SwiftUI
import MusicKit
import MarqueeLabel

struct MenuListView<RowContent: View>: View {
    @EnvironmentObject private var playbackVM: PlaybackViewModel
    private let itemCount: Int
    private let selectedIndex: Int
    private var subtitle: String? = nil
    private let rowContent: (Int, Bool) -> RowContent

    init(items: [String], selectedIndex: Int, subtitle: String? = nil) where RowContent == DefaultMenuRow {
        self.itemCount = items.count
        self.selectedIndex = selectedIndex
        self.subtitle = subtitle
        self.rowContent = { idx, isSelected in
            DefaultMenuRow(text: items[idx], isSelected: isSelected)
        }
    }

    init(itemCount: Int, selectedIndex: Int, subtitle: String? = nil, @ViewBuilder rowContent: @escaping (Int, Bool) -> RowContent) {
        self.itemCount = itemCount
        self.selectedIndex = selectedIndex
        self.rowContent = rowContent
    }
    
    private var selectionBackground: some View {
        let gradient = playbackVM.theme.highlightGradient
        return RoundedRectangle(cornerRadius: 5, style: .continuous)
            .fill(
                LinearGradient(
                    colors: gradient,
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .stroke(Color.white.opacity(0.25), lineWidth: 1)
            )
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(alignment: .leading, spacing: 4) {
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.gray)
                            .padding(.horizontal, 10)
                            .padding(.bottom, 6)
                    }

                    if itemCount == 0 {
                        Text("No items")
                            .font(.caption)
                            .foregroundStyle(.gray)
                            .padding(.horizontal, 12)
                    } else {
                        ForEach(0..<itemCount, id: \.self) { idx in
                            rowContent(idx, idx == selectedIndex)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.vertical, 6)
                                .padding(.horizontal, 10)
                                .background {
                                    if idx == selectedIndex {
                                        selectionBackground
                                    }
                                }
                            .id(idx)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollDisabled(true)
            .onChange(of: selectedIndex) { oldValue, newValue in
                guard (0..<itemCount).contains(newValue) else { return }
                withAnimation(.easeInOut(duration: 0.2)) {
                    proxy.scrollTo(newValue, anchor: .center)
                }
            }
            .onAppear {
                guard (0..<itemCount).contains(selectedIndex) else { return }
                proxy.scrollTo(selectedIndex, anchor: .center)
            }
        }
    }
}

struct DefaultMenuRow: View {
    let text: String
    let isSelected: Bool

    var body: some View {
        HStack {
            Text(text)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
            Spacer()
            if isSelected {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.white)
            }
        }
    }
}

struct MainMenuView: View {
    let items: [String]
    let selectedIndex: Int

    var body: some View {
        MenuListView(items: items, selectedIndex: selectedIndex)
    }
}

struct PlaylistsMenuView: View {
    let playlists: [Playlist]
    let selectedIndex: Int

    var body: some View {
        ArtworkMenuListView(
            items: playlists.map {
                ArtworkMenuItem(
                    title: $0.name,
                    subtitle: songCountText(for: $0.tracks?.count ?? 0),
                    artwork: $0.artwork,
                    isExplicit: false,
                    isShuffle: false
                )
            },
            selectedIndex: selectedIndex
        )
    }
}

struct ArtistsMenuView: View {
    let artists: [Artist]
    let selectedIndex: Int
    let songCountProvider: (Artist) -> Int

    var body: some View {
        ArtworkMenuListView(
            items: artists.map {
                ArtworkMenuItem(
                    title: $0.name,
                    subtitle: songCountText(for: songCountProvider($0)),
                    artwork: $0.artwork,
                    isExplicit: false,
                    isShuffle: false
                )
            },
            selectedIndex: selectedIndex
        )
    }
}

struct ArtistAlbumsMenuView: View {
    let artist: Artist
    let albums: [Album]
    let selectedIndex: Int

    var body: some View {
        ArtworkMenuListView(
            items: albums.map {
                ArtworkMenuItem(
                    title: $0.title,
                    subtitle: $0.artistName,
                    artwork: $0.artwork,
                    isExplicit: $0.contentRating == .explicit,
                    isShuffle: false
                )
            },
            selectedIndex: selectedIndex,
            subtitle: artist.name
        )
    }
}

struct AlbumsMenuView: View {
    let albums: [Album]
    let selectedIndex: Int

    var body: some View {
        ArtworkMenuListView(
            items: albums.map {
                ArtworkMenuItem(
                    title: $0.title,
                    subtitle: $0.artistName,
                    artwork: $0.artwork,
                    isExplicit: $0.contentRating == .explicit,
                    isShuffle: false
                )
            },
            selectedIndex: selectedIndex
        )
    }
}

struct SongsMenuView: View {
    let songs: [SongMenuItem]
    let selectedIndex: Int

    var body: some View {
        ArtworkMenuListView(
            items: songs.map {
                ArtworkMenuItem(
                    title: $0.title,
                    subtitle: $0.artistName,
                    artwork: $0.artwork,
                    isExplicit: $0.contentRating == .explicit,
                    isShuffle: false
                )
            },
            selectedIndex: selectedIndex
        )
    }
}

struct SettingsMenuView: View {
    let items: [String]
    let selectedIndex: Int

    var body: some View {
        MenuListView(items: items, selectedIndex: selectedIndex)
    }
}

struct ThemesMenuView: View {
    let themes: [IpodTheme]
    let selectedIndex: Int

    var body: some View {
        MenuListView(itemCount: themes.count, selectedIndex: selectedIndex) { idx, isSelected in
            ThemeRow(theme: themes[idx], isSelected: isSelected)
        }
    }
}

private struct ThemeRow: View {
    let theme: IpodTheme
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            ThemeSwatch(gradient: theme.bodyGradient)
            Text(theme.displayName)
                .font(.body)
                .foregroundStyle(.white)
            Spacer()
            if isSelected {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.white)
            }
        }
    }
}

private struct ThemeSwatch: View {
    let gradient: [Color]

    var body: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(
                LinearGradient(
                    colors: gradient,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 44, height: 44)
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
            )
    }
}

struct TutorialView: View {
    @EnvironmentObject private var playbackVM: PlaybackViewModel

    var body: some View {
        ScrollView(.vertical, showsIndicators: true) {
            VStack(alignment: .leading, spacing: 12) {
                Group {
                    Text("- Spin the wheel to move up/down lists.")
                    Text("- Tap Center to select, Menu to go back.")
                    Text("- Tap Center on Now Playing to start scrubbing, rotate to seek, tap or lift to resume.")
                    Text("- Shuffle Songs starts a fast random queue of your library.")
                }
                .foregroundStyle(.white)
                .font(.subheadline)

                if playbackVM.shouldShowFirstRunHint {
                    Text("Tap Menu to get started.")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 12)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
    }
}

private struct ArtworkMenuListView: View {
    let items: [ArtworkMenuItem]
    let selectedIndex: Int
    var subtitle: String? = nil

    var body: some View {
        MenuListView(
            itemCount: items.count,
            selectedIndex: selectedIndex,
            subtitle: subtitle
        ) { idx, isSelected in
            ArtworkMenuRow(item: items[idx], isSelected: isSelected)
        }
    }
}

private struct ArtworkMenuItem {
    let title: String
    let subtitle: String?
    let artwork: Artwork?
    let isExplicit: Bool
    let isShuffle: Bool
}

struct PlaylistTracksMenuView: View {
    let tracks: [Track]
    let selectedIndex: Int
    var subtitle: String?

    var body: some View {
        let items = buildItems()
        let safeIndex = max(0, min(selectedIndex, max(items.count - 1, 0)))
        return ArtworkMenuListView(
            items: items,
            selectedIndex: safeIndex,
            subtitle: subtitle
        )
    }

    private func buildItems() -> [ArtworkMenuItem] {
        guard !tracks.isEmpty else { return [] }

        var items: [ArtworkMenuItem] = [
            ArtworkMenuItem(
                title: "Shuffle",
                subtitle: nil,
                artwork: nil,
                isExplicit: false,
                isShuffle: true
            )
        ]

        for track in tracks {
            let song = track as? Song
            items.append(
                ArtworkMenuItem(
                    title: track.title,
                    subtitle: track.artistName,
                    artwork: track.artwork,
                    isExplicit: song?.contentRating == .explicit,
                    isShuffle: false
                )
            )
        }
        return items
    }
}

struct AlbumTracksMenuView: View {
    let songs: [Song]
    let selectedIndex: Int
    var subtitle: String?

    var body: some View {
        let items = buildItems()
        let safeIndex = max(0, min(selectedIndex, max(items.count - 1, 0)))
        return ArtworkMenuListView(
            items: items,
            selectedIndex: safeIndex,
            subtitle: subtitle
        )
    }

    private func buildItems() -> [ArtworkMenuItem] {
        guard !songs.isEmpty else { return [] }

        var items: [ArtworkMenuItem] = [
            ArtworkMenuItem(
                title: "Shuffle",
                subtitle: nil,
                artwork: nil,
                isExplicit: false,
                isShuffle: true
            )
        ]

        for song in songs {
            items.append(
                ArtworkMenuItem(
                    title: song.title,
                    subtitle: song.artistName,
                    artwork: song.artwork,
                    isExplicit: song.contentRating == .explicit,
                    isShuffle: false
                )
            )
        }
        return items
    }
}

private struct ArtworkMenuRow: View {
    let item: ArtworkMenuItem
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            if item.isShuffle {
                ShuffleThumbnail()
            } else {
                ArtworkThumbnail(artwork: item.artwork)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    if item.isExplicit {
                        ExplicitBadge()
                    }
                    MarqueeText(
                        text: item.title,
                        font: UIFont.systemFont(ofSize: 16, weight: .semibold),
                        color: .white
                    )
                }

                if let subtitle = item.subtitle {
                    MarqueeText(
                        text: subtitle,
                        font: UIFont.systemFont(ofSize: 14),
                        color: isSelected ? .white : .gray
                    )
                }
            }

            Spacer()

            if isSelected {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.white)
            }
        }
    }
}

private struct ArtworkThumbnail: View {
    let artwork: Artwork?

    var body: some View {
        LibraryArtworkView(
            artwork: artwork,
            size: 44,
            cornerRadius: 6,
            placeholderColors: [Color.white.opacity(0.12), Color.white.opacity(0.08)]
        )
    }
}

private struct ShuffleThumbnail: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.white.opacity(0.14))
            Image(systemName: "shuffle")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
        }
        .frame(width: 44, height: 44)
    }
}

private func songCountText(for count: Int) -> String {
    count == 1 ? "1 Song" : "\(count) Songs"
}
