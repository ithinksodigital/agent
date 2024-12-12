import SwiftUI

struct PulsatingCircles: View {
    @Binding var audioLevel: CGFloat // Poziom głośności
    @Binding var isRecording: Bool // Stan nagrywania
    var size: CGFloat = 250 // Rozmiar animacji

    @State private var scale1: CGFloat = 1.0
    @State private var scale2: CGFloat = 1.0
    @State private var scale3: CGFloat = 1.0

    var body: some View {
        ZStack {
            // Pierwszy okrąg
            Circle()
                .stroke(
                    LinearGradient(
                        gradient: Gradient(colors: isRecording ? [Color.red.opacity(0.5), Color.orange.opacity(0.3)] : [Color.gray.opacity(0.3), Color.blue.opacity(0.2)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 4
                )
                .scaleEffect(scale1 * audioLevel)
                .opacity(isRecording ? 0.8 : 0.5)
                .animation(
                    Animation.easeInOut(duration: 0.6)
                        .repeatForever(autoreverses: true),
                    value: scale1
                )

            // Drugi okrąg
            Circle()
                .stroke(
                    LinearGradient(
                        gradient: Gradient(colors: isRecording ? [Color.blue.opacity(0.5), Color.green.opacity(0.3)] : [Color.gray.opacity(0.3), Color.blue.opacity(0.2)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 4
                )
                .scaleEffect(scale2 * audioLevel)
                .opacity(isRecording ? 0.6 : 0.4)
                .animation(
                    Animation.easeInOut(duration: 0.7)
                        .repeatForever(autoreverses: true),
                    value: scale2
                )

            // Trzeci okrąg
            Circle()
                .stroke(
                    LinearGradient(
                        gradient: Gradient(colors: isRecording ? [Color.purple.opacity(0.5), Color.pink.opacity(0.3)] : [Color.gray.opacity(0.3), Color.blue.opacity(0.2)]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 4
                )
                .scaleEffect(scale3 * audioLevel)
                .opacity(isRecording ? 0.4 : 0.3)
                .animation(
                    Animation.easeInOut(duration: 0.5)
                        .repeatForever(autoreverses: true),
                    value: scale3
                )
        }
        .frame(width: size, height: size)
        .accessibilityLabel(isRecording ? "Nagrywanie w toku" : "Nagrywanie zatrzymane")
        .onAppear {
            startRandomScaling()
        }
    }

    private func startRandomScaling() {
        Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { _ in
            scale1 = CGFloat.random(in: 1.0...2.0)
            scale2 = CGFloat.random(in: 1.0...1.8)
            scale3 = CGFloat.random(in: 1.0...2.2)
        }
    }
}
