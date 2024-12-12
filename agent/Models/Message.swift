//
//  Message.swift
//  agent
//
//  Created by Rafał Pawelec on 11/12/2024.
//

import SwiftUI

struct Message: Identifiable, Decodable, Equatable {
    let id = UUID()
    let sender: String // "user", "ai", "error"
    let message: String

    // Niestandardowe dekodowanie, aby obsługiwać pola "ai" i "user"
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        if let userMessage = try? container.decode(String.self, forKey: .user) {
            sender = "user"
            message = userMessage
        } else if let aiMessage = try? container.decode(String.self, forKey: .ai) {
            sender = "ai"
            message = aiMessage
        } else {
            throw DecodingError.dataCorruptedError(forKey: .ai, in: container, debugDescription: "Brak pola 'ai' lub 'user'")
        }
    }

    // Ręczny inicjalizator
    init(sender: String, message: String) {
        self.sender = sender
        self.message = message
    }

    // Klucze odpowiadające polom w JSON-ie
    private enum CodingKeys: String, CodingKey {
        case ai
        case user
    }

    // Dodanie Equatable - porównanie wiadomości na podstawie `id`
    static func == (lhs: Message, rhs: Message) -> Bool {
        return lhs.id == rhs.id
    }
}
