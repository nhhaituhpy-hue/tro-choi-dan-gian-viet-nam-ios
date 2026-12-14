import SwiftUI

/// Sân khấu trung tâm trên chiếu cói:
/// - Đĩa sứ Bát Tràng đặt cân đối chính giữa chiếu với 3 mặt xúc xắc tranh Đông Hồ gọn đẹp, tách bạch không đè nhau.
/// - Các thao tác Đậy Nắp • Xóc Bát • Mở Nắp (và Xóc lại) gắn trực tiếp chuyên nghiệp ngay trên nắp bát sứ,
///   vẫn giữ trọn vẹn thao tác kéo tay "nặn bát" mượt mà!
struct PorcelainStageView: View {
    @ObservedObject var viewModel: BauCuaViewModel
    let stageSize: CGFloat

    @State private var pulseReady = false
    @State private var isDraggingToCover = false

    var body: some View {
        let plateDiameter = stageSize * 0.86
        let dieSize = plateDiameter * 0.228
        let bowlDiameter = plateDiameter * 0.80
        let coverDragProgress = openCoverProgress(plateDiameter: plateDiameter)
        let readyToSnapClose = isDraggingToCover && isWithinCoverSnapZone(plateDiameter: plateDiameter)

        ZStack {
            // 1. Ánh hào quang vàng rực dưới đĩa khi ra 2 mặt hoặc 3 mặt giống nhau
            if viewModel.phase == .revealed, viewModel.currentRoll.tier.isCelebratory {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                FolkTheme.brightGold.opacity(isTriple ? 0.55 : 0.38),
                                FolkTheme.emberRed.opacity(isTriple ? 0.28 : 0.14),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: plateDiameter * 0.15,
                            endRadius: plateDiameter * 0.72
                        )
                    )
                    .frame(width: plateDiameter * 1.38, height: plateDiameter * 1.38)
                    .transition(.opacity.combined(with: .scale(scale: 0.85)))
            }

            // 2. Nhóm Đĩa sứ + 3 xúc xắc gỗ + Nắp bát (cùng rung lắc đồng bộ khi xáo!)
            ZStack {
                // Đĩa sứ Bát Tràng
                AntiquePorcelainPlate(diameter: plateDiameter)

                // 3 viên xúc xắc gỗ tranh Đông Hồ thu gọn vừa mắt & tách bạch hoàn toàn
                ForEach(0..<3, id: \.self) { index in
                    let mascot = viewModel.currentRoll.faces[index]
                    let placement = viewModel.currentRoll.placements[index]
                    let isHighlighted = isDieMatched(mascot)

                    FolkDieView(
                        mascot: mascot,
                        size: dieSize,
                        isMatchedHighlight: isHighlighted,
                        isTripleMatch: isTriple && isHighlighted
                    )
                    .rotationEffect(.degrees(placement.rotationDegrees))
                    .offset(
                        x: placement.normalizedOffsetX * (plateDiameter * 0.435),
                        y: placement.normalizedOffsetY * (plateDiameter * 0.435)
                    )
                    .opacity(viewModel.phase == .shaking ? 0.0 : 1.0)
                }

                // Vòng sáng gợi ý khi kéo chén/bát từ bên ngoài lại gần đĩa để đậy nắp
                if isDraggingToCover {
                    Circle()
                        .strokeBorder(
                            readyToSnapClose ? FolkTheme.goldBorderGradient : LinearGradient(
                                colors: [FolkTheme.warmGold.opacity(0.65), FolkTheme.parchment.opacity(0.4)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            style: StrokeStyle(lineWidth: readyToSnapClose ? 3.6 : 2.2, dash: readyToSnapClose ? [] : [7, 5])
                        )
                        .frame(width: bowlDiameter + 12, height: bowlDiameter + 12)
                        .scaleEffect(readyToSnapClose ? 1.03 : 0.98)
                        .shadow(color: readyToSnapClose ? FolkTheme.brightGold.opacity(0.65) : .clear, radius: 10)
                        .animation(.easeOut(duration: 0.16), value: readyToSnapClose)
                        .allowsHitTesting(false)
                }

                // Vòng sáng dịu gợi ý khi bát đã xáo xong và sẵn sàng mở nắp
                if viewModel.phase == .shaken {
                    Circle()
                        .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2.8)
                        .frame(width: bowlDiameter + 14, height: bowlDiameter + 14)
                        .scaleEffect(pulseReady ? 1.045 : 0.985)
                        .opacity(pulseReady ? 0.92 : 0.45)
                        .allowsHitTesting(false)
                }

                // Nắp bát sứ Bát Tràng tích hợp trực tiếp nút Đậy Nắp / Xóc Bát / Mở Nắp
                // + hỗ trợ cả KÉO CHÉN LÊN ĐĨA để đậy nắp lẫn KÉO NẮP "nặn bát" để mở!
                CeramicBowlLidView(
                    diameter: bowlDiameter,
                    phase: viewModel.phase,
                    pulseReady: pulseReady,
                    onCloseLid: { viewModel.closeLid() },
                    onShakeBowl: { viewModel.shakeBowl() },
                    onOpenLid: { viewModel.openLid() }
                )
                .scaleEffect(viewModel.phase.isLidCoveringPlate ? 1.0 : (0.74 + 0.26 * coverDragProgress))
                .rotationEffect(.degrees(viewModel.phase.isLidCoveringPlate ? 0 : -12.0 * (1.0 - coverDragProgress)))
                .offset(lidBaseOffset(plateDiameter: plateDiameter))
                .offset(viewModel.lidDragOffset)
                .simultaneousGesture(lidInteractionGesture(plateDiameter: plateDiameter))
            }
            .offset(viewModel.shakeOffset)
            .rotationEffect(.degrees(viewModel.shakeAngleDegrees))
            .scaleEffect(viewModel.shakeScale)
        }
        .frame(width: stageSize, height: stageSize)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.15).repeatForever(autoreverses: true)) {
                pulseReady = true
            }
        }
    }

    private var isTriple: Bool {
        if case .tripleMatch = viewModel.currentRoll.tier { return true }
        return false
    }

    private func isDieMatched(_ mascot: Mascot) -> Bool {
        guard viewModel.phase == .revealed else { return false }
        switch viewModel.currentRoll.tier {
        case .doubleMatch(let m), .tripleMatch(let m):
            return m == mascot
        case .normal:
            return false
        }
    }

    private func lidBaseOffset(plateDiameter: CGFloat) -> CGSize {
        if viewModel.phase.isLidCoveringPlate {
            return .zero
        }
        // Khi mở nắp, bát trượt gọn sang bên trái đĩa trên chiếu cói để giữ đĩa nằm cân đối chính giữa chiếu!
        return CGSize(width: -plateDiameter * 0.86, height: -plateDiameter * 0.04)
    }

    /// Tiến độ (0...1) khi người chơi đang kéo chén/bát từ bên ngoài tiến vào tâm đĩa để đậy nắp.
    private func openCoverProgress(plateDiameter: CGFloat) -> CGFloat {
        guard viewModel.phase.canCloseLid, isDraggingToCover else { return 0 }
        let base = lidBaseOffset(plateDiameter: plateDiameter)
        let openDist = max(1, hypot(base.width, base.height))
        let curDist = hypot(base.width + viewModel.lidDragOffset.width, base.height + viewModel.lidDragOffset.height)
        return max(0, min(1, 1.0 - curDist / openDist))
    }

    /// Kiểm tra chén đang kéo đã vào vùng hút để tự đậy lên đĩa chưa.
    private func isWithinCoverSnapZone(plateDiameter: CGFloat) -> Bool {
        let base = lidBaseOffset(plateDiameter: plateDiameter)
        let curDist = hypot(base.width + viewModel.lidDragOffset.width, base.height + viewModel.lidDragOffset.height)
        return curDist <= plateDiameter * 0.56
    }

    /// Kéo tay trực tiếp lên chén/bát:
    /// - Khi bát đang mở (`.openInitial`, `.revealed`): kéo hoặc vuốt chén sang phải bỏ lên đĩa để ĐẬY NẮP song song nút bấm!
    /// - Khi bát đã xóc xong (`.shaken`): kéo nắp "nặn bát" sang bất kỳ hướng nào để MỞ NẮP!
    private func lidInteractionGesture(plateDiameter: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 12, coordinateSpace: .global)
            .onChanged { value in
                if viewModel.phase.canCloseLid {
                    isDraggingToCover = true
                    let clampedX = max(-90, min(plateDiameter * 1.15, value.translation.width))
                    let clampedY = max(-plateDiameter * 0.65, min(plateDiameter * 0.65, value.translation.height))
                    viewModel.lidDragOffset = CGSize(width: clampedX, height: clampedY)
                } else if viewModel.phase.canOpenLid {
                    isDraggingToCover = false
                    let clampedX = max(-180, min(180, value.translation.width))
                    let clampedY = max(-180, min(180, value.translation.height))
                    viewModel.lidDragOffset = CGSize(width: clampedX, height: clampedY)
                }
            }
            .onEnded { value in
                if viewModel.phase.canCloseLid {
                    let base = lidBaseOffset(plateDiameter: plateDiameter)
                    let curDist = hypot(base.width + viewModel.lidDragOffset.width, base.height + viewModel.lidDragOffset.height)
                    let swipedTowardPlate = value.predictedEndTranslation.width >= plateDiameter * 0.42
                        && abs(value.translation.height) <= plateDiameter * 0.7
                    let shouldClose = (curDist <= plateDiameter * 0.56) || swipedTowardPlate

                    isDraggingToCover = false
                    if shouldClose {
                        viewModel.closeLid()
                    } else {
                        withAnimation(.spring(response: 0.34, dampingFraction: 0.76)) {
                            viewModel.lidDragOffset = .zero
                        }
                    }
                    return
                }

                isDraggingToCover = false
                guard viewModel.phase.canOpenLid else {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
                        viewModel.lidDragOffset = .zero
                    }
                    return
                }
                let dist = hypot(value.translation.width, value.translation.height)
                if dist >= 95 {
                    viewModel.openLid()
                } else {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.75)) {
                        viewModel.lidDragOffset = .zero
                    }
                }
            }
    }
}

// MARK: - Đĩa sứ Bát Tràng cổ điển

private struct AntiquePorcelainPlate: View {
    let diameter: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(Color.black.opacity(0.42))
                .frame(width: diameter * 1.03, height: diameter * 1.03)
                .blur(radius: 14)
                .offset(x: 4, y: 12)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.98, green: 0.97, blue: 0.93),
                            Color(red: 0.91, green: 0.89, blue: 0.84),
                            Color(red: 0.77, green: 0.75, blue: 0.70)
                        ],
                        center: UnitPoint(x: 0.36, y: 0.32),
                        startRadius: diameter * 0.08,
                        endRadius: diameter * 0.56
                    )
                )
                .frame(width: diameter, height: diameter)
                .overlay(
                    Circle()
                        .strokeBorder(FolkTheme.porcelainBlue.opacity(0.65), lineWidth: 2.2)
                )

            Circle()
                .strokeBorder(
                    FolkTheme.porcelainBlue.opacity(0.36),
                    style: StrokeStyle(lineWidth: 5.5, dash: [8, 6])
                )
                .frame(width: diameter * 0.90, height: diameter * 0.90)

            Circle()
                .strokeBorder(FolkTheme.porcelainBlue.opacity(0.55), lineWidth: 1.4)
                .frame(width: diameter * 0.84, height: diameter * 0.84)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.97, green: 0.96, blue: 0.91),
                            Color(red: 0.89, green: 0.88, blue: 0.83),
                            Color(red: 0.82, green: 0.81, blue: 0.77)
                        ],
                        center: UnitPoint(x: 0.44, y: 0.40),
                        startRadius: diameter * 0.05,
                        endRadius: diameter * 0.44
                    )
                )
                .frame(width: diameter * 0.81, height: diameter * 0.81)
                .overlay(
                    Circle()
                        .strokeBorder(Color.black.opacity(0.10), lineWidth: 2)
                )

            LotusMedallionWatermark(diameter: diameter * 0.46)
                .opacity(0.16)
        }
    }
}

// MARK: - Nắp bát sứ Bát Tràng tích hợp thẳng nút thao tác Đậy Nắp / Xóc Bát / Mở Nắp

private struct CeramicBowlLidView: View {
    let diameter: CGFloat
    let phase: BowlPhase
    let pulseReady: Bool
    let onCloseLid: () -> Void
    let onShakeBowl: () -> Void
    let onOpenLid: () -> Void

    private var isCovering: Bool { phase.isLidCoveringPlate }

    var body: some View {
        ZStack {
            // Bóng đổ của bát sứ
            Circle()
                .fill(Color.black.opacity(isCovering ? 0.48 : 0.34))
                .frame(width: diameter * 1.02, height: diameter * 1.02)
                .blur(radius: isCovering ? 13 : 9)
                .offset(x: isCovering ? 6 : 4, y: isCovering ? 13 : 8)

            // Thân bát men rạn ngà lam Bát Tràng nhìn từ trên xuống
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.99, green: 0.98, blue: 0.95),
                            Color(red: 0.92, green: 0.91, blue: 0.87),
                            Color(red: 0.78, green: 0.78, blue: 0.75),
                            Color(red: 0.56, green: 0.57, blue: 0.58)
                        ],
                        center: UnitPoint(x: 0.34, y: 0.30),
                        startRadius: diameter * 0.06,
                        endRadius: diameter * 0.54
                    )
                )
                .frame(width: diameter, height: diameter)
                .overlay(
                    Circle()
                        .strokeBorder(FolkTheme.porcelainBlue.opacity(0.68), lineWidth: 2.2)
                )

            // Hoa văn lam cổ quanh thân bát
            Circle()
                .strokeBorder(
                    FolkTheme.porcelainBlue.opacity(0.45),
                    style: StrokeStyle(lineWidth: 6, dash: [10, 5, 3, 5])
                )
                .frame(width: diameter * 0.84, height: diameter * 0.84)

            Circle()
                .strokeBorder(FolkTheme.porcelainBlue.opacity(0.62), lineWidth: 1.5)
                .frame(width: diameter * 0.75, height: diameter * 0.75)

            // Trôn bát (đế bát úp ngược)
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.96, green: 0.95, blue: 0.91),
                            Color(red: 0.85, green: 0.83, blue: 0.78)
                        ],
                        center: UnitPoint(x: 0.38, y: 0.35),
                        startRadius: 4,
                        endRadius: diameter * 0.25
                    )
                )
                .frame(width: diameter * 0.44, height: diameter * 0.44)
                .overlay(
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.9), FolkTheme.porcelainBlue.opacity(0.65), Color.black.opacity(0.28)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 3.0
                        )
                )
                .shadow(color: Color.black.opacity(0.24), radius: 5, x: 2, y: 4)

            // Hoa sen xanh giữa trôn bát
            LotusMedallionWatermark(diameter: diameter * 0.30)
                .opacity(0.55)

            // Ánh men bóng nhẹ (ceramic specular glaze)
            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.40), Color.white.opacity(0.0)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: diameter * 0.44, height: diameter * 0.22)
                .rotationEffect(.degrees(-32))
                .offset(x: -diameter * 0.17, y: -diameter * 0.21)
                .allowsHitTesting(false)

            // Nút chức năng chuyên nghiệp gắn thẳng lên mặt bát theo đúng ngữ cảnh!
            bowlOverlayControls
        }
        .contentShape(Circle())
        .onTapGesture {
            switch phase {
            case .openInitial, .revealed:
                onCloseLid()
            case .closed:
                onShakeBowl()
            case .shaken:
                onOpenLid()
            case .shaking:
                break
            }
        }
        .accessibilityLabel(isCovering ? "Nắp bát sứ Bầu Cua" : "Bát sứ đang mở — chạm để đậy nắp")
    }

    @ViewBuilder
    private var bowlOverlayControls: some View {
        let titleSize = max(11, min(16, diameter * 0.088))
        let subSize = max(8.5, min(11.5, diameter * 0.056))

        switch phase {
        case .openInitial, .revealed:
            // Bát đang mở bên cạnh đĩa -> Nút ĐẬY NẮP nổi bật ngay chính giữa + gợi ý kéo chén lên đĩa
            Button(action: onCloseLid) {
                VStack(spacing: 1.5) {
                    HStack(spacing: 6) {
                        Image(systemName: "tray.and.arrow.down.fill")
                            .font(.system(size: titleSize, weight: .bold))
                        Text("ĐẬY NẮP")
                            .font(.system(size: titleSize, weight: .black, design: .serif))
                            .tracking(0.8)
                    }
                    Text("hoặc kéo lên đĩa")
                        .font(.system(size: max(8, subSize - 0.5), weight: .semibold))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.92))
                }
                .foregroundStyle(FolkTheme.brightGold)
                .padding(.horizontal, max(12, diameter * 0.09))
                .padding(.vertical, max(7, diameter * 0.048))
            }
            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
            .scaleEffect(pulseReady ? 1.04 : 0.99)
            .shadow(color: Color.black.opacity(0.45), radius: 8, y: 4)

        case .closed:
            // Bát đã đậy lên đĩa -> Nút XÓC BÁT ngay chính giữa bát (+ có thể kéo bát để mở)
            VStack(spacing: 6) {
                Button(action: onShakeBowl) {
                    HStack(spacing: 6) {
                        Image(systemName: "dice.fill")
                            .font(.system(size: titleSize + 1, weight: .bold))
                        Text("XÓC BÁT")
                            .font(.system(size: titleSize + 1, weight: .black, design: .serif))
                            .tracking(0.8)
                    }
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, max(14, diameter * 0.10))
                    .padding(.vertical, max(9, diameter * 0.058))
                }
                .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                .scaleEffect(pulseReady ? 1.04 : 0.99)
                .shadow(color: Color.black.opacity(0.45), radius: 8, y: 4)

                Text("Nhấn hoặc lắc máy")
                    .font(.system(size: subSize, weight: .bold))
                    .foregroundStyle(FolkTheme.parchment)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(FolkTheme.darkWood.opacity(0.76)))
                    .allowsHitTesting(false)
            }

        case .shaking:
            // Đang xáo sôi nổi — giữ mặt bát sứ thoáng sạch tự nhiên
            EmptyView()

        case .shaken:
            // Đã xáo xong -> Nút MỞ NẮP (xanh ngọc viền vàng) ngay chính giữa + nút Xóc lại gọn ở mép dưới bát!
            VStack(spacing: max(6, diameter * 0.045)) {
                Button(action: onOpenLid) {
                    VStack(spacing: 1.5) {
                        HStack(spacing: 6) {
                            Image(systemName: "sparkles")
                                .font(.system(size: titleSize + 1, weight: .bold))
                            Text("MỞ NẮP")
                                .font(.system(size: titleSize + 1, weight: .black, design: .serif))
                                .tracking(0.8)
                        }
                        Text("hoặc kéo bát để nặn")
                            .font(.system(size: max(8, subSize - 0.5), weight: .semibold))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.92))
                    }
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, max(14, diameter * 0.10))
                    .padding(.vertical, max(8, diameter * 0.048))
                }
                .buttonStyle(FolkActionButtonStyle(variant: .jadeAccent))
                .scaleEffect(pulseReady ? 1.035 : 0.99)
                .shadow(color: Color.black.opacity(0.45), radius: 8, y: 4)

                Button(action: onShakeBowl) {
                    HStack(spacing: 4) {
                        Image(systemName: "dice.fill")
                            .font(.system(size: max(9, subSize), weight: .bold))
                        Text("Xóc lại")
                            .font(.system(size: max(9.5, subSize + 0.5), weight: .bold, design: .serif))
                    }
                    .foregroundStyle(FolkTheme.parchment)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
            }
            .offset(y: diameter * 0.05)
        }
    }
}

// MARK: - Viên xúc xắc gỗ tranh Đông Hồ (thuần hình ảnh sắc nét, không chữ chú thích)

private struct FolkDieView: View {
    let mascot: Mascot
    let size: CGFloat
    let isMatchedHighlight: Bool
    let isTripleMatch: Bool

    var body: some View {
        let corner = size * 0.20

        ZStack {
            if isMatchedHighlight {
                RoundedRectangle(cornerRadius: corner + 3, style: .continuous)
                    .fill(
                        isTripleMatch
                            ? FolkTheme.brightGold.opacity(0.55)
                            : FolkTheme.warmGold.opacity(0.42)
                    )
                    .frame(width: size + 10, height: size + 10)
                    .blur(radius: 5)
            }

            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(Color.black.opacity(0.38))
                .frame(width: size, height: size)
                .offset(x: 2.5, y: 4.5)
                .blur(radius: 4)

            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [FolkTheme.warmWood, FolkTheme.darkWood],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: size, height: size)
                .overlay(
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .strokeBorder(
                            isMatchedHighlight ? FolkTheme.goldBorderGradient : LinearGradient(
                                colors: [FolkTheme.brightGold.opacity(0.75), FolkTheme.warmGold.opacity(0.45)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: isMatchedHighlight ? 2.4 : 1.4
                        )
                )

            Image(mascot.assetName)
                .resizable()
                .scaledToFill()
                .frame(width: size - 6, height: size - 6)
                .clipShape(RoundedRectangle(cornerRadius: max(4, corner - 2.5), style: .continuous))
        }
        .scaleEffect(isMatchedHighlight ? 1.06 : 1.0)
        .animation(.spring(response: 0.35, dampingFraction: 0.65), value: isMatchedHighlight)
        .accessibilityLabel("Mặt \(mascot.displayName)")
    }
}

// MARK: - Họa tiết đài sen lam Bát Tràng

private struct LotusMedallionWatermark: View {
    let diameter: CGFloat

    var body: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                Capsule()
                    .strokeBorder(FolkTheme.porcelainBlue, lineWidth: 1.4)
                    .frame(width: diameter * 0.22, height: diameter * 0.46)
                    .offset(y: -diameter * 0.24)
                    .rotationEffect(.degrees(Double(i) * 45))
            }
            Circle()
                .strokeBorder(FolkTheme.porcelainBlue, lineWidth: 1.5)
                .frame(width: diameter * 0.22, height: diameter * 0.22)
            Circle()
                .fill(FolkTheme.porcelainBlue)
                .frame(width: diameter * 0.08, height: diameter * 0.08)
        }
        .frame(width: diameter, height: diameter)
    }
}
