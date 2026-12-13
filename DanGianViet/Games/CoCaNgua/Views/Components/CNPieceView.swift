import SwiftUI

/// Quân Cá Ngựa gỗ chạm khắc sơn mài cổ điển Việt Nam (phong cách Đông Hồ & sơn son thếp vàng),
/// có đánh dấu số thứ tự 1, 2, 3, 4 rõ nét trên đầu quân để dễ nhận diện và chọn lệnh đi!
struct CNPieceView: View {
    let color: CNPlayerColor
    let horseNumber: Int? // 1...4 trên bàn cờ; nil nếu dùng làm biểu tượng nhỏ
    let size: CGFloat
    let isSelectable: Bool
    let isHopping: Bool
    let isHighlighted: Bool

    @State private var pulse = false

    var body: some View {
        let tokenSize = size * 0.96
        let badgeSize = max(12.5, size * 0.44)

        ZStack {
            // Hào quang vàng đèn lồng khi người chơi có thể chọn quân ngựa này
            if isSelectable {
                Circle()
                    .stroke(FolkTheme.brightGold, lineWidth: max(2.2, size * 0.11))
                    .frame(width: size * 1.28, height: size * 1.28)
                    .scaleEffect(pulse ? 1.15 : 0.95)
                    .opacity(pulse ? 0.35 : 0.98)
                    .shadow(color: FolkTheme.brightGold.opacity(0.9), radius: 5)
            } else if isHighlighted {
                Circle()
                    .stroke(FolkTheme.warmGold.opacity(0.88), lineWidth: max(1.6, size * 0.08))
                    .frame(width: size * 1.14, height: size * 1.14)
            }

            // Bóng đổ ấm trên mặt chiếu / gỗ
            Ellipse()
                .fill(Color.black.opacity(isHopping ? 0.22 : 0.48))
                .frame(width: size * (isHopping ? 0.68 : 0.92), height: size * 0.32)
                .offset(y: size * 0.38)

            // Thân quân cờ gỗ sơn son thếp vàng + Số thứ tự 1..4 ngay đỉnh đầu quân ngựa
            ZStack {
                // Đế gỗ gụ viền đồng cổ (tạo chiều dày khối gỗ tự nhiên, không bóng nhựa)
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [color.deepColor, FolkTheme.darkWood],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: tokenSize, height: tokenSize)
                    .offset(y: max(1.2, size * 0.05))

                // Mặt quân Cá Ngựa gỗ chạm khắc sơn mài (đã cắt chuẩn sát vòng tròn hoa sen thếp vàng)
                Image(color.horseAssetName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: tokenSize, height: tokenSize)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [FolkTheme.brightGold, FolkTheme.warmGold, color.deepColor],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: max(1.5, size * 0.075)
                            )
                    )
                    .overlay(
                        // Viền khắc âm tinh tế bên trong giống con cờ gỗ thật
                        Circle()
                            .strokeBorder(Color.black.opacity(0.28), lineWidth: 0.7)
                            .padding(max(1.5, size * 0.075))
                    )

                // Huy hiệu đánh số 1, 2, 3, 4 nổi bật ngay trên đầu con ngựa!
                if let num = horseNumber {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 0.99, green: 0.96, blue: 0.88), FolkTheme.parchmentDark],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(
                                Circle()
                                    .strokeBorder(
                                        isSelectable ? FolkTheme.brightGold : color.deepColor,
                                        lineWidth: isSelectable ? 1.6 : 1.25
                                    )
                            )
                            .shadow(color: Color.black.opacity(0.55), radius: 2, y: 1)

                        Text("\(num)")
                            .font(.system(size: max(8.5, badgeSize * 0.66), weight: .black, design: .serif))
                            .foregroundStyle(color.deepColor)
                            .minimumScaleFactor(0.75)
                    }
                    .frame(width: badgeSize, height: badgeSize)
                    .offset(y: -tokenSize * 0.44)
                }
            }
            .offset(y: isHopping ? -size * 0.42 : (isSelectable && pulse ? -size * 0.09 : 0))
            .scaleEffect(isHopping ? 1.16 : (isSelectable ? 1.07 : 1.0))
        }
        .frame(width: size * 1.28, height: size * 1.34)
        .onAppear { updatePulse(active: isSelectable) }
        .onChange(of: isSelectable) { active in updatePulse(active: active) }
    }

    private func updatePulse(active: Bool) {
        if active {
            pulse = false
            withAnimation(.easeInOut(duration: 0.65).repeatForever(autoreverses: true)) {
                pulse = true
            }
        } else {
            withAnimation(.easeOut(duration: 0.14)) {
                pulse = false
            }
        }
    }
}

/// Biểu tượng quân Cá Ngựa gỗ sơn mài nhỏ gọn dùng cho Sảnh Chính & Bảng tiến độ.
struct CNMiniHorseIcon: View {
    let color: CNPlayerColor
    let size: CGFloat

    var body: some View {
        CNPieceView(
            color: color,
            horseNumber: nil,
            size: size,
            isSelectable: false,
            isHopping: false,
            isHighlighted: false
        )
        .frame(width: size, height: size)
    }
}
