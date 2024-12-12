//
//  TypingIndicator.swift
//  agent
//
//  Created by Rafał Pawelec on 12/12/2024.
//


import SwiftUI

struct TypingIndicator: View {
    @State private var scale1: CGFloat = 1.0
    @State private var scale2: CGFloat = 1.0
    @State private var scale3: CGFloat = 1.0

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .frame(width: 10, height: 10)
                .scaleEffect(scale1)
                .animation(
                    Animation.easeInOut(duration: 0.6).repeatForever(autoreverses: true),
                    value: scale1
                )
            Circle()
                .frame(width: 10, height: 10)
                .scaleEffect(scale2)
                .animation(
                    Animation.easeInOut(duration: 0.6).repeatForever(autoreverses: true).delay(0.2),
                    value: scale2
                )
            Circle()
                .frame(width: 10, height: 10)
                .scaleEffect(scale3)
                .animation(
                    Animation.easeInOut(duration: 0.6).repeatForever(autoreverses: true).delay(0.4),
                    value: scale3
                )
        }
        .onAppear {
            scale1 = 0.5
            scale2 = 0.5
            scale3 = 0.5
        }
        .onDisappear {
            scale1 = 1.0
            scale2 = 1.0
            scale3 = 1.0
        }
    }
}
