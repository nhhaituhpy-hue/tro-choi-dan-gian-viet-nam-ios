import SwiftUI

/// Lớp bóng tán lá cây đa đung đưa nhẹ nhàng theo làn gió trưa hè trên sân gạch đỏ & chiếu cói.
struct BanyanShadowOverlay: View {
    @State private var sway = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Cụm tán lá cây đa góc trên trái
                banyanCluster(scale: 1.0)
                    .position(x: geo.size.width * 0.08, y: geo.size.height * 0.12)
                    .rotationEffect(.degrees(sway ? 4.2 : -3.5))
                    .offset(x: sway ? 9 : -6, y: sway ? 5 : -3)

                // Cụm tán lá cây đa góc trên phải
                banyanCluster(scale: 1.12)
                    .scaleEffect(x: -1, y: 1)
                    .position(x: geo.size.width * 0.92, y: geo.size.height * 0.14)
                    .rotationEffect(.degrees(sway ? -3.8 : 4.0))
                    .offset(x: sway ? -8 : 7, y: sway ? 6 : -4)

                // Bóng cành lá mát rượi khẽ lay góc dưới trái
                banyanCluster(scale: 0.78)
                    .position(x: geo.size.width * 0.11, y: geo.size.height * 0.90)
                    .rotationEffect(.degrees(sway ? 3.0 : -2.6))
                    .offset(x: sway ? 6 : -5, y: sway ? -3 : 4)
            }
            .allowsHitTesting(false)
            .onAppear {
                withAnimation(.easeInOut(duration: 5.8).repeatForever(autoreverses: true)) {
                    sway = true
                }
            }
        }
        .ignoresSafeArea()
    }

    private func banyanCluster(scale: CGFloat) -> some View {
        ZStack {
            Ellipse()
                .fill(Color.black.opacity(0.16))
                .frame(width: 170 * scale, height: 68 * scale)
                .rotationEffect(.degrees(-24))
                .offset(x: -10 * scale, y: -6 * scale)

            Ellipse()
                .fill(Color.black.opacity(0.13))
                .frame(width: 140 * scale, height: 54 * scale)
                .rotationEffect(.degrees(16))
                .offset(x: 42 * scale, y: 22 * scale)

            Ellipse()
                .fill(Color.black.opacity(0.11))
                .frame(width: 115 * scale, height: 44 * scale)
                .rotationEffect(.degrees(-46))
                .offset(x: 16 * scale, y: 46 * scale)

            // Ánh nắng lọt qua kẽ lá cây đa (dappled sunlight)
            Circle()
                .fill(FolkTheme.brightGold.opacity(0.06))
                .frame(width: 58 * scale, height: 58 * scale)
                .offset(x: 24 * scale, y: 8 * scale)
        }
        .blur(radius: 14)
    }
}
