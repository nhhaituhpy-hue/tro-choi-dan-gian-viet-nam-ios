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

// MARK: - 2. Hiệu ứng Đập Trúng ("BỐP!") & Vỡ Niêu Rơi Xuống Đất Nảy Loảng Xoảng

/// Hiệu ứng va chạm lóe sáng + 18 mảnh sành đất nung văng tung, rơi xuống tận mặt sân gạch,
/// nảy 2 nhịp tung bụi gạch và nằm rải rác trên sân trước khi mờ dần!
struct DNClayShatterFXView: View {
    let burst: DNBurstEffect
    /// Khoảng cách thẳng đứng thực tế từ tâm niêu đất xuống mặt sân gạch đỏ!
    let groundDistance: CGFloat
    let scale: CGFloat
    @State private var startDate = Date()

    private struct ShardSpec {
        let vx: Double
        let vy: Double
        let bounce: Double
        let spinSpeed: Double
        let landAngle: Double
        let w: CGFloat
        let h: CGFloat
        let variant: Int
        let shade: Int
    }

    private static let shards: [ShardSpec] = [
        ShardSpec(vx: -210, vy: -175, bounce: 0.36, spinSpeed: -560, landAngle: -14, w: 22, h: 16, variant: 3, shade: 0),
        ShardSpec(vx: 205,  vy: -195, bounce: 0.34, spinSpeed: 520,  landAngle: 12,  w: 21, h: 15, variant: 0, shade: 1),
        ShardSpec(vx: -255, vy: -80,  bounce: 0.30, spinSpeed: -680, landAngle: 8,   w: 18, h: 13, variant: 1, shade: 2),
        ShardSpec(vx: 260,  vy: -75,  bounce: 0.32, spinSpeed: 640,  landAngle: -10, w: 19, h: 13, variant: 2, shade: 0),
        ShardSpec(vx: -145, vy: -245, bounce: 0.40, spinSpeed: -420, landAngle: 18,  w: 17, h: 13, variant: 3, shade: 1),
        ShardSpec(vx: 150,  vy: -255, bounce: 0.38, spinSpeed: 440,  landAngle: -16, w: 18, h: 12, variant: 0, shade: 2),
        ShardSpec(vx: -85,  vy: -275, bounce: 0.42, spinSpeed: -320, landAngle: 6,   w: 15, h: 11, variant: 1, shade: 0),
        ShardSpec(vx: 90,   vy: -265, bounce: 0.41, spinSpeed: 350,  landAngle: -8,  w: 16, h: 11, variant: 2, shade: 1),
        ShardSpec(vx: -175, vy: -15,  bounce: 0.28, spinSpeed: -740, landAngle: 15,  w: 15, h: 10, variant: 0, shade: 2),
        ShardSpec(vx: 180,  vy: -10,  bounce: 0.29, spinSpeed: 710,  landAngle: -12, w: 14, h: 10, variant: 1, shade: 0),
        ShardSpec(vx: -110, vy: -130, bounce: 0.35, spinSpeed: -490, landAngle: -6,  w: 14, h: 10, variant: 2, shade: 1),
        ShardSpec(vx: 115,  vy: -140, bounce: 0.36, spinSpeed: 510,  landAngle: 10,  w: 13, h: 9,  variant: 3, shade: 2),
        ShardSpec(vx: -38,  vy: -210, bounce: 0.39, spinSpeed: -380, landAngle: 4,   w: 12, h: 9,  variant: 0, shade: 0),
        ShardSpec(vx: 42,   vy: -220, bounce: 0.37, spinSpeed: 400,  landAngle: -5,  w: 12, h: 8,  variant: 1, shade: 1),
        ShardSpec(vx: -135, vy: 25,   bounce: 0.25, spinSpeed: -620, landAngle: 11,  w: 11, h: 8,  variant: 2, shade: 0),
        ShardSpec(vx: 128,  vy: 30,   bounce: 0.26, spinSpeed: 590,  landAngle: -9,  w: 11, h: 8,  variant: 3, shade: 2),
        ShardSpec(vx: -60,  vy: -60,  bounce: 0.33, spinSpeed: -510, landAngle: 7,   w: 10, h: 7,  variant: 0, shade: 1),
        ShardSpec(vx: 64,   vy: -55,  bounce: 0.34, spinSpeed: 470,  landAngle: -7,  w: 10, h: 7,  variant: 1, shade: 2)
    ]

    /// Tính tọa độ (x, y), góc xoay và trạng thái chạm sàn gạch chính xác với 2 lần nảy!
    private func shardPhysics(sp: ShardSpec, t: Double, floorY: Double, g: Double, s: Double) -> (x: CGFloat, y: CGFloat, rot: Double, bounced: Bool, bounceTime: Double) {
        let vx0 = sp.vx * s
        let vy0 = sp.vy * s
        // Nghiệm dương của phương trình: vy0*t1 + 0.5*g*t1^2 = floorY
        let disc = max(0.0, vy0 * vy0 + 2.0 * g * floorY)
        let t1 = max(0.05, (-vy0 + sqrt(disc)) / g)

        if t < t1 {
            let x = vx0 * t
            let y = vy0 * t + 0.5 * g * t * t
            return (CGFloat(x), CGFloat(y), sp.spinSpeed * t, false, t1)
        }

        // Lần chạm sân gạch thứ nhất -> nảy lên!
        let x1 = vx0 * t1
        let vImpact1 = vy0 + g * t1
        let vy1 = -vImpact1 * sp.bounce
        let vx1 = vx0 * 0.52
        let dt1 = t - t1
        let air1 = max(0.04, -2.0 * vy1 / g)

        if dt1 < air1 {
            let x = x1 + vx1 * dt1
            let y = min(floorY, floorY + vy1 * dt1 + 0.5 * g * dt1 * dt1)
            let rot = sp.spinSpeed * t1 + (sp.spinSpeed * 0.45) * dt1
            return (CGFloat(x), CGFloat(y), rot, true, t1)
        }

        // Lần nảy nhẹ thứ hai rồi trượt ngắn và nằm yên trên mặt sân gạch!
        let x2 = x1 + vx1 * air1
        let vy2 = vy1 * 0.42
        let vx2 = vx1 * 0.42
        let dt2 = dt1 - air1
        let air2 = max(0.03, -2.0 * vy2 / g)

        if dt2 < air2 {
            let x = x2 + vx2 * dt2
            let y = min(floorY, floorY + vy2 * dt2 + 0.5 * g * dt2 * dt2)
            let rot = sp.landAngle + (1.0 - dt2 / air2) * 28.0
            return (CGFloat(x), CGFloat(y), rot, true, t1)
        }

        // Nằm rải rác trên sân gạch đỏ
        let skid = min(0.14, dt2 - air2)
        let xFinal = x2 + vx2 * air2 + (vx2 * 0.35) * skid
        return (CGFloat(xFinal), CGFloat(floorY), sp.landAngle, true, t1)
    }

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = max(0.0, min(1.55, timeline.date.timeIntervalSince(startDate)))
            let floorY = Double(max(95, groundDistance))
            // Trọng lực tỉ lệ theo chiều cao sân để mảnh vỡ chạm đất đúng ~0.28s–0.44s khớp tiếng "loảng xoảng"!
            let gravity = max(920.0, floorY * 5.2)
            let flashAlpha = max(0.0, 1.0 - t / 0.22)
            let ringProgress = min(1.0, t / 0.40)
            let dustProgress = min(1.0, t / 0.52)
            let shardFade = t < 1.18 ? 1.0 : max(0.0, 1.0 - (t - 1.18) / 0.34)
            let labelRise = min(1.0, t / 0.26)
            let labelFade = t < 0.80 ? 1.0 : max(0.0, 1.0 - (t - 0.80) / 0.30)
            let bopPopFade = t < 0.24 ? 1.0 : max(0.0, 1.0 - (t - 0.24) / 0.14)
            // Elastic overshoot bounce kiểu chữ Perfect x2, x3, x4 của Audition!
            let elasticPop: CGFloat = {
                if t < 0.12 {
                    let u = t / 0.12
                    return CGFloat(0.38 + 0.96 * u) // vọt lên 1.34
                } else if t < 0.24 {
                    let u = (t - 0.12) / 0.12
                    return CGFloat(1.34 - 0.34 * u) // nhún nhẹ về 1.00
                }
                return 1.0
            }()

            ZStack {
                // 1. Khói bụi gốm ấm tỏa ra ngay điểm đập vỡ trên dây
                ForEach(0..<5, id: \.self) { i in
                    let ang = Double(i) * (Double.pi * 2.0 / 5.0) + 0.3
                    let dist = CGFloat(dustProgress) * 46.0 * scale
                    Circle()
                        .fill(dustColor.opacity((1.0 - dustProgress) * 0.58))
                        .frame(width: (26 + CGFloat(dustProgress) * 30) * scale, height: (26 + CGFloat(dustProgress) * 30) * scale)
                        .offset(x: CGFloat(cos(ang)) * dist, y: CGFloat(sin(ang)) * dist)
                        .blur(radius: 4)
                }

                // 2. Vòng sóng xung kích va chạm
                Circle()
                    .strokeBorder(shockwaveColor, lineWidth: max(1.5, (6.5 - CGFloat(ringProgress) * 5.2) * scale))
                    .frame(width: (30 + CGFloat(ringProgress) * 145) * scale, height: (30 + CGFloat(ringProgress) * 145) * scale)
                    .opacity(1.0 - ringProgress)

                if burst.potKind == .gold || burst.isBullseye || burst.streak >= 5 {
                    Circle()
                        .strokeBorder(FolkTheme.brightGold, lineWidth: max(1, (4.2 - CGFloat(ringProgress) * 3.6) * scale))
                        .frame(width: (20 + CGFloat(ringProgress) * 185) * scale, height: (20 + CGFloat(ringProgress) * 185) * scale)
                        .opacity((1.0 - ringProgress) * 0.88)
                }

                // 3. Chớp sao va chạm lóe sáng + chữ "BỐP!" giòn tan ngay khoảnh khắc gậy chạm niêu!
                if flashAlpha > 0.01 {
                    DNStarburstShape(points: burst.potKind == .gold ? 12 : 9)
                        .fill(
                            RadialGradient(
                                colors: [Color.white, burst.potKind == .gold ? FolkTheme.brightGold : Color.orange],
                                center: .center,
                                startRadius: 2,
                                endRadius: 60 * scale
                            )
                        )
                        .frame(width: (72 + CGFloat(t) * 200) * scale, height: (72 + CGFloat(t) * 200) * scale)
                        .rotationEffect(.degrees(t * 95))
                        .opacity(flashAlpha)
                }

                if bopPopFade > 0.01 && burst.potKind != .straw && burst.streak < 2 {
                    Text("BỐP!")
                        .font(.system(size: 26 * scale, weight: .black, design: .serif))
                        .foregroundStyle(Color.white)
                        .shadow(color: FolkTheme.lacquerRed, radius: 1.5, x: 0, y: 2)
                        .shadow(color: Color.black.opacity(0.6), radius: 6, y: 3)
                        .scaleEffect(0.7 + CGFloat(min(1.0, t / 0.12)) * 0.55)
                        .rotationEffect(.degrees(-8))
                        .opacity(bopPopFade)
                }

                // 4. 18 mảnh sành vỡ rơi xuống mặt sân gạch, nảy 2 nhịp tung bụi gạch & nằm rải trên sân!
                ForEach(0..<Self.shards.count, id: \.self) { idx in
                    let sp = Self.shards[idx]
                    let phys = shardPhysics(sp: sp, t: t, floorY: floorY, g: gravity, s: Double(scale))
                    let floorDustAge = t - phys.bounceTime

                    ZStack {
                        // Bóng mảnh sành trên mặt sân khi chạm đất
                        if phys.bounced {
                            Ellipse()
                                .fill(Color.black.opacity(0.32 * shardFade))
                                .frame(width: sp.w * 0.9 * scale, height: max(3, sp.h * 0.32) * scale)
                                .offset(x: phys.x, y: CGFloat(floorY) + 4 * scale)
                        }

                        // Bụi nhỏ tung lên từ mặt sân gạch ngay khi mảnh vỡ đập xuống!
                        if floorDustAge >= 0 && floorDustAge < 0.24 && idx % 2 == 0 {
                            let dp = floorDustAge / 0.24
                            Circle()
                                .fill(dustColor.opacity((1.0 - dp) * 0.6))
                                .frame(width: (8 + CGFloat(dp) * 18) * scale, height: (6 + CGFloat(dp) * 12) * scale)
                                .offset(x: phys.x, y: CGFloat(floorY) - CGFloat(dp * 6) * scale)
                                .blur(radius: 1.8)
                        }

                        // Mảnh sành vỡ / mảnh vàng / cọng rơm
                        Group {
                            if burst.potKind == .straw {
                                Capsule()
                                    .fill(shardColor(shade: sp.shade))
                                    .frame(width: sp.w * 1.45 * scale, height: max(3.5, sp.h * 0.34) * scale)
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
                        .rotationEffect(.degrees(phys.rot))
                        .offset(x: phys.x, y: phys.y)
                        .opacity(shardFade)
                    }
                }

                // 5. Tia sao lấp lánh cho Niêu Vàng, Đập Chuẩn Tâm hoặc Chuỗi >= 5
                if burst.potKind == .gold || burst.isBullseye || burst.streak >= 5 {
                    ForEach(0..<8, id: \.self) { i in
                        let ang = Double(i) * (Double.pi / 4.0) + 0.2
                        let r = CGFloat(min(1.0, t / 0.55)) * 98.0 * scale
                        Image(systemName: "sparkle")
                            .font(.system(size: (13 + CGFloat(i % 3) * 4) * scale, weight: .bold))
                            .foregroundStyle(i % 2 == 0 ? FolkTheme.brightGold : Color.white)
                            .offset(x: CGFloat(cos(ang)) * r, y: CGFloat(sin(ang)) * r - CGFloat(t * 24) * scale)
                            .opacity(max(0.0, 1.0 - t / 0.72))
                    }
                }

                // 6. Chữ Combo kiểu Audition (x2, x3, x4, x5... x10!) bật tung ngay tại vị trí niêu vỡ!
                VStack(spacing: 2 * scale) {
                    if burst.streak >= 2 {
                        let tierTitle: String = {
                            if burst.healedLife { return "HỒI +1 ❤️" }
                            if burst.bonusSecondsAdded > 0 { return "THƯỞNG +10s" }
                            if burst.potKind == .gold { return "KHO BÁU" }
                            if burst.streak >= 10 { return "HUYỀN THOẠI" }
                            if burst.streak >= 5 { return "SIÊU ĐỈNH" }
                            return burst.isBullseye ? "CHUẨN TÂM" : "TUYỆT VỜI"
                        }()

                        let comboGradient: LinearGradient = {
                            if burst.streak >= 10 {
                                return LinearGradient(
                                    colors: [Color.white, FolkTheme.brightGold, Color(red: 1.0, green: 0.42, blue: 0.14)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            } else if burst.streak >= 5 {
                                return LinearGradient(
                                    colors: [Color.white, FolkTheme.brightGold, Color.orange],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            } else {
                                return LinearGradient(
                                    colors: [Color.white, FolkTheme.brightGold],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            }
                        }()

                        Text(tierTitle)
                            .font(.system(size: 12 * scale, weight: .black, design: .serif))
                            .tracking(1.2)
                            .foregroundStyle(Color.white)
                            .shadow(color: FolkTheme.lacquerRed, radius: 2, y: 1.5)

                        HStack(alignment: .firstTextBaseline, spacing: 1) {
                            Text("X")
                                .font(.system(size: (burst.streak >= 10 ? 28 : 24) * scale, weight: .black, design: .rounded))
                            Text("\(burst.streak)")
                                .font(.system(size: (burst.streak >= 10 ? 40 : (burst.streak >= 5 ? 36 : 32)) * scale, weight: .black, design: .rounded))
                        }
                        .foregroundStyle(comboGradient)
                        .shadow(color: FolkTheme.lacquerRed, radius: 1.5, x: 0, y: 2.5)
                        .shadow(color: Color.black.opacity(0.65), radius: 7, y: 4)

                        if burst.pointsEarned > 0 {
                            Text("+\(burst.pointsEarned)")
                                .font(.system(size: 13 * scale, weight: .black, design: .rounded))
                                .foregroundStyle(FolkTheme.brightGold)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 2)
                                .background(
                                    Capsule()
                                        .fill(FolkTheme.lacquerRed.opacity(0.94))
                                        .overlay(Capsule().strokeBorder(FolkTheme.brightGold, lineWidth: 1.2))
                                )
                        }
                    } else {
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
                }
                .scaleEffect(burst.streak >= 2 ? elasticPop : (0.68 + CGFloat(labelRise) * 0.42))
                .offset(y: (-28 - CGFloat(t) * 52) * scale)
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
