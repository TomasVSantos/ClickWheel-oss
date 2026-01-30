//
//  PlaybackViewModel.swift
//  ClickWheel
//
//  Created by Tomás Santos on 12/7/25.
//

import Foundation
import MusicKit
import Combine
import MediaPlayer

struct SongMenuItem {
    let title: String
    let artistName: String
    let artwork: Artwork?
    let contentRating: ContentRating?
}

@MainActor
final class PlaybackViewModel: ObservableObject {
    @Published var authStatus: MusicAuthorization.Status = .notDetermined
    @Published var hasSubscription: Bool = false
    @Published var accessMessage: String? = nil
    @Published var isFirstLaunch: Bool
    @Published var shouldShowFirstRunHint: Bool
    
    // Navigation
    @Published var navigationStack: [Screen]
    @Published var selectedMainMenuIndex: Int = 0
    @Published var selectedPlaylistIndex: Int = 0
    @Published var selectedArtistIndex: Int = 0
    @Published var selectedAlbumIndex: Int = 0
    @Published var selectedSongIndex: Int = 0
    @Published var selectedSettingsIndex: Int = 0
    @Published var selectedThemeIndex: Int = 0
    
    var mainMenuItems: [String] {
        ["Playlists", "Artists", "Albums", "Songs", "Shuffle Songs", "Now Playing", "Settings"]
    }
    var settingsMenuItems: [String] {
        ["Tutorial", "Color Theme"]
    }
    
    @Published var playlists: [Playlist] = []
    @Published var artists: [Artist] = []
    @Published var albums: [Album] = []
    @Published var librarySongs: [Song] = []
    @Published var playlistTracks: [Track] = []
    private var artistSongCounts: [String: Int] = [:]

    @Published var nowPlayingTitle: String?
    @Published var nowPlayingArtist: String?
    @Published var nowPlayingAlbum: String?
    @Published var nowPlayingAlbumCoverURL: URL?
    @Published var nowPlayingContentRating: ContentRating?
    @Published var isPlaying: Bool = false

    @Published var playbackTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var playbackProgress: Double = 0 // 0...1
    @Published var isScrubbing: Bool = false
    @Published var theme: IpodTheme = IpodTheme(
        rawValue: UserDefaults.standard.string(forKey: PlaybackViewModel.themeDefaultsKey) ?? ""
    ) ?? .classic

    private static let themeDefaultsKey = "IpodThemeSelection"
    private static let onboardingKey = "IpodHasCompletedInitialTutorial"

    private var progressCancellable: AnyCancellable?
    private let scrubStep: TimeInterval = 2 // seconds per click wheel tick when scrubbing
    private var wasPlayingBeforeScrub: Bool = false
    private var didPauseForScrub: Bool = false
    private var hasRequestedAccess: Bool = false

    init() {
        let hasSeenTutorial = UserDefaults.standard.bool(forKey: Self.onboardingKey)
        self.isFirstLaunch = !hasSeenTutorial
        self.shouldShowFirstRunHint = !hasSeenTutorial
        self.navigationStack = hasSeenTutorial ? [.mainMenu] : [.tutorial]
    }

    func setup() {
        Task {
            await startMusicAccessIfAllowed()
        }
    }

    func completeInitialTutorial() {
        guard isFirstLaunch else { return }
        isFirstLaunch = false
        shouldShowFirstRunHint = false
        UserDefaults.standard.set(true, forKey: Self.onboardingKey)
        navigationStack = [.mainMenu]

        Task {
            await startMusicAccessIfAllowed(force: true)
        }
    }

    private func startMusicAccessIfAllowed(force: Bool = false) async {
        guard force || !isFirstLaunch else { return }
        guard force || !hasRequestedAccess else { return }
        hasRequestedAccess = true

        await requestMusicAccess()
        if authStatus == .authorized {
            startObservingPlayer()
        }
    }

    private func requestMusicAccess() async {
        let status = await MusicAuthorization.request()
        authStatus = status

        guard status == .authorized else {
            accessMessage = "Apple Music access denied. Enable in Settings → Privacy → Music to load your library."
            hasSubscription = false
            return
        }

        do {
            let subscription = try await MusicSubscription.current
            hasSubscription = subscription.canPlayCatalogContent
            accessMessage = hasSubscription ? nil : "An active Apple Music subscription is required to use the app. "

            if hasSubscription {
                await loadLibraryPlaylists()
                await loadLibraryArtists()
                await loadLibraryAlbums()
                await loadLibrarySongs()
            }
        } catch {
            hasSubscription = false
            accessMessage = "Could not verify Apple Music subscription. Check your connection or subscription status."
            logAndSurface("Failed to fetch subscription status", error: error)
        }
    }

    // MARK: - Now Playing observation

    private func startObservingPlayer() {
        let player = ApplicationMusicPlayer.shared

        // Cancel any existing observer before starting a new one
        progressCancellable?.cancel()

        // Poll a few times per second to keep UI in sync
        progressCancellable = Timer.publish(every: 0.5, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self else { return }

                // Playback status
                self.isPlaying = player.state.playbackStatus == .playing

                // Update metadata from the current entry, if any
                if let entry = player.queue.currentEntry {
                    self.updateMetadata(from: entry)
                } else {
                    self.clearNowPlaying()
                }

                // Progress and timing
                self.playbackTime = player.playbackTime
                let dur = self.duration
                self.playbackProgress = dur > 0 ? min(max(self.playbackTime / dur, 0), 1) : 0
            }
    }

    private func updateMetadata(from entry: ApplicationMusicPlayer.Queue.Entry) {
        guard let item = entry.item else {
            // No item available in the current entry
            nowPlayingTitle = entry.title
            nowPlayingArtist = nil
            nowPlayingAlbum = nil
            nowPlayingAlbumCoverURL = nil
            nowPlayingContentRating = .clean
            duration = 0
            return
        }

        switch item {
        case .song(let song):
            nowPlayingTitle = song.title
            nowPlayingArtist = song.artistName
            nowPlayingAlbum = song.albumTitle
            nowPlayingContentRating = song.contentRating
            duration = song.duration ?? 0

            if let artwork = song.artwork, let url = artwork.url(width: 200, height: 200) {
                nowPlayingAlbumCoverURL = url
            } else {
                nowPlayingAlbumCoverURL = nil
            }

        default:
            // Fallback for non-Song entries
            nowPlayingTitle = entry.title
            nowPlayingArtist = nil
            nowPlayingAlbum = nil
            nowPlayingAlbumCoverURL = nil
            nowPlayingContentRating = .clean
            duration = 0
        }
    }

    private func clearNowPlaying() {
        nowPlayingTitle = nil
        nowPlayingArtist = nil
        nowPlayingAlbum = nil
        nowPlayingAlbumCoverURL = nil
        duration = 0
        playbackTime = 0
        playbackProgress = 0
    }

    // MARK: - Authorization helpers

    private func requestMediaLibraryAuthorization() async -> MPMediaLibraryAuthorizationStatus {
        let current = MPMediaLibrary.authorizationStatus()
        if current != .notDetermined {
            return current
        }
        return await withCheckedContinuation { continuation in
            MPMediaLibrary.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    // MARK: - Library playlists

    private func loadLibraryPlaylists() async {
        let status = await requestMediaLibraryAuthorization()
        guard status == .authorized else { return }

        do {
            let request = MusicLibraryRequest<Playlist>()
            let response = try await request.response()
            let basePlaylists = response.items

            let enriched: [Playlist] = try await withThrowingTaskGroup(of: Playlist.self) { group in
                for playlist in basePlaylists {
                    group.addTask {
                        try await playlist.with([.tracks])
                    }
                }

                var results: [Playlist] = []
                for try await playlist in group {
                    results.append(playlist)
                }
                return results
            }
            
            playlists = enriched.sorted {
                $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        } catch {
            logAndSurface("Failed to load playlists", error: error)
        }
    }

    private func loadLibraryArtists() async {
        let status = await requestMediaLibraryAuthorization()
        guard status == .authorized else {
            return
        }

        do {
            var request = MusicLibraryRequest<Artist>()
            request.sort(by: \.name, ascending: true)

            let response = try await request.response()
            artists = Array(response.items)
        } catch {
            logAndSurface("Failed to load artists", error: error)
        }
    }

    private func loadLibraryAlbums() async {
        let status = await requestMediaLibraryAuthorization()
        guard status == .authorized else {
            return
        }

        do {
            var request = MusicLibraryRequest<Album>()
            request.sort(by: \.artistName, ascending: true)

            let response = try await request.response()
            albums = Array(response.items)
        } catch {
            logAndSurface("Failed to load albums", error: error)
        }
    }

    private func loadLibrarySongs() async {
        let status = await requestMediaLibraryAuthorization()
        guard status == .authorized else {
            return
        }

        do {
            var request = MusicLibraryRequest<Song>()
            request.sort(by: \.artistName, ascending: true)

            let response = try await request.response()
            librarySongs = Array(response.items)
            rebuildArtistSongCounts()
        } catch {
            logAndSurface("Failed to load songs", error: error)
        }
    }

    // MARK: - Menu navigation

    var currentScreen: Screen {
        navigationStack.last ?? .mainMenu
    }

    var currentTitle: String {
        navigationTitle(for: currentScreen)
    }

    var currentSongItems: [SongMenuItem] {
        if showingPlaylistSongs {
            return playlistTracks.map {
                SongMenuItem(
                    title: $0.title,
                    artistName: $0.artistName,
                    artwork: $0.artwork,
                    contentRating: nil // Track may not expose content rating
                )
            }
        }
        return librarySongs.map {
            SongMenuItem(
                title: $0.title,
                artistName: $0.artistName,
                artwork: $0.artwork,
                contentRating: $0.contentRating
            )
        }
    }

    func songs(for album: Album) -> [String] {
        albumSongsList(for: album).map { $0.title }
    }

    func albumSongs(for album: Album) -> [Song] {
        albumSongsList(for: album)
    }

    private func albums(for artist: Artist) -> [Album] {
        albums.filter { $0.artistName == artist.name }
    }

    private func artistSongsList(for artist: Artist) -> [Song] {
        // Follow the same order shown to the user: albums sorted, then tracks
        let artistAlbums = albums(for: artist)
        if artistAlbums.isEmpty {
            let songs = librarySongs.filter { $0.artistName == artist.name }
            return songs.sorted { lhs, rhs in
                if lhs.albumTitle != rhs.albumTitle {
                    return (lhs.albumTitle ?? "") < (rhs.albumTitle ?? "")
                }
                let discL = lhs.discNumber ?? 0
                let discR = rhs.discNumber ?? 0
                if discL != discR { return discL < discR }
                let trackL = lhs.trackNumber ?? 0
                let trackR = rhs.trackNumber ?? 0
                if trackL != trackR { return trackL < trackR }
                return lhs.title < rhs.title
            }
        }
        return artistAlbums.flatMap { albumSongsList(for: $0) }
    }

    private func albumSongsList(for album: Album) -> [Song] {
        let filtered = librarySongs.filter {
            $0.albumTitle == album.title && $0.artistName == album.artistName
        }
        return filtered.sorted { lhs, rhs in
            let discL = lhs.discNumber ?? 0
            let discR = rhs.discNumber ?? 0
            if discL != discR { return discL < discR }
            let trackL = lhs.trackNumber ?? 0
            let trackR = rhs.trackNumber ?? 0
            if trackL != trackR { return trackL < trackR }
            return lhs.title < rhs.title
        }
    }

    func songCount(for artist: Artist) -> Int {
        if let cached = artistSongCounts[artist.name] {
            return cached
        }
        let count = artistSongsList(for: artist).count
        artistSongCounts[artist.name] = count
        return count
    }

    private var showingPlaylistSongs: Bool {
        guard navigationStack.count >= 2 else { return false }
        if case .playlistDetail = navigationStack[navigationStack.count - 2] {
            return true
        }
        return false
    }

    private func rebuildArtistSongCounts() {
        var counts: [String: Int] = [:]
        for song in librarySongs {
            let artistName = song.artistName
            guard !artistName.isEmpty else { continue }
            counts[artistName, default: 0] += 1
        }
        artistSongCounts = counts
    }

    // MARK: - Generic queue starter with native shuffle

    private func startQueue<T: PlayableMusicItem>(
        items: [T],
        startIndex: Int,
        shuffled: Bool
    ) {
        guard items.indices.contains(startIndex) else { return }

        let ordered: [T]
        if shuffled {
            // Manual shuffle keeps runs varied instead of relying on player shuffle order
            ordered = items.shuffled()
        } else {
            // Rotate so that the selected item is first
            let head = items[startIndex...]
            let tail = items[..<startIndex]
            ordered = Array(head + tail)
        }

        Task {
            do {
                let player = ApplicationMusicPlayer.shared

                // Per-action semantics: explicit shuffle on/off
                player.state.shuffleMode = shuffled ? .songs : .off
                player.queue = ApplicationMusicPlayer.Queue(for: ordered)
                try await player.play()
                startObservingPlayer()
                showNowPlaying()
            } catch {
                logAndSurface("Failed to start queue", error: error)
            }
        }
    }

    // MARK: - Wheel hooks

    func menuPressed() {
        if navigationStack.last == .tutorial, isFirstLaunch {
            completeInitialTutorial()
            return
        }

        guard navigationStack.count > 1 else { return }

        navigationStack.removeLast()
    }

    func playPausePressed() {
        Task {
            let player = ApplicationMusicPlayer.shared
            if player.state.playbackStatus == .playing {
                player.pause()
            } else {
                try? await player.play()
            }
        }
    }

    func nextPressed() {
        Task { try? await ApplicationMusicPlayer.shared.skipToNextEntry() }
    }

    func previousPressed() {
        if ApplicationMusicPlayer.shared.playbackTime < 5 {
            Task { try? await ApplicationMusicPlayer.shared.skipToPreviousEntry() }
        } else {
            Task { ApplicationMusicPlayer.shared.restartCurrentEntry() }
        }
    }

    func centerTapped() {
        // Immediate selection; toggle scrubbing when on Now Playing
        if case .nowPlaying = currentScreen {
            if isScrubbing {
                endScrub(resumePlayback: true)
            } else {
                beginScrubIfPossible()
            }
            return
        }
        handleSelection(for: currentScreen)
    }

    func onScrollTick(direction: Int) {
        if isScrubbing {
            handleScrub(direction: direction)
            return
        }

        switch currentScreen {
        case .mainMenu:
            updateSelection(&selectedMainMenuIndex, count: mainMenuItems.count, direction: direction)
        case .playlists:
            updateSelection(&selectedPlaylistIndex, count: playlists.count, direction: direction)
        case .artists:
            updateSelection(&selectedArtistIndex, count: artists.count, direction: direction)
        case .albums:
            updateSelection(&selectedAlbumIndex, count: albums.count, direction: direction)
        case .artistDetail(let artist):
            let artistAlbums = albums(for: artist)
            updateSelection(&selectedAlbumIndex, count: artistAlbums.count, direction: direction)
        case .albumDetail(let album):
            let albumSongs = albumSongsList(for: album)
            let count = albumSongs.isEmpty ? 0 : albumSongs.count + 1 // +1 for Shuffle
            updateSelection(&selectedSongIndex, count: count, direction: direction)
        case .playlistDetail:
            let count = playlistTracks.isEmpty ? 0 : playlistTracks.count + 1 // +1 for Shuffle
            updateSelection(&selectedSongIndex, count: count, direction: direction)
        case .songs:
            let count = showingPlaylistSongs ? playlistTracks.count : librarySongs.count
            updateSelection(&selectedSongIndex, count: count, direction: direction)
        case .settings:
            updateSelection(&selectedSettingsIndex, count: settingsMenuItems.count, direction: direction)
        case .themes:
            updateSelection(&selectedThemeIndex, count: IpodTheme.allCases.count, direction: direction)
        default:
            break
        }
    }

    func scrollEnded() {
        guard isScrubbing else { return }
        endScrub(resumePlayback: true)
    }

    private func endScrub(resumePlayback: Bool) {
        isScrubbing = false

        if resumePlayback, didPauseForScrub, wasPlayingBeforeScrub {
            Task { try? await ApplicationMusicPlayer.shared.play() }
        }

        didPauseForScrub = false
        wasPlayingBeforeScrub = false
    }

    private func handleSelection(for screen: Screen) {
        switch screen {
        case .mainMenu:
            handleMainMenuSelection()
        case .playlists:
            guard playlists.indices.contains(selectedPlaylistIndex) else { return }
            let playlist = playlists[selectedPlaylistIndex]
            selectedSongIndex = 0
            navigationStack.append(.playlistDetail(playlist))
            Task { await loadSongs(from: playlist) }
        case .playlistDetail:
            handlePlaylistTrackSelection()
        case .artists:
            guard artists.indices.contains(selectedArtistIndex) else { return }
            let artist = artists[selectedArtistIndex]
            selectedAlbumIndex = 0
            navigationStack.append(.artistDetail(artist))
        case .albums:
            guard albums.indices.contains(selectedAlbumIndex) else { return }
            let album = albums[selectedAlbumIndex]
            selectedSongIndex = 0
            navigationStack.append(.albumDetail(album))
        case .artistDetail(let artist):
            let artistAlbums = albums(for: artist)
            guard artistAlbums.indices.contains(selectedAlbumIndex) else { return }
            let album = artistAlbums[selectedAlbumIndex]
            navigationStack.append(.albumDetail(album))
            selectedSongIndex = 0
        case .albumDetail(let album):
            handleAlbumTrackSelection(for: album)
        case .songs:
            handleSongSelection()
        case .nowPlaying:
            break
        case .settings:
            handleSettingsSelection()
        case .tutorial:
            break
        case .themes:
            guard IpodTheme.allCases.indices.contains(selectedThemeIndex) else { return }
            applyTheme(IpodTheme.allCases[selectedThemeIndex])
        }
    }

    private func handleMainMenuSelection() {
        switch selectedMainMenuIndex {
        case 0:
            navigationStack.append(.playlists)
            selectedPlaylistIndex = 0
        case 1:
            navigationStack.append(.artists)
            selectedArtistIndex = 0
        case 2:
            navigationStack.append(.albums)
            selectedAlbumIndex = 0
        case 3:
            navigationStack.append(.songs)
            selectedSongIndex = 0
        case 4:
            shuffleAllSongs()
        case 5:
            navigationStack.append(.nowPlaying)
        case 6:
            navigationStack.append(.settings)
            selectedSettingsIndex = 0
        default:
            break
        }
    }

    private func handleSettingsSelection() {
        switch selectedSettingsIndex {
        case 0:
            navigationStack.append(.tutorial)
        case 1:
            navigationStack.append(.themes)
            selectedThemeIndex = IpodTheme.allCases.firstIndex(of: theme) ?? 0
        default:
            break
        }
    }

    private func beginScrubIfPossible() {
        guard duration > 0 else {
            return
        }

        let player = ApplicationMusicPlayer.shared
        wasPlayingBeforeScrub = player.state.playbackStatus == .playing
        didPauseForScrub = false

        isScrubbing = true
    }

    private func handleScrub(direction: Int) {
        guard duration > 0 else {
            return
        }

        let delta = TimeInterval(direction) * scrubStep
        let newTime = min(max(playbackTime + delta, 0), duration)

        let player = ApplicationMusicPlayer.shared
        if wasPlayingBeforeScrub && !didPauseForScrub {
            player.pause()
            didPauseForScrub = true
        }

        player.playbackTime = newTime

        playbackTime = newTime
        playbackProgress = duration > 0 ? newTime / duration : 0
    }

    private func updateSelection(_ index: inout Int, count: Int, direction: Int) {
        guard count > 0 else { return }
        let next = min(max(index + direction, 0), count - 1)
        index = next
    }

    private func navigationTitle(for screen: Screen) -> String {
        switch screen {
        case .mainMenu: return "Main Menu"
        case .playlists: return "Playlists"
        case .playlistDetail(let playlist): return playlist.name
        case .artists: return "Artists"
        case .artistDetail(let artist): return artist.name
        case .albums: return "Albums"
        case .albumDetail(let album): return album.title
        case .songs: return "Songs"
        case .nowPlaying: return "Now Playing"
        case .settings: return "Settings"
        case .tutorial: return "Tutorial"
        case .themes: return "Color Theme"
        }
    }

    private func loadSongs(from playlist: Playlist, autoPlayFirstTrack: Bool = false) async {
        do {
            let detailed = try await playlist.with([.tracks])
            if let tracks = detailed.tracks {
                playlistTracks = Array(tracks)
                selectedSongIndex = min(
                    autoPlayFirstTrack ? 0 : selectedSongIndex,
                    max(playlistTracks.count - 1, 0)
                )
                if autoPlayFirstTrack, !playlistTracks.isEmpty {
                    startQueue(items: playlistTracks, startIndex: 0, shuffled: false)
                }
                return
            }
        } catch {
            logAndSurface("Failed to load playlist tracks", error: error)
        }

        // Fallback: if autoplay requested but track fetch failed, queue the playlist directly
        if autoPlayFirstTrack {
            startQueue(items: [playlist], startIndex: 0, shuffled: false)
        }
    }

    // MARK: - Track / song selection logic with unified queue

    private func shuffleAllSongs() {
        guard !librarySongs.isEmpty else { return }
        selectedSongIndex = 0
        startQueue(items: librarySongs, startIndex: 0, shuffled: true)
    }

    private func handlePlaylistTrackSelection() {
        guard !playlistTracks.isEmpty else { return }

        if selectedSongIndex == 0 {
            // Shuffle row at the top
            startQueue(items: playlistTracks, startIndex: 0, shuffled: true)
            return
        }

        let startIndex = selectedSongIndex - 1 // account for Shuffle row
        startQueue(items: playlistTracks, startIndex: startIndex, shuffled: false)
    }

    private func handleAlbumTrackSelection(for album: Album) {
        let songs = albumSongsList(for: album)
        guard !songs.isEmpty else { return }

        if selectedSongIndex == 0 {
            // Shuffle row at the top
            startQueue(items: songs, startIndex: 0, shuffled: true)
            return
        }

        let startIndex = selectedSongIndex - 1 // account for Shuffle row
        startQueue(items: songs, startIndex: startIndex, shuffled: false)
    }

    private func handleSongSelection() {
        if showingPlaylistSongs {
            guard playlistTracks.indices.contains(selectedSongIndex) else { return }
            startQueue(items: playlistTracks, startIndex: selectedSongIndex, shuffled: false)
        } else {
            guard librarySongs.indices.contains(selectedSongIndex) else { return }
            startQueue(items: librarySongs, startIndex: selectedSongIndex, shuffled: false)
        }
    }

    private func applyTheme(_ newTheme: IpodTheme) {
        theme = newTheme
        if let idx = IpodTheme.allCases.firstIndex(of: newTheme) {
            selectedThemeIndex = idx
        }
        UserDefaults.standard.set(newTheme.rawValue, forKey: PlaybackViewModel.themeDefaultsKey)
    }

    private func showNowPlaying() {
        // Ensure Now Playing is the top of the stack without duplicating it
        if navigationStack.last == .nowPlaying { return }
        navigationStack.append(.nowPlaying)
    }
    
    deinit {
        progressCancellable?.cancel()
    }
    
    // MARK: - Time formatting

    var elapsedString: String {
        formatTime(playbackTime)
    }

    var remainingString: String {
        guard duration > 0 else { return "-0:00" }
        let remaining = max(0, duration - playbackTime)
        return "-\(formatTime(remaining))"
    }

    private func formatTime(_ time: TimeInterval) -> String {
        let totalSeconds = Int(time.rounded())
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    // MARK: - Error handling

private func logAndSurface(_ context: String, error: Error) {
    print("\(context): \(error)")
}
}
