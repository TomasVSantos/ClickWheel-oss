//
//  Screen.swift
//  ClickWheel
//
//  Created by Tomás Santos on 12/8/25.
//

import Foundation
import MusicKit

enum Screen: Equatable {
    case nowPlaying
    case mainMenu
    case playlists
    case playlistDetail(Playlist)
    case artists
    case artistDetail(Artist)
    case albums
    case albumDetail(Album)
    case songs
    case settings
    case tutorial
    case themes
}
