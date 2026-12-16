import SwiftUI

/// Lá bài Tây chuẩn Mậu Binh phong cách giấy ngà cổ điển (Át lớn nhất, viền vàng đồng sang trọng).
struct MBPlayingCardView: View {
    let card: MBCard
    let width: CGFloat
    var isSelected: Bool = false
    var isHighlighted: Bool = false
    var isFoul: Bool = false
    var isDimmed: Bool = false

    private var height: CGFloat { width * 1.42 }
    private var inkColor: Color { card.isRed ? FolkTheme.cardRed : FolkTheme.cardBlack }

    var body: some View {
        let corner = max(4, width * 0.13)
        let isTiny = width < 34

        ZStack {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: isFoul
                            ? [Color(red: 1.0, green: 0.90, blue: 0.88), Color(red: 0.96, green: 0.80, blue: 0.78)]
                            : [FolkTheme.cardIvory, Color(red: 0.94, green: 0.90, blue: 0.82)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            if !isTiny {
                RoundedRectangle(cornerRadius: max(3, corner - 2), style: .continuous)
                    .strokeBorder(
                        card.isAce
                            ? FolkTheme.warmGold.opacity(0.75)
                            : FolkTheme.subtleInk.opacity(0.15),
                        lineWidth: card.isAce ? 1.3 : 0.75
                    )
                    .padding(2.5)
            }

            if isTiny {
                // Chế độ siêu gọn khi hiển thị bài 4 nhà lúc so chi: hiện chữ + chất to rõ dễ đọc!
                VStack(spacing: -2) {
                    Text(card.rank.label)
                        .font(.system(size: max(9, width * 0.42), weight: .black, design: .rounded))
                        .foregroundStyle(inkColor)
                    Text(card.suit.symbol)
                        .font(.system(size: max(9, width * 0.40), weight: .bold))
                        .foregroundStyle(inkColor)
                }
            } else {
                // Chỉ số góc trên-trái rõ nét
                VStack(spacing: -1.5) {
                    Text(card.rank.label)
                        .font(.system(size: max(10, width * 0.28), weight: .black, design: .rounded))
                        .foregroundStyle(inkColor)
                    Text(card.suit.symbol)
                        .font(.system(size: max(9, width * 0.23), weight: .bold))
                        .foregroundStyle(inkColor)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.top, max(2.5, width * 0.06))
                .padding(.leading, max(3.5, width * 0.08))

                // Biểu tượng chất lớn giữa lá bài (Át có ngôi sao vàng nhỏ)
                VStack(spacing: 0.5) {
                    if card.isAce {
                        Image(systemName: "sparkle")
                            .font(.system(size: max(7, width * 0.14), weight: .bold))
                            .foregroundStyle(FolkTheme.warmGold)
                    }
                    Text(card.suit.symbol)
                        .font(.system(size: max(15, width * 0.44), weight: .regular))
                        .foregroundStyle(inkColor.opacity(card.isAce ? 0.96 : 0.88))
                }
                .offset(x: width * 0.06, y: height * 0.06)

                // Chỉ số nhỏ đối xứng góc dưới-phải
                if width >= 44 {
                    VStack(spacing: -1) {
                        Text(card.rank.label)
                            .font(.system(size: max(8, width * 0.18), weight: .bold, design: .rounded))
                            .foregroundStyle(inkColor.opacity(0.72))
                        Text(card.suit.symbol)
                            .font(.system(size: max(7, width * 0.15)))
                            .foregroundStyle(inkColor.opacity(0.72))
                    }
                    .rotationEffect(.degrees(180))
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.bottom, max(2.5, width * 0.05))
                    .padding(.trailing, max(3.5, width * 0.07))
                }
            }
        }
        .frame(width: width, height: height)
        .overlay(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(
                    borderColor,
                    lineWidth: (isSelected || isHighlighted) ? 2.4 : (card.isAce ? 1.35 : 0.95)
                )
        )
        .shadow(
            color: shadowColor,
            radius: (isSelected || isHighlighted) ? 8 : 3,
            x: 0,
            y: isSelected ? 5 : 2
        )
        .opacity(isDimmed ? 0.65 : 1.0)
        .accessibilityLabel("\(card.rank.label) \(card.suit.vietnameseName)")
    }

    private var borderColor: Color {
        if isSelected || isHighlighted { return FolkTheme.brightGold }
        if isFoul { return FolkTheme.emberRed }
        if card.isAce { return FolkTheme.warmGold }
        return Color.black.opacity(0.28)
    }

    private var shadowColor: Color {
        if isSelected || isHighlighted { return FolkTheme.brightGold.opacity(0.55) }
        return Color.black.opacity(0.35)
    }
}

/// Mặt lưng lá bài sơn mài đỏ son khảm hoa văn vàng đồng dùng cho Mậu Binh.
struct MBCardBackView: View {
    let width: CGFloat
    private var height: CGFloat { width * 1.42 }

    var body: some View {
        let corner = max(4, width * 0.13)
        ZStack {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(FolkTheme.lacquerButtonGradient)
            RoundedRectangle(cornerRadius: max(2.5, corner - 2), style: .continuous)
                .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: width < 32 ? 0.8 : 1.2)
                .padding(width < 32 ? 1.8 : 2.8)
            Image(systemName: "seal.fill")
                .font(.system(size: max(8, width * 0.30)))
                .foregroundStyle(FolkTheme.warmGold.opacity(0.75))
        }
        .frame(width: width, height: height)
        .overlay(
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .strokeBorder(FolkTheme.parchment.opacity(0.85), lineWidth: 1.0)
        )
        .shadow(color: Color.black.opacity(0.35), radius: 2.5, y: 1.5)
    }
}
