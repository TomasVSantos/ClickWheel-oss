//
//  ExplicitBadge.swift
//  ClickWheel
//
//  Created by Tomás Santos on 12/7/25.
//

import SwiftUI

struct ExplicitBadge: View {
    var body: some View {
        Text("E")
            .font(.system(size: 9, weight: .bold))
            .padding(.horizontal, 3)
            .background(Color.white.opacity(0.2))
            .cornerRadius(2)
    }
}
