//
//  IpodTheme.swift
//  ClickWheel
//
//  Created by Assistant on 12/9/25.
//

import SwiftUI

enum IpodTheme: String, CaseIterable, Identifiable, Equatable {
    case classic
    case black
    case blue
    case green
    case pink
    case red

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .classic: return "Retro Silver"
        case .black: return "Graphite"
        case .blue: return "Cobalt Blue"
        case .green: return "Electric Green"
        case .pink: return "Bubblegum"
        case .red: return "Fiesta Red"
        }
    }

    var bodyGradient: [Color] {
        switch self {
        case .classic:
            return [Color(white: 0.88), Color(white: 0.82)]
        case .black:
            return [Color(red: 0.12, green: 0.12, blue: 0.12), Color(red: 0.06, green: 0.06, blue: 0.06)]
        case .blue:
            return [Color(red: 0.24, green: 0.43, blue: 0.78), Color(red: 0.18, green: 0.34, blue: 0.64)]
        case .green:
            return [Color(red: 0.36, green: 0.70, blue: 0.36), Color(red: 0.30, green: 0.58, blue: 0.30)]
        case .pink:
            return [Color(red: 0.92, green: 0.44, blue: 0.68), Color(red: 0.86, green: 0.32, blue: 0.58)]
        case .red:
            return [Color(red: 0.83, green: 0.13, blue: 0.20), Color(red: 0.72, green: 0.10, blue: 0.16)]
        }
    }

    var wheelOuter: Color {
        switch self {
        case .classic: return Color(white: 0.90)
        case .black: return Color(red: 0.14, green: 0.14, blue: 0.14)
        case .blue: return Color(red: 0.28, green: 0.50, blue: 0.86)
        case .green: return Color(red: 0.40, green: 0.76, blue: 0.40)
        case .pink: return Color(red: 0.96, green: 0.52, blue: 0.76)
        case .red: return Color(red: 0.88, green: 0.18, blue: 0.24)
        }
    }

    var wheelInner: Color {
        switch self {
        case .classic: return Color(white: 0.80)
        case .black: return Color(red: 0.10, green: 0.10, blue: 0.10)
        case .blue: return Color(red: 0.22, green: 0.40, blue: 0.72)
        case .green: return Color(red: 0.32, green: 0.64, blue: 0.32)
        case .pink: return Color(red: 0.90, green: 0.44, blue: 0.70)
        case .red: return Color(red: 0.78, green: 0.16, blue: 0.22)
        }
    }

    var wheelCenter: Color {
        switch self {
        case .classic: return Color(white: 0.95)
        case .black: return Color(red: 0.16, green: 0.16, blue: 0.16)
        case .blue: return Color(red: 0.30, green: 0.52, blue: 0.88)
        case .green: return Color(red: 0.44, green: 0.74, blue: 0.44)
        case .pink: return Color(red: 0.94, green: 0.50, blue: 0.74)
        case .red: return Color(red: 0.86, green: 0.20, blue: 0.26)
        }
    }

    var wheelText: Color {
        switch self {
        case .classic: return .gray
        case .black: return .white
        case .blue, .green: return Color(white: 0.08)
        case .pink, .red: return Color(red: 0.35, green: 0.05, blue: 0.12)
        }
    }

    var screenBackground: Color {
        switch self {
        case .black:
            return Color(white: 0.04)
        default:
            return Color(white: 0.06)
        }
    }

    var highlightGradient: [Color] {
        switch self {
        case .classic, .black:
            return [
                Color(red: 0.32, green: 0.72, blue: 1.0),
                Color(red: 0.12, green: 0.42, blue: 0.95)
            ]
        case .blue:
            return [
                Color(red: 0.40, green: 0.68, blue: 1.0),
                Color(red: 0.18, green: 0.42, blue: 0.92)
            ]
        case .green:
            return [
                Color(red: 0.46, green: 0.86, blue: 0.62),
                Color(red: 0.20, green: 0.64, blue: 0.36)
            ]
        case .pink:
            return [
                Color(red: 1.00, green: 0.64, blue: 0.84),
                Color(red: 0.90, green: 0.34, blue: 0.64)
            ]
        case .red:
            return [
                Color(red: 0.98, green: 0.48, blue: 0.48),
                Color(red: 0.82, green: 0.20, blue: 0.26)
            ]
        }
    }

    var accentColor: Color {
        highlightGradient.last ?? .white
    }
}
