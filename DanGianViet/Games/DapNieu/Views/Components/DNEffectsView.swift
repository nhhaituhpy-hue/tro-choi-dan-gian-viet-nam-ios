import SwiftUI

// MARK: - Custom Folk Shapes (Pottery Shards, Impact Starburst, Swing Arc)

/// Mảnh sành vỡ bất quy tắc (tạo cảm giác gốm đất nung vỡ thật thay vì hình chữ nhật).
struct DNShardShape: Shape {
    let variant: Int

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        switch variant % 4 {
        case 0:
            p.move(to: CGPoint(x: w * 0.12, y: 0))
            p.addLine(to: CGPoint(x: w * 0.92, y: h * 0.18))
            p.addLine(to: CGPoint(x: w * 0.74, y: h))
            p.addLine(to: CGPoint(x: 0, y: h * 0.68))
        case 1:
            p.move(to: CGPoint(x: w * 0.50, y: 0))
            p.addLine(to: CGPoint(x: w, y: h * 0.62))
            p.addLine(to: CGPoint(x: w * 0.25, y: h))
            p.addLine(to: CGPoint(x: 0, y: h * 0.32))
        case 2:
            p.move(to: CGPoint(x: 0, y: h * 0.15))
            p.addLine(to: CGPoint(x: w * 0.85, y: 0))
            p.addLine(to: CGPoint(x: w, y: h * 0.85))
            p.addLine(to: CGPoint(x: w * 0.35, y: h))
            p.addLine(to: CGPoint(x: w * 0.08, y: h * 0.58))
        default:
            // Mảnh cong giống vành miệng niêu đất
            p.move(to: CGPoint(x: 0, y: h * 0.45))
            p.addQuadCurve(to: CGPoint(x: w, y: h * 0.35), control: CGPoint(x: w * 0.5, y: -h * 0.15))
            p.addLine(to: CGPoint(x: w * 0.86, y: h))
            p.addQuadCurve(to: CGPoint(x: w * 0.12, y: h * 0.92), control: CGPoint(x: w * 0.5, y: h * 0.52))
        }
        p.closeSubpath()
        return p
    }
}

/// Ngôi sao lóe sáng va chạm (Impact Starburst) kiểu hoạt hình dân gian.
struct DNStarburstShape: Shape {
    let points: Int

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outerR = min(rect.width, rect.height) * 0.5
        let innerR = outerR * 0.44
        var path = Path()
        let total = max(4, points) * 2
        for i in 0..<total {
            let angle = (Double(i) / Double(total)) * Double.pi * 2.0 - Double.pi / 2.0
            let r = (i % 2 == 0) ? outerR : innerR
            let pt = CGPoint(
                x: center.x + CGFloat(cos(angle)) * r,
                y: center.y + CGFloat(sin(angle)) * r
            )
            if i == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - 1. Hiệu ứng Vệt Vung Gậy Tre (Swing Arc Trail)

/// Vệt gió lưỡi liềm ánh vàng trắng lướt theo vòng vung của gậy tre!
struct DNSwingArcFXView: View {
    let scale: CGFloat
    @State private var progress: CGFloat = 0

    var body: some View {
        ZStack {
            // Vòng cung vệt sáng vung gậy
            Circle()
                .trim(from: max(0, progress - 0.34), to: min(0.52, progress))
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.05), FolkTheme.brightGold.opacity(0.92), Color.white],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    style: StrokeStyle(lineWidth: 14 * scale, lineCap: .round)
                )
                .frame(width: 118 * scale, height: 118 * scale)
                .rotationEffect(.degrees(175))
                .blur(radius: 1.2)

            // Vệt gió phụ sắc nét bên trong
            Circle()
                .trim(from: max(0, progress - 0.28), to: min(0.48, progress))
                .stroke(
                    Color.white.opacity(0.85),
                    style: StrokeStyle(lineWidth: 4.5 * scale, lineCap: .round)
                )
                .frame(width: 96 * scale, height: 96 * scale)
                .rotationEffect(.degrees(178))
        }
        .opacity(Double(max(0, 1.0 - max(0, (progress - 0.38) / 0.24))))
        .onAppear {
            withAnimation(.easeOut(duration: 0.28)) {
                progress = 0.62
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - 2. Hiệu ứng Đập Trúng & Vỡ Niêu Đất (Parabolic Pottery Shatter + Dust + Impact Flash)

/// Hiệu ứng va chạm lóe sáng + 14 mảnh sành đất nung văng và rơi theo trọng lực thực + bụi gốm/hoa mai!
struct DNClayShatterFXView: View {
    let burst: DNBurstEffect
    let scale: CGFloat
    @State private var startDate = Date()

    private struct ShardSpec {
        let vx: Double
        let vy: Double
        let spinSpeed: Double
        let w: CGFloat
        let h: CGFloat
        let variant: Int
        let shade: Int
    }

    private static let shards: [ShardSpec] = [
        ShardSpec(vx: -195, vy: -190, spinSpeed: -520, w: 20, h: 15, variant: 0, shade: 0),
        ShardSpec(vx: 190,  vy: -205, spinSpeed: 480,  w: 19, h: 14, variant: 3, shade: 1),
        ShardSpec(vx: -235, vy: -95,  spinSpeed: -640, w: 17, h: 12, variant: 1, shade: 2),
        ShardSpec(vx: 240,  vy: -85,  spinSpeed: 610,  w: 18, h: 13, variant: 2, shade: 0),
        ShardSpec(vx: -130, vy: -255, spinSpeed: -390, w: 16, h: 13, variant: 3, shade: 1),
        ShardSpec(vx: 135,  vy: -265, spinSpeed: 410,  w: 17, h: 12, variant: 0, shade: 2),
        ShardSpec(vx: -70,  vy: -285, spinSpeed: -280, w: 14, h: 11, variant: 1, shade: 0),
        ShardSpec(vx: 75,   vy: -275, spinSpeed: 310,  w: 15, h: 10, variant: 2, shade: 1),
        ShardSpec(vx: -165, vy: -20,  spinSpeed: -720, w: 14, h: 10, variant: 0, shade: 2),
        ShardSpec(vx: 175,  vy: -15,  spinSpeed: 690,  w: 13, h: 10, variant: 1, shade: 0),
        ShardSpec(vx: -95,  vy: -145, spinSpeed: -460, w: 12, h: 9,  variant: 2, shade: 1),
        ShardSpec(vx: 105,  vy: -150, spinSpeed: 500,  w: 12, h: 9,  variant: 3, shade: 2),
        ShardSpec(vx: -25,  vy: -220, spinSpeed: -340, w: 11, h: 9,  variant: 0, shade: 0),
        ShardSpec(vx: 30,   vy: -230, spinSpeed: 360,  w: 11, h: 8,  variant: 1, shade: 1)
    ]

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = max(0.0, min(0.95, timeline.date.timeIntervalSince(startDate)))
            let gravity = 760.0
            let flashAlpha = max(0.0, 1.0 - t / 0.22)
            let ringProgress = min(1.0, t / 0.42)
            let dustProgress = min(1.0, t / 0.55)
            let shardFade = t < 0.55 ? 1.0 : max(0.0, 1.0 - (t - 0.55) / 0.35)
            let labelRise = min(1.0, t / 0.28)
            let labelFade = t < 0.65 ? 1.0 : max(0.0, 1.0 - (t - 0.65) / 0.28)

            ZStack {
                // 1. Khói bụi gốm ấm / rơm tỏa ra từ điểm vỡ
                ForEach(0..<5, id: \.self) { i in
                    let ang = Double(i) * (Double.pi * 2.0 / 5.0) + 0.3
                    let dist = CGFloat(dustProgress) * 44.0 * scale
                    Circle()
                        .fill(dustColor.opacity((1.0 - dustProgress) * 0.55))
                        .frame(width: (26 + CGFloat(dustProgress) * 28) * scale, height: (26 + CGFloat(dustProgress) * 28) * scale)
                        .offset(x: CGFloat(cos(ang)) * dist, y: CGFloat(sin(ang)) * dist)
                        .blur(radius: 4)
                }

                // 2. Vòng sóng xung kích đôi
                Circle()
                    .strokeBorder(shockwaveColor, lineWidth: max(1.5, (6.0 - CGFloat(ringProgress) * 5.0) * scale))
                    .frame(width: (30 + CGFloat(ringProgress) * 140) * scale, height: (30 + CGFloat(ringProgress) * 140) * scale)
                    .opacity(1.0 - ringProgress)

                if burst.potKind == .gold || burst.isBullseye {
                    Circle()
                        .strokeBorder(FolkTheme.brightGold, lineWidth: max(1, (4.0 - CGFloat(ringProgress) * 3.5) * scale))
                        .frame(width: (20 + CGFloat(ringProgress) * 180) * scale, height: (20 + CGFloat(ringProgress) * 180) * scale)
                        .opacity((1.0 - ringProgress) * 0.85)
                }

                // 3. Chớp sao va chạm lóe sáng (Impact Flash Starburst)
                if flashAlpha > 0.01 {
                    DNStarburstShape(points: burst.potKind == .gold ? 12 : 8)
                        .fill(
                            RadialGradient(
                                colors: [Color.white, burst.potKind == .gold ? FolkTheme.brightGold : Color.orange],
                                center: .center,
                                startRadius: 2,
                                endRadius: 56 * scale
                            )
                        )
                        .frame(width: (68 + CGFloat(t) * 190) * scale, height: (68 + CGFloat(t) * 190) * scale)
                        .rotationEffect(.degrees(t * 95))
                        .opacity(flashAlpha)
                }

                // 4. 14 mảnh sành đất nung / mảnh vàng / cọng rơm bay theo quỹ đạo parabol có trọng lực!
                ForEach(0..<Self.shards.count, id: \.self) { idx in
                    let sp = Self.shards[idx]
                    let px = CGFloat(sp.vx * t) * scale
                    let py = CGFloat(sp.vy * t + 0.5 * gravity * t * t) * scale
                    let rot = sp.spinSpeed * t

                    Group {
                        if burst.potKind == .straw {
                            Capsule()
                                .fill(shardColor(shade: sp.shade))
                                .frame(width: sp.w * 1.4 * scale, height: max(3.5, sp.h * 0.34) * scale)
                        } else {
                            DNShardShape(variant: sp.variant)
                                .fill(shardColor(shade: sp.shade))
                                .overlay(
                                    DNShardShape(variant: sp.variant)
                                        .stroke(shardEdgeColor, lineWidth: 0.9)
                                )
                                .frame(width: sp.w * scale, height: sp.h * scale)
                        }
                    }
                    .rotationEffect(.degrees(rot))
                    .offset(x: px, y: py)
                    .opacity(shardFade)
                }

                // 5. Tia sao lấp lánh bổ sung cho Niêu Vàng & Đập Chuẩn Tâm
                if burst.potKind == .gold || burst.isBullseye {
                    ForEach(0..<8, id: \.self) { i in
                        let ang = Double(i) * (Double.pi / 4.0) + 0.2
                        let r = CGFloat(min(1.0, t / 0.55)) * 96.0 * scale
                        Image(systemName: "sparkle")
                            .font(.system(size: (13 + CGFloat(i % 3) * 4) * scale, weight: .bold))
                            .foregroundStyle(i % 2 == 0 ? FolkTheme.brightGold : Color.white)
                            .offset(x: CGFloat(cos(ang)) * r, y: CGFloat(sin(ang)) * r - CGFloat(t * 24) * scale)
                            .opacity(max(0.0, 1.0 - t / 0.72))
                    }
                }

                // 6. Bảng điểm nổi bật bay lên ngay tại chỗ vỡ niêu
                VStack(spacing: 2) {
                    Text(burst.headline)
                        .font(.system(size: (burst.potKind == .gold ? 20 : 17) * scale, weight: .black, design: .serif))
                        .foregroundStyle(burst.potKind == .straw ? FolkTheme.parchment : FolkTheme.brightGold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(burst.potKind == .straw ? FolkTheme.darkWood.opacity(0.92) : FolkTheme.lacquerRed.opacity(0.96))
                                .overlay(Capsule().strokeBorder(FolkTheme.brightGold, lineWidth: 1.6))
                        )
                        .shadow(color: Color.black.opacity(0.48), radius: 6, y: 3)
                }
                .scaleEffect(0.68 + CGFloat(labelRise) * 0.42)
                .offset(y: (-28 - CGFloat(t) * 62) * scale)
                .opacity(labelFade)
            }
        }
        .allowsHitTesting(false)
    }

    private var dustColor: Color {
        switch burst.potKind {
        case .clay: return Color(red: 0.90, green: 0.62, blue: 0.40)
        case .gold: return FolkTheme.brightGold
        case .straw: return Color(red: 0.92, green: 0.85, blue: 0.54)
        }
    }

    private var shockwaveColor: Color {
        switch burst.potKind {
        case .clay: return Color(red: 1.0, green: 0.74, blue: 0.34)
        case .gold: return FolkTheme.brightGold
        case .straw: return Color(red: 0.92, green: 0.86, blue: 0.58)
        }
    }

    private var shardEdgeColor: Color {
        burst.potKind == .gold ? Color.white.opacity(0.75) : Color(red: 0.34, green: 0.11, blue: 0.04)
    }

    private func shardColor(shade: Int) -> Color {
        switch burst.potKind {
        case .clay:
            switch shade {
            case 0: return Color(red: 0.84, green: 0.38, blue: 0.18)
            case 1: return Color(red: 0.66, green: 0.25, blue: 0.10)
            default: return Color(red: 0.92, green: 0.52, blue: 0.28)
            }
        case .gold:
            switch shade {
            case 0: return FolkTheme.brightGold
            case 1: return Color(red: 0.95, green: 0.68, blue: 0.12)
            default: return Color(red: 1.0, green: 0.95, blue: 0.65)
            }
        case .straw:
            switch shade {
            case 0: return Color(red: 0.90, green: 0.82, blue: 0.50)
            case 1: return Color(red: 0.74, green: 0.65, blue: 0.36)
            default: return Color(red: 0.96, green: 0.90, blue: 0.62)
            }
        }
    }
}

// MARK: - 3. Hiệu ứng Đập Hụt Niêu Đất (Playful Air Whoosh Swirl + Badge)

/// Hiệu ứng xoáy gió & lời động viên khi vung gậy hụt niêu đất!
struct DNMissWhooshFXView: View {
    let scale: CGFloat
    @State private var animate = false

    var body: some View {
        ZStack {
            // 3 vòng xoáy gió trắng mờ tan ra
            ForEach(0..<3, id: \.self) { idx in
                Circle()
                    .trim(from: 0.05, to: 0.42)
                    .stroke(
                        Color.white.opacity(animate ? 0.0 : 0.72),
                        style: StrokeStyle(lineWidth: (4.0 - CGFloat(idx)) * scale, lineCap: .round)
                    )
                    .frame(
                        width: (36 + CGFloat(idx) * 24 + (animate ? 36 : 0)) * scale,
                        height: (36 + CGFloat(idx) * 24 + (animate ? 36 : 0)) * scale
                    )
                    .rotationEffect(.degrees(Double(idx) * 115 + (animate ? 140 : 0)))
            }

            // Nhãn vui "VÙ! HỤT RỒI!"
            HStack(spacing: 4) {
                Image(systemName: "wind")
                    .font(.system(size: 13 * scale, weight: .bold))
                Text("VÙ! HỤT RỒI!")
                    .font(.system(size: 14.5 * scale, weight: .black, design: .serif))
            }
            .foregroundStyle(FolkTheme.parchment)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(FolkTheme.darkWood.opacity(0.90))
                    .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.75), lineWidth: 1.3))
            )
            .offset(y: animate ? -42 * scale : 0)
            .opacity(animate ? 0.0 : 1.0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.62)) {
                animate = true
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - 4. Hiệu ứng Phần Thưởng Mới Rực Rỡ (New Gift Sunburst Medallion + Confetti)

/// Hiệu ứng bật mở món quà tuổi thơ mới (Hào quang xoay + Huy hiệu Quà Mới! + Hoa mai & pháo giấy)!
struct DNGiftRevealFXView: View {
    let reveal: DNGiftRevealEffect
    let compact: Bool
    @State private var popped = false
    @State private var spinRays = false

    var body: some View {
        let s: CGFloat = compact ? 0.82 : 1.05

        ZStack {
            // Hào quang mặt trời xoay chậm sau món quà
            DNStarburstShape(points: 14)
                .fill(
                    RadialGradient(
                        colors: [
                            FolkTheme.brightGold.opacity(0.68),
                            reveal.gift.accentColor.opacity(0.28),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 10 * s,
                        endRadius: 88 * s
                    )
                )
                .frame(width: 176 * s, height: 176 * s)
                .rotationEffect(.degrees(spinRays ? 55 : 0))

            // Pháo giấy & cánh hoa mai bay xung quanh
            ForEach(0..<10, id: \.self) { i in
                let ang = Double(i) * (Double.pi * 2.0 / 10.0)
                let radius: CGFloat = popped ? (68 + CGFloat(i % 3) * 16) * s : 12 * s
                Group {
                    if i % 2 == 0 {
                        Circle()
                            .fill(i % 4 == 0 ? FolkTheme.brightGold : FolkTheme.emberRed)
                            .frame(width: 7 * s, height: 7 * s)
                    } else {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(reveal.gift.accentColor)
                            .frame(width: 9 * s, height: 5 * s)
                            .rotationEffect(.degrees(popped ? Double(i * 45) : 0))
                    }
                }
                .offset(x: CGFloat(cos(ang)) * radius, y: CGFloat(sin(ang)) * radius)
                .opacity(popped ? 0.0 : 1.0)
            }

            // Thẻ huy hiệu phần thưởng dân gian
            VStack(spacing: 4 * s) {
                if reveal.isNewGift {
                    HStack(spacing: 4) {
                        Image(systemName: "sparkles")
                        Text("QUÀ MỚI!")
                        Image(systemName: "sparkles")
                    }
                    .font(.system(size: 10.5 * s, weight: .black))
                    .foregroundStyle(FolkTheme.darkWood)
                    .padding(.horizontal, 10 * s)
                    .padding(.vertical, 2.5 * s)
                    .background(Capsule().fill(FolkTheme.brightGold))
                    .shadow(color: Color.orange.opacity(0.5), radius: 5, y: 2)
                }

                Text(reveal.gift.emoji)
                    .font(.system(size: 40 * s))
                    .shadow(color: Color.black.opacity(0.35), radius: 5, y: 2)

                Text(reveal.gift.displayName)
                    .font(.system(size: 14 * s, weight: .black, design: .serif))
                    .foregroundStyle(FolkTheme.brightGold)
                    .lineLimit(1)

                Text("+\(reveal.pointsEarned) điểm")
                    .font(.system(size: 11 * s, weight: .black, design: .rounded))
                    .foregroundStyle(FolkTheme.parchment)
            }
            .padding(.horizontal, 18 * s)
            .padding(.vertical, 10 * s)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [FolkTheme.lacquerRed.opacity(0.95), FolkTheme.darkWood.opacity(0.95)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2.2)
                    )
                    .shadow(color: Color.black.opacity(0.55), radius: 14, y: 6)
            )
            .scaleEffect(popped ? 1.0 : 0.45)
        }
        .onAppear {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.60)) {
                popped = true
            }
            withAnimation(.linear(duration: 1.4)) {
                spinRays = true
            }
        }
        .allowsHitTesting(false)
    }
}
