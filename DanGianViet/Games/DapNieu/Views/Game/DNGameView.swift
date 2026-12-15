import SwiftUI

/// Sân khấu Hội Làng Đập Niêu Đất:
/// - Tất cả niêu đất giống hệt nhau bên ngoài để tăng kịch tính & bất ngờ khi vỡ!
/// - Hỗ trợ 2 hình thức: Theo Mạng (3 ❤️, trúng 10 liên tiếp hồi +1 ❤️) & Đếm Ngược 1 Phút (60s).
/// - Gậy tre lướt & vung 60/120fps VSync chạm thẳng thân niêu ("BỐP!") -> 18 mảnh sành rơi xuống sân nảy "LOẢNG XOẢNG!".
struct DNGameView: View {
    @StateObject private var vm: DNViewModel
    @ObservedObject var settings: DNSettingsStore
    let onExitToMenu: () -> Void

    @State private var showExitConfirm = false
    @State private var showRules = false
    @State private var showSettings = false

    init(mode: DNGameMode, settings: DNSettingsStore, onExitToMenu: @escaping () -> Void) {
        self._vm = StateObject(wrappedValue: DNViewModel(mode: mode, settings: settings))
        self.settings = settings
        self.onExitToMenu = onExitToMenu
    }

    var body: some View {
        GeometryReader { geo in
            let isCompactH = geo.size.height < 460
            let hPad = max(12, min(26, geo.size.width * 0.024))

            ZStack {
                VStack(spacing: isCompactH ? 6 : 10) {
                    topHUD(isCompactH: isCompactH)

                    festivalStage(isCompactH: isCompactH)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                    bottomControlBar(isCompactH: isCompactH)
                }
                .padding(.horizontal, hPad)
                .padding(.vertical, isCompactH ? 7 : 12)
                .frame(width: geo.size.width, height: geo.size.height)

                // Màn hình chuyển lượt giữa Người 1 -> Người 2 trong chế độ 2 Người (1 Phút)
                if vm.state.awaitingSecondPlayerStart && vm.state.players.count >= 2 {
                    DNSecondPlayerHandoffOverlay(
                        player1: vm.state.players[0],
                        player2: vm.state.players[1],
                        onStartSecondPlayer: { vm.startSecondPlayerTimedRound() }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.94)))
                    .zIndex(18)
                }

                // Bảng tổng kết cuối ván
                if vm.showFinishOverlay {
                    DNFinishOverlayView(
                        state: vm.state,
                        isNewBest: vm.isNewBestRecord,
                        bestScoreForRule: settings.bestScore(for: vm.state.mode.playRule),
                        onPlayAgain: { vm.restartMatch() },
                        onReturnToMenu: {
                            vm.cleanupOnExit()
                            onExitToMenu()
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.94)))
                    .zIndex(20)
                }

                if showExitConfirm {
                    FolkConfirmDialog(
                        icon: "arrow.uturn.backward.circle.fill",
                        title: "Rời Hội Đập Niêu?",
                        message: "Ván chơi đang diễn ra. Bạn có chắc muốn quay về màn hình chọn chế độ không?",
                        cancelTitle: "Chơi tiếp",
                        confirmTitle: "Về Menu",
                        onCancel: { showExitConfirm = false },
                        onConfirm: {
                            showExitConfirm = false
                            vm.cleanupOnExit()
                            onExitToMenu()
                        }
                    )
                    .zIndex(30)
                }
            }
        }
        .background {
            ZStack {
                Image("dn_bg_courtyard")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.28), Color.black.opacity(0.12), Color.black.opacity(0.42)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipped()
            .ignoresSafeArea()
        }
        .onDisappear {
            vm.cleanupOnExit()
        }
        .sheet(isPresented: $showRules) {
            DNRulesGuideView()
        }
        .sheet(isPresented: $showSettings) {
            DNSettingsView(settings: settings)
        }
        .statusBarHidden(true)
    }

    // MARK: - Top HUD (3-Lives Hearts OR 60s Countdown Timer)

    private func topHUD(isCompactH: Bool) -> some View {
        let rule = vm.state.mode.playRule

        return HStack(spacing: isCompactH ? 6 : 10) {
            Button {
                DNSoundManager.shared.play(.uiTap, volume: 0.5)
                let hasProgress = vm.state.players.contains { $0.turnsTaken > 0 }
                if !vm.state.isFinished && hasProgress {
                    showExitConfirm = true
                } else {
                    vm.cleanupOnExit()
                    onExitToMenu()
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    if !isCompactH { Text("Menu") }
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(FolkTheme.parchment)
                .padding(.horizontal, isCompactH ? 9 : 11)
                .frame(minHeight: isCompactH ? 32 : 36)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

            // Trái: Hiển thị ĐỒNG HỒ 60s + tiến độ chuỗi X/10->+10s (chế độ 1 Phút) hoặc 3 TRÁI TIM + tiến độ X/10->❤️ (chế độ Theo Mạng)
            if rule == .timed60s {
                let secInt = Int(ceil(vm.state.timeRemainingSeconds))
                let isUrgent = secInt <= 10 && !vm.state.isFinished
                let activeStreak = vm.state.activePlayer.currentStreak
                let progressToBonus = activeStreak % DNPlayRule.healStreakStep

                HStack(spacing: 6) {
                    Image(systemName: "timer")
                        .font(.system(size: isCompactH ? 12 : 14, weight: .black))
                        .foregroundStyle(isUrgent ? Color.white : FolkTheme.brightGold)
                    Text(String(format: "%02d:%02d", secInt / 60, secInt % 60))
                        .font(.system(size: isCompactH ? 14 : 17, weight: .black, design: .monospaced))
                        .foregroundStyle(isUrgent ? Color.white : FolkTheme.brightGold)

                    if activeStreak > 0 {
                        Text("\(progressToBonus == 0 ? DNPlayRule.healStreakStep : progressToBonus)/10→+10s")
                            .font(.system(size: isCompactH ? 9.5 : 11, weight: .black, design: .rounded))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.white.opacity(0.14)))
                    }
                }
                .padding(.horizontal, 12)
                .frame(minHeight: isCompactH ? 32 : 36)
                .background(
                    Capsule()
                        .fill(isUrgent ? FolkTheme.emberRed : FolkTheme.darkWood.opacity(0.90))
                        .overlay(Capsule().strokeBorder(isUrgent ? Color.white : FolkTheme.brightGold.opacity(0.8), lineWidth: 1.5))
                )
            } else {
                // Chế độ Theo Mạng: hiện trái tim của người đang chơi (hoặc Solo) + tiến độ chuỗi X/10 hồi tim!
                let active = vm.state.activePlayer
                let progressToHeal = active.currentStreak % DNPlayRule.healStreakStep

                HStack(spacing: 7) {
                    heartsRow(lives: active.lives, compact: isCompactH)

                    if active.currentStreak > 0 {
                        Text("\(progressToHeal == 0 ? DNPlayRule.healStreakStep : progressToHeal)/10→❤️")
                            .font(.system(size: isCompactH ? 9.5 : 11, weight: .black, design: .rounded))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Color.white.opacity(0.12)))
                    }
                }
                .padding(.horizontal, 10)
                .frame(minHeight: isCompactH ? 32 : 36)
                .background(
                    Capsule()
                        .fill(FolkTheme.darkWood.opacity(0.90))
                        .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.6), lineWidth: 1.2))
                )
            }

            Spacer(minLength: 4)

            // Giữa: Điểm số 1 người hoặc 2 người
            if vm.state.mode.isTwoPlayers {
                HStack(spacing: 8) {
                    ForEach(Array(vm.state.players.enumerated()), id: \.element.id) { idx, p in
                        let isTurn = (idx == vm.state.activePlayerIndex) && !vm.state.isFinished && !vm.state.awaitingSecondPlayerStart
                        HStack(spacing: 5) {
                            Circle()
                                .fill(idx == 0 ? FolkTheme.emberRed : FolkTheme.jadeGreen)
                                .frame(width: 9, height: 9)
                                .overlay(Circle().strokeBorder(Color.white, lineWidth: 1))
                            Text(p.name)
                                .font(.system(size: isCompactH ? 11 : 13, weight: .bold))
                                .foregroundStyle(isTurn ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.86))
                                .lineLimit(1)
                            Text("\(p.score)đ")
                                .font(.system(size: isCompactH ? 12 : 14, weight: .black, design: .rounded))
                                .foregroundStyle(FolkTheme.brightGold)

                            if rule == .lives {
                                Text("❤️\(p.lives)")
                                    .font(.system(size: isCompactH ? 10 : 11.5, weight: .bold))
                                    .foregroundStyle(p.lives > 0 ? Color.white : FolkTheme.parchment.opacity(0.45))
                            }
                            if isTurn {
                                Text("LƯỢT")
                                    .font(.system(size: 8.5, weight: .black))
                                    .foregroundStyle(FolkTheme.darkWood)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1.5)
                                    .background(Capsule().fill(FolkTheme.brightGold))
                            }
                        }
                        .padding(.horizontal, 10)
                        .frame(minHeight: isCompactH ? 32 : 36)
                        .background(
                            Capsule()
                                .fill(isTurn ? FolkTheme.lacquerRed.opacity(0.95) : FolkTheme.darkWood.opacity(0.85))
                                .overlay(
                                    Capsule().strokeBorder(
                                        isTurn ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.4),
                                        lineWidth: isTurn ? 1.8 : 1
                                    )
                                )
                        )
                    }
                }
            } else if let solo = vm.state.players.first {
                HStack(spacing: 8) {
                    HStack(spacing: 5) {
                        Image(systemName: "star.fill")
                            .foregroundStyle(FolkTheme.brightGold)
                            .font(.system(size: 11.5))
                        Text("\(solo.score) điểm")
                            .font(.system(size: isCompactH ? 12.5 : 15, weight: .black, design: .rounded))
                            .foregroundStyle(FolkTheme.brightGold)
                    }
                    .padding(.horizontal, 12)
                    .frame(minHeight: isCompactH ? 32 : 36)
                    .background(
                        Capsule()
                            .fill(FolkTheme.lacquerRed.opacity(0.92))
                            .overlay(Capsule().strokeBorder(FolkTheme.brightGold, lineWidth: 1.5))
                    )

                    if solo.currentStreak >= 2 {
                        HStack(spacing: 3) {
                            Image(systemName: "flame.fill")
                            Text("x\(solo.currentStreak)")
                        }
                        .font(.system(size: isCompactH ? 11.5 : 13.5, weight: .black, design: .rounded))
                        .foregroundStyle(FolkTheme.darkWood)
                        .padding(.horizontal, 10)
                        .frame(minHeight: isCompactH ? 32 : 36)
                        .background(Capsule().fill(FolkTheme.brightGold))
                    }
                }
            }

            Spacer(minLength: 4)

            HStack(spacing: 6) {
                Button {
                    DNSoundManager.shared.play(.uiTap, volume: 0.5)
                    showRules = true
                } label: {
                    Image(systemName: "book.fill")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(FolkTheme.parchment)
                        .frame(width: isCompactH ? 32 : 36, height: isCompactH ? 32 : 36)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
                .accessibilityLabel("Luật chơi")

                Button {
                    DNSoundManager.shared.play(.uiTap, volume: 0.5)
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(FolkTheme.parchment)
                        .frame(width: isCompactH ? 32 : 36, height: isCompactH ? 32 : 36)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
                .accessibilityLabel("Cài đặt")
            }
        }
    }

    private func heartsRow(lives: Int, compact: Bool) -> some View {
        HStack(spacing: 3) {
            ForEach(0..<DNPlayRule.maxLives, id: \.self) { idx in
                Image(systemName: idx < lives ? "heart.fill" : "heart")
                    .font(.system(size: compact ? 13 : 16, weight: .bold))
                    .foregroundStyle(idx < lives ? Color(red: 0.96, green: 0.24, blue: 0.24) : FolkTheme.parchment.opacity(0.32))
                    .scaleEffect(idx < lives ? 1.0 : 0.88)
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: lives)
            }
        }
    }

    // MARK: - Main Festival Stage (120fps VSync, Identical Mystery Clay Pots, Zero Sightline)

    private func festivalStage(isCompactH: Bool) -> some View {
        GeometryReader { stage in
            let w = stage.size.width
            let h = stage.size.height
            let diff = vm.state.mode.difficulty
            let poleInset = w * 0.055
            let ropeY = h * 0.16
            let baseDrop = h * 0.24
            let potCenterY = ropeY + baseDrop
            let floorY = h * 0.90
            let groundDistance = max(95, floorY - potCenterY)
            let potSize = max(50, min(isCompactH ? 74 : 112, min(w * 0.125, h * 0.34)))
            let gripY = h * 0.95
            let stickLength = max(92, (gripY - potCenterY) * 1.05)

            TimelineView(.animation(paused: (vm.state.isFinished || vm.state.awaitingSecondPlayerStart) && vm.activeBursts.isEmpty && vm.activeMiss == nil)) { timeline in
                let now = timeline.date
                let elapsed = vm.elapsedTime(at: now)
                let strikerNormX = vm.strikerX(at: now)
                let strikerScreenX = CGFloat(strikerNormX) * w
                let stickGripX = strikerScreenX + stickLength * 0.242
                let stickPose = vm.stickPose(at: now)

                ZStack {
                    // Cột tre trái & phải
                    bambooPole(height: h * 0.88)
                        .position(x: poleInset, y: h * 0.52)
                    bambooPole(height: h * 0.88)
                        .position(x: w - poleInset, y: h * 0.52)

                    // Dây thừng treo niêu
                    Path { path in
                        path.move(to: CGPoint(x: poleInset, y: ropeY))
                        path.addQuadCurve(
                            to: CGPoint(x: w - poleInset, y: ropeY),
                            control: CGPoint(x: w * 0.5, y: ropeY + h * 0.055)
                        )
                    }
                    .stroke(
                        LinearGradient(
                            colors: [Color(red: 0.72, green: 0.54, blue: 0.26), Color(red: 0.90, green: 0.74, blue: 0.40), Color(red: 0.72, green: 0.54, blue: 0.26)],
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: isCompactH ? 4 : 6, lineCap: .round)
                    )
                    .shadow(color: Color.black.opacity(0.4), radius: 3, y: 2)

                    // TẤT CẢ niêu đất giống hệt nhau bên ngoài để tăng tối đa tính hồi hộp & bất ngờ!
                    ForEach(vm.state.pots) { pot in
                        if !pot.isBroken {
                            let normX = pot.currentX(at: elapsed, difficulty: diff)
                            let px = CGFloat(normX) * w
                            let sag = ropeSagY(normX: normX, ropeY: ropeY, maxSag: h * 0.028)
                            let py = sag + baseDrop * CGFloat(pot.ropeDropFactor)
                            let swayDeg = pot.swayDegrees(at: elapsed, difficulty: diff)

                            Path { path in
                                path.move(to: CGPoint(x: CGFloat(pot.baseX) * w, y: sag))
                                path.addLine(to: CGPoint(x: px, y: py - potSize * 0.36))
                            }
                            .stroke(Color(red: 0.84, green: 0.70, blue: 0.42), lineWidth: isCompactH ? 2 : 2.8)

                            DNPotView(size: potSize)
                                .rotationEffect(.degrees(swayDeg + vm.ropeJoltDegrees * (pot.slotIndex % 2 == 0 ? 1.0 : -1.0)))
                                .position(x: px, y: py)
                        }
                    }

                    // Hiệu ứng vỡ niêu ("BỐP!" + 18 mảnh sành rơi xuống sân gạch nảy 2 nhịp "LOẢNG XOẢNG!")
                    ForEach(vm.activeBursts) { burst in
                        let bx = CGFloat(burst.x) * w
                        DNClayShatterFXView(
                            burst: burst,
                            groundDistance: groundDistance,
                            scale: isCompactH ? 0.86 : 1.16
                        )
                        .id(burst.id)
                        .position(x: bx, y: potCenterY)
                        .zIndex(11)
                    }

                    // Hiệu ứng đập hụt niêu
                    if let miss = vm.activeMiss {
                        let mx = CGFloat(miss.x) * w
                        DNMissWhooshFXView(scale: isCompactH ? 0.88 : 1.12)
                            .id(miss.id)
                            .position(x: mx, y: potCenterY)
                            .zIndex(11)
                    }

                    // Vệt sáng lưỡi liềm vung gậy tre
                    if let arc = vm.activeSwingArc {
                        let ax = CGFloat(arc.x) * w
                        DNSwingArcFXView(scale: isCompactH ? 0.85 : 1.15)
                            .id(arc.id)
                            .position(x: ax, y: potCenterY + potSize * 0.18)
                            .zIndex(9)
                    }

                    // Huy hiệu bật mở phần thưởng mới
                    if let reveal = vm.activeGiftReveal {
                        DNGiftRevealFXView(reveal: reveal, compact: isCompactH)
                            .id(reveal.id)
                            .position(x: w * 0.5, y: h * 0.44)
                            .transition(.scale(scale: 0.7).combined(with: .opacity))
                            .zIndex(14)
                    }

                    // Thông báo HỒI +1 MẠNG hoặc CỘNG +10 GIÂY nổi bật khi đạt chuỗi 10, 20, 30...!
                    if vm.healBannerActive {
                        HStack(spacing: 6) {
                            Image(systemName: "heart.fill")
                                .foregroundStyle(Color(red: 1.0, green: 0.30, blue: 0.32))
                            Text("CHUỖI 10! TỰ HỒI +1 MẠNG!")
                                .font(.system(size: isCompactH ? 13 : 17, weight: .black, design: .serif))
                                .foregroundStyle(FolkTheme.brightGold)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(FolkTheme.lacquerRed.opacity(0.96))
                                .overlay(Capsule().strokeBorder(FolkTheme.brightGold, lineWidth: 2))
                                .shadow(color: Color.black.opacity(0.55), radius: 10, y: 4)
                        )
                        .position(x: w * 0.5, y: h * 0.22)
                        .transition(.scale(scale: 0.7).combined(with: .opacity))
                        .zIndex(15)
                    } else if let bonusText = vm.bonusTimeBannerText {
                        HStack(spacing: 6) {
                            Image(systemName: "timer")
                                .foregroundStyle(FolkTheme.brightGold)
                            Text(bonusText)
                                .font(.system(size: isCompactH ? 13 : 17, weight: .black, design: .serif))
                                .foregroundStyle(FolkTheme.brightGold)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(FolkTheme.jadeGreen.opacity(0.96))
                                .overlay(Capsule().strokeBorder(FolkTheme.brightGold, lineWidth: 2))
                                .shadow(color: Color.black.opacity(0.55), radius: 10, y: 4)
                        )
                        .position(x: w * 0.5, y: h * 0.22)
                        .transition(.scale(scale: 0.7).combined(with: .opacity))
                        .zIndex(15)
                    }

                    // Cây gậy tre dài lướt & vung mượt 60/120fps chạm thẳng thân niêu
                    DNBambooStickView(length: stickLength, pose: stickPose)
                        .position(x: stickGripX, y: gripY - stickLength * 0.5)
                        .zIndex(8)
                }
                .offset(vm.stageShakeOffset)
                .frame(width: w, height: h)
            }
            .contentShape(Rectangle())
            .onTapGesture {
                vm.triggerSwing()
            }
            .background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(Color.black.opacity(0.16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(FolkTheme.goldBorderGradient.opacity(0.75), lineWidth: 1.8)
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
    }

    private func ropeSagY(normX: Double, ropeY: CGFloat, maxSag: CGFloat) -> CGFloat {
        let t = max(0, min(1, (normX - 0.055) / 0.89))
        let parabola = 4.0 * t * (1.0 - t)
        return ropeY + maxSag * CGFloat(parabola)
    }

    private func bambooPole(height: CGFloat) -> some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(red: 0.34, green: 0.56, blue: 0.24), Color(red: 0.20, green: 0.38, blue: 0.14)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: 12, height: height)
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.black.opacity(0.35), lineWidth: 1))

            Circle()
                .fill(FolkTheme.lacquerRed)
                .frame(width: 18, height: 18)
                .overlay(Circle().strokeBorder(FolkTheme.brightGold, lineWidth: 1.6))
                .offset(y: -4)
        }
    }

    // MARK: - Bottom Bar

    private func bottomControlBar(isCompactH: Bool) -> some View {
        let currentGifts = vm.state.activePlayer.collectedGifts

        return HStack(spacing: isCompactH ? 10 : 16) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(vm.feedbackHeadline)
                        .font(.system(size: isCompactH ? 12.5 : 15, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    if !currentGifts.isEmpty {
                        Text("• \(currentGifts.count) quà")
                            .font(.system(size: isCompactH ? 10.5 : 12, weight: .bold))
                            .foregroundStyle(FolkTheme.warmGold)
                    }
                }

                if currentGifts.isEmpty {
                    Text(vm.feedbackSubtitle)
                        .font(.system(size: isCompactH ? 10.5 : 12, weight: .medium))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.88))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 5) {
                            ForEach(Array(currentGifts.reversed().prefix(10).enumerated()), id: \.offset) { _, gift in
                                HStack(spacing: 3) {
                                    Text(gift.emoji)
                                        .font(.system(size: isCompactH ? 12 : 14))
                                    Text(gift.displayName)
                                        .font(.system(size: isCompactH ? 9.5 : 11, weight: .bold))
                                        .foregroundStyle(FolkTheme.parchment)
                                }
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2.5)
                                .background(
                                    Capsule()
                                        .fill(gift.accentColor.opacity(0.32))
                                        .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.45), lineWidth: 0.8))
                                )
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, isCompactH ? 6 : 9)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(FolkTheme.darkWood.opacity(0.88))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(FolkTheme.warmGold.opacity(0.55), lineWidth: 1.2))
            )

            Button {
                vm.triggerSwing()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: isCompactH ? 15 : 19, weight: .black))
                    Text(vm.state.mode.isTwoPlayers ? "ĐẬP! (\(vm.state.activePlayer.name))" : "ĐẬP NIÊU!")
                        .font(.system(size: isCompactH ? 14 : 18, weight: .black, design: .serif))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .foregroundStyle(FolkTheme.brightGold)
                .padding(.horizontal, isCompactH ? 18 : 28)
                .frame(minWidth: isCompactH ? 145 : 210, minHeight: isCompactH ? 44 : 56)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
            .disabled(vm.isSwinging || vm.state.isFinished || vm.state.awaitingSecondPlayerStart)
        }
    }
}

/// Bảng chuyển lượt giữa Người 1 -> Người 2 trong chế độ 2 Người (1 Phút).
private struct DNSecondPlayerHandoffOverlay: View {
    let player1: DNPlayerScore
    let player2: DNPlayerScore
    let onStartSecondPlayer: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.66)
                .ignoresSafeArea()

            VStack(spacing: 14) {
                HStack(spacing: 8) {
                    Image(systemName: "timer")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(FolkTheme.lacquerRed)
                    Text("HẾT 1 PHÚT LƯỢT \(player1.name.uppercased())!")
                        .font(.system(size: 20, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.lacquerRed)
                        .multilineTextAlignment(.center)
                }

                Text("\(player1.name) đạt \(player1.score) điểm (vỡ \(player1.smashedCount) niêu)!")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(FolkTheme.inkBrown)

                Text("Trao iPad cho \(player2.name) để bước vào 60 giây tranh tài nhé!")
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(FolkTheme.subtleInk)
                    .multilineTextAlignment(.center)

                Button {
                    onStartSecondPlayer()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                        Text("BẮT ĐẦU 60 GIÂY CỦA \(player2.name.uppercased())!")
                            .font(.system(size: 14.5, weight: .black, design: .serif))
                    }
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 12)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                .padding(.top, 4)
            }
            .padding(.horizontal, 26)
            .padding(.vertical, 22)
            .frame(maxWidth: 460)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(FolkTheme.parchmentGradient)
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 3))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(FolkTheme.lacquerRed.opacity(0.32), lineWidth: 1.2).padding(6))
                    .shadow(color: Color.black.opacity(0.6), radius: 22, y: 10)
            )
            .padding(.horizontal, 20)
        }
    }
}

/// Bảng tổng kết 3 Ngôi Sao Vàng & Bộ Sưu Tập Quà Tuổi Thơ cuối ván!
private struct DNFinishOverlayView: View {
    let state: DNMatchState
    let isNewBest: Bool
    let bestScoreForRule: Int
    let onPlayAgain: () -> Void
    let onReturnToMenu: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.66)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                Text("CHẾ ĐỘ \(state.mode.playRule.shortName.uppercased()) • \(state.mode.difficulty.displayName.uppercased())")
                    .font(.system(size: 10.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(FolkTheme.subtleInk)

                if state.mode.isTwoPlayers {
                    let winnerText: String = {
                        if let idx = state.twoPlayerWinnerIndex {
                            return "QUÁN QUÂN: \(state.players[idx].name.uppercased())!"
                        }
                        return "HÒA NHAU THẬT VUI!"
                    }()

                    HStack(spacing: 8) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(FolkTheme.lacquerRed)
                        Text(winnerText)
                            .font(.system(size: 22, weight: .black, design: .serif))
                            .foregroundStyle(FolkTheme.lacquerRed)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }

                    HStack(spacing: 12) {
                        ForEach(Array(state.players.enumerated()), id: \.element.id) { idx, p in
                            let isWin = state.twoPlayerWinnerIndex == idx
                            VStack(spacing: 5) {
                                Text(p.name)
                                    .font(.system(size: 15, weight: .black, design: .serif))
                                    .foregroundStyle(FolkTheme.inkBrown)
                                Text("\(p.score) điểm")
                                    .font(.system(size: 22, weight: .black, design: .rounded))
                                    .foregroundStyle(FolkTheme.lacquerRed)
                                Text("Vỡ \(p.smashedCount) niêu • Chuỗi x\(p.bestStreak)")
                                    .font(.system(size: 11.5, weight: .semibold))
                                    .foregroundStyle(FolkTheme.subtleInk)
                            }
                            .padding(.vertical, 10)
                            .padding(.horizontal, 14)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(isWin ? FolkTheme.brightGold.opacity(0.32) : Color.white.opacity(0.55))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(isWin ? FolkTheme.lacquerRed : FolkTheme.warmGold.opacity(0.5), lineWidth: isWin ? 2 : 1)
                                    )
                            )
                        }
                    }
                } else if let solo = state.players.first {
                    let stars = state.soloStarRating

                    HStack(spacing: 10) {
                        ForEach(1...3, id: \.self) { idx in
                            Image(systemName: idx <= stars ? "star.fill" : "star")
                                .font(.system(size: idx == 2 ? 36 : 28, weight: .bold))
                                .foregroundStyle(idx <= stars ? Color(red: 0.96, green: 0.68, blue: 0.08) : FolkTheme.subtleInk.opacity(0.35))
                                .shadow(color: idx <= stars ? Color.orange.opacity(0.45) : .clear, radius: 6, y: 2)
                        }
                    }

                    Text(stars == 3 ? "XUẤT SẮC QUÁ!" : (stars == 2 ? "GIỎI LẮM!" : "HOÀN THÀNH HỘI LÀNG!"))
                        .font(.system(size: 22, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.lacquerRed)

                    HStack(spacing: 14) {
                        statBox(title: "TỔNG ĐIỂM", value: "\(solo.score)")
                        statBox(title: "VỠ NIÊU", value: "\(solo.smashedCount)")
                        statBox(title: "CHUỖI DÀI NHẤT", value: "x\(solo.bestStreak)")
                    }

                    if isNewBest {
                        Text("KỶ LỤC MỚI (\(state.mode.playRule.shortName))! \(bestScoreForRule) điểm")
                            .font(.system(size: 12, weight: .black))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(FolkTheme.lacquerRed))
                    }

                    if !solo.collectedGifts.isEmpty {
                        VStack(spacing: 5) {
                            Text("QUÀ TUỔI THƠ ĐÃ MỞ ĐƯỢC (\(solo.collectedGifts.count))")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(FolkTheme.subtleInk)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(Array(solo.collectedGifts.enumerated()), id: \.offset) { _, gift in
                                        HStack(spacing: 4) {
                                            Text(gift.emoji)
                                            Text(gift.displayName)
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(FolkTheme.inkBrown)
                                        }
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 4)
                                        .background(
                                            Capsule()
                                                .fill(Color.white.opacity(0.75))
                                                .overlay(Capsule().strokeBorder(FolkTheme.warmGold, lineWidth: 1))
                                        )
                                    }
                                }
                            }
                        }
                    }
                }

                HStack(spacing: 12) {
                    Button {
                        onReturnToMenu()
                    } label: {
                        Text("Về Menu")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(FolkTheme.parchment)
                            .frame(minWidth: 115)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                    Button {
                        onPlayAgain()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.clockwise")
                            Text("Chơi Lại Nào!")
                        }
                        .font(.system(size: 14.5, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(minWidth: 155)
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 18)
            .frame(maxWidth: 495)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(FolkTheme.parchmentGradient)
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 3))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(FolkTheme.lacquerRed.opacity(0.32), lineWidth: 1.2).padding(6))
                    .shadow(color: Color.black.opacity(0.6), radius: 22, y: 10)
            )
            .padding(.horizontal, 20)
        }
    }

    private func statBox(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(FolkTheme.subtleInk)
            Text(value)
                .font(.system(size: 18, weight: .black, design: .rounded))
                .foregroundStyle(FolkTheme.lacquerRed)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Color.white.opacity(0.65))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(FolkTheme.warmGold.opacity(0.6), lineWidth: 1))
        )
    }
}
