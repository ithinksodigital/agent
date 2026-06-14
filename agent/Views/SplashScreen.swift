//
//  SplashScreen.swift
//  agent
//
//  Created by Rafał Pawelec on 12/12/2024.
//


import SwiftUI

struct SplashScreen: View {
    @State private var isActive = false
    @State private var scale = 0.8
    @State private var opacity = 0.5

    var body: some View {
        if isActive {
            ContentView() // Przechodzimy do głównego widoku aplikacji
        } else {
            VStack {
                Image(systemName: "sparkles")
                    .font(.system(size: 100))
                    .foregroundColor(.blue)
                    .scaleEffect(scale)
                    .opacity(opacity)
                    .onAppear {
                        withAnimation(.easeIn(duration: 1.2)) {
                            scale = 1.2
                            opacity = 1.0
                        }
                    }
            }
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                    withAnimation {
                        isActive = true
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(UIColor.systemGroupedBackground))
            .edgesIgnoringSafeArea(.all)
        }
    }
}
