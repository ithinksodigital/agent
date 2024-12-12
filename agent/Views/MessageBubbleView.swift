//
//  MessageBubbleView.swift
//  agent
//
//  Created by Rafał Pawelec on 12/12/2024.
//


import SwiftUI

struct MessageBubbleView: View {
    let message: Message

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if message.sender == "ai" {
                Image(systemName: "sparkles")
                    .font(.system(size: 40))
                    .foregroundColor(.blue)
            } else {
                Spacer()
            }

            Text(message.message)
                .padding()
                .background(
                    ChatBubble(isFromUser: message.sender == "user")
                        .fill(
                            message.sender == "user" ? Color.green.opacity(0.3) :
                            message.sender == "ai"   ? Color.blue.opacity(0.3) :
                                                       Color.red.opacity(0.3)
                        )
                )
                .foregroundColor(Color.primary)

            if message.sender == "user" {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 45))
                    .foregroundColor(.green)
            } else {
                Spacer()
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 10)
    }
}
