import SwiftUI

struct AnimatedBorder: View {
    @State private var phase: CGFloat = 0 // Faza animacji

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Animowane linie z przezroczystym tłem
                RoundedRectangle(cornerRadius: 20)
                    .stroke(
                        LinearGradient(
                            gradient: Gradient(colors: [Color.red.opacity(0.8), Color.orange.opacity(0.8), Color.yellow.opacity(0.8)]),
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        lineWidth: 5
                    )
                    .frame(width: geometry.size.width - 16, height: geometry.size.height - 16) // Margines od krawędzi
                    .mask(
                        LinearGradient(
                            gradient: Gradient(colors: [Color.clear, Color.white, Color.clear]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .offset(x: phase * geometry.size.width, y: 0)
                    )
                    .onAppear {
                        withAnimation(
                            Animation.linear(duration: 2.0)
                                .repeatForever(autoreverses: false)
                        ) {
                            phase = -1 // Przesunięcie animacji
                        }
                    }
            }
        }
    }
}
