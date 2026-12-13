import SwiftUI

/// Lá bài Tây phong cách cổ điển giấy ngà viền vàng đồng, rõ nét góc trên trái ngay cả khi xếp quạt 13 lá.
struct PlayingCardView: View {
    let card: Card
    let width: CGFloat
    var isSelected: Bool = false
    var isDimmed: Bool = false
    var isSpecialGlow: Bool = false

    private var height: CGFloat { width * 1.42 }
    private var inkColor: Color { card.isRed ? FolkTheme.cardRed : FolkTheme.cardBlack }

    var body: some View {
        let corner = max(6, width * 0.12)

        ZStack {
            // Nền lá bài giấy ngà cổ điển
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [FolkTheme.cardIvory, Color(red: 0.94, green: 0.90, blue: 0.82)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Đường viền trong thanh lịch (Heo có ánh vàng đồng sang trọng!)
            RoundedRectangle(cornerRadius: max(4, corner - 2), style: .continuous)
                .strokeBorder(
                    card.isTwo
                        ? FolkTheme.warmGold.opacity(0.75)
                        : FolkTheme.subtleInk.opacity(0.16),
                    lineWidth: card.isTwo ? 1.4 : 0.8
                )
                .padding(3)

            // Chỉ số góc trên-trái (luôn rõ nét khi bài xếp chồng nhau!)
            VStack(spacing: -1) {
                Text(card.rank.label)
                    .font(.system(size: max(12, width * 0.27), weight: .black, design: .rounded))
                    .foregroundStyle(inkColor)
                Text(card.suit.symbol)
                    .font(.system(size: max(10, width * 0.22), weight: .bold))
                    .foregroundStyle(inkColor)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(.top, max(3, width * 0.06))
            .padding(.leading, max(4, width * 0.08))

            // Biểu tượng chất lớn giữa lá bài (hoặc vương miện nhỏ cho Heo 2)
            VStack(spacing: 1) {
                if card.isTwo {
                    Image(systemName: "crown.fill")
                        .font(.system(size: max(8, width * 0.14), weight: .bold))
                        .foregroundStyle(FolkTheme.warmGold)
                }
                Text(card.suit.symbol)
                    .font(.system(size: max(18, width * 0.44), weight: .regular))
                    .foregroundStyle(inkColor.opacity(card.isTwo ? 0.95 : 0.88))
            }
            .offset(x: width * 0.06, y: height * 0.06)

            // Chỉ số nhỏ đối xứng góc dưới-phải
            VStack(spacing: -1) {
                Text(card.rank.label)
                    .font(.system(size: max(9, width * 0.18), weight: .bold, design: .rounded))
                    .foregroundStyle(inkColor.opacity(0.75))
                Text(card.suit.symbol)
                    .font(.system(size: max(8, width * 0.15)))
                    .foregroundStyle(inkColor.opacity(0.75))
            }
            .rotationEffect(.degrees(180))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            .padding(.bottom, max(3, width * 0.05))
            .padding(.trailing, max(4, width * 0.07))
        }
        .frame(width: width, height: height)
        .overlay(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(
                    (isSelected || isSpecialGlow) ? FolkTheme.brightGold : (card.isTwo ? FolkTheme.warmGold : Color.black.opacity(0.28)),
                    lineWidth: (isSelected || isSpecialGlow) ? 2.5 : (card.isTwo ? 1.4 : 1.0)
                )
        )
        .shadow(
            color: (isSelected || isSpecialGlow) ? FolkTheme.brightGold.opacity(0.55) : Color.black.opacity(0.35),
            radius: (isSelected || isSpecialGlow) ? 9 : 4,
            x: 0,
            y: isSelected ? 6 : 3
        )
        .opacity(isDimmed ? 0.72 : 1.0)
        .accessibilityLabel("\(card.rank.label) \(card.suit.vietnameseName)")
    }
}

/// Mặt lưng lá bài sơn mài đỏ son khảm hoa văn vàng đồng dùng cho 3 đối thủ AI.
struct CardBackView: View {
    let width: CGFloat
    private var height: CGFloat { width * 1.42 }

    var body: some View {
        let corner = max(5, width * 0.12)
        ZStack {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(FolkTheme.lacquerButtonGradient)
            RoundedRectangle(cornerRadius: max(3, corner - 2), style: .continuous)
                .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 1.2)
                .padding(3)
            Image(systemName: "seal.fill")
                .font(.system(size: max(10, width * 0.32)))
                .foregroundStyle(FolkTheme.warmGold.opacity(0.75))
        }
        .frame(width: width, height: height)
        .overlay(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(FolkTheme.parchment.opacity(0.85), lineWidth: 1.1)
        )
        .shadow(color: Color.black.opacity(0.35), radius: 3, y: 2)
    }
}
