//
//  ContentView.swift
//  ClickWheel
//
//  Created by Tomás Santos on 12/7/25.
//

import SwiftUI
import MusicKit

struct ContentView: View {
    @EnvironmentObject private var playbackVM: PlaybackViewModel

    var body: some View {
        GeometryReader { geo in
            ZStack {
                IpodBodyBackground()

                let width = geo.size.width
                let screenWidth = width * 0.90
                let screenHeight = screenWidth * 1.05
                let wheelSize = min(width * 0.74, 280)

                VStack() {
                    IpodScreenView(
                        title: playbackVM.currentTitle,
                        isNowPlaying: playbackVM.currentScreen == .nowPlaying
                    ) {
                        screenContent()
                    }
                    .frame(width: screenWidth, height: screenHeight)
                    .padding(.top, 12)

                    ClickWheelView(
                        diameter: wheelSize,
                        onMenu: { playbackVM.menuPressed() },
                        onCenter: { playbackVM.centerTapped() },
                        onPlayPause: { playbackVM.playPausePressed() },
                        onNext: { playbackVM.nextPressed() },
                        onPrevious: { playbackVM.previousPressed() },
                        onScrollTick: { dir in playbackVM.onScrollTick(direction: dir) },
                        onScrollEnded: { playbackVM.scrollEnded() }
                    )
                    .frame(width: wheelSize, height: wheelSize)
                    .padding(.top, 32)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .padding(.top, 4)
            }
        }
    }

    @ViewBuilder
    private func screenContent() -> some View {
        switch playbackVM.currentScreen {
        case .mainMenu:
            MainMenuView(items: playbackVM.mainMenuItems,
                         selectedIndex: playbackVM.selectedMainMenuIndex)
        case .playlists:
            PlaylistsMenuView(playlists: playbackVM.playlists,
                              selectedIndex: playbackVM.selectedPlaylistIndex)
        case .playlistDetail(let playlist):
            PlaylistTracksMenuView(
                tracks: playbackVM.playlistTracks,
                selectedIndex: playbackVM.selectedSongIndex,
                subtitle: "Playlist: \(playlist.name)"
            )
        case .artists:
            ArtistsMenuView(
                artists: playbackVM.artists,
                selectedIndex: playbackVM.selectedArtistIndex,
                songCountProvider: { playbackVM.songCount(for: $0) }
            )
        case .artistDetail(let artist):
            ArtistAlbumsMenuView(
                artist: artist,
                albums: playbackVM.albums.filter { $0.artistName == artist.name },
                selectedIndex: playbackVM.selectedAlbumIndex
            )
        case .albums:
            AlbumsMenuView(
                albums: playbackVM.albums,
                selectedIndex: playbackVM.selectedAlbumIndex
            )
        case .albumDetail(let album):
            AlbumTracksMenuView(
                songs: playbackVM.albumSongs(for: album),
                selectedIndex: playbackVM.selectedSongIndex,
                subtitle: album.title
            )
        case .songs:
            SongsMenuView(
                songs: playbackVM.currentSongItems,
                selectedIndex: playbackVM.selectedSongIndex
            )
        case .settings:
            SettingsMenuView(
                items: playbackVM.settingsMenuItems,
                selectedIndex: playbackVM.selectedSettingsIndex
            )
        case .themes:
            ThemesMenuView(
                themes: Array(IpodTheme.allCases),
                selectedIndex: playbackVM.selectedThemeIndex
            )
        case .tutorial:
            TutorialView()
        case .nowPlaying:
            EmptyView()
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(PlaybackViewModel())
}
