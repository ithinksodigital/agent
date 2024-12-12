import SwiftUI

struct ChatBubble: Shape {
    var isFromUser: Bool // True dla użytkownika (prawa strona), False dla AI (lewa strona)

    func path(in rect: CGRect) -> Path {
        let cornerRadius: CGFloat = 17 // Promień zaokrągleń

        var path = Path()

        // Tworzymy prosty zaokrąglony prostokąt
        path.addRoundedRect(in: rect, cornerSize: CGSize(width: cornerRadius, height: cornerRadius))
        
        return path
    }
}
