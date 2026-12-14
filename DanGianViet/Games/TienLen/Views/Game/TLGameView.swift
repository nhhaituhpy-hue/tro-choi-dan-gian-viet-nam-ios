import SwiftUI

/// Bàn chơi Tiến Lên Miền Nam 4 người trên chiếu cói sân gạch đỏ dưới bóng cây đa (Landscape):
/// - Nút Bắt Đầu Ván -> Hoạt ảnh xáo bộ bài (riffle shuffle) -> Chia từng lá bay về 4 nhà.
/// - Hiệu ứng bài bay mượt từ đúng ghế từng người đánh ra giữa chiếu với nhịp chậm rãi dễ theo dõi.
/// - Hiệu ứng phát sáng vàng rực & dải báo nổi bật rõ ràng mỗi khi tới lượt Bạn ra bài!
struct TLGameView: View {
    @ObservedObject var settings: TLSettingsStore
    @StateObject private var viewModel: TienLenViewModel
    let onExitToMenu: () -> Void

    @State private var showRulesSheet = false
    @State private var showSettingsSheet = false
    @State private var showRestartConfirm = false
    @State private var showExitConfirm = false
    @State private var turnGlowPulse = false

    init(difficulty: TLAIDifficulty, settings: TLSettingsStore, onExitToMenu: @escaping () -> Void) {
        self.settings = settings
        self.onExitToMenu = onExitToMenu
        _viewModel = StateObject(wrappedValue: TienLenViewModel(difficulty: difficulty, settings: settings))
    }

    var body: some View {
        ZStack {
            GeometryReader { geo in
                let isCompactH = geo.size.height < 460
                let isCompactW = geo.size.width < 760
                let hPad = max(10, min(24, geo.size.width * 0.022))

                VStack(spacing: isCompactH ? 3 : 6) {
                    // 1. Thanh công cụ trên cùng
                    topToolbar(isCompactH: isCompactH, isCompactW: isCompactW)
                        .padding(.horizontal, hPad)
                        .zIndex(20)

                    // 2. Ghế Đối Thủ Phía Trên (Seat 2 — Cô Tư)
                    opponentBadge(player: viewModel.players[2], compact: isCompactH, horizontalCards: true)

                    // 3. Hàng giữa: Đối thủ Trái (Seat 3) + Sân khấu giữa chiếu (Xáo / Chia / Đánh bài) + Đối thủ Phải (Seat 1)
                    HStack(spacing: isCompactW ? 8 : 16) {
                        opponentBadge(player: viewModel.players[3], compact: isCompactH, horizontalCards: false)
                            .frame(width: isCompactW ? 88 : 118)

                        centerTableArena(geo: geo, isCompactH: isCompactH)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        opponentBadge(player: viewModel.players[1], compact: isCompactH, horizontalCards: false)
                            .frame(width: isCompactW ? 88 : 118)
                    }
                    .padding(.horizontal, hPad)
                    .frame(maxHeight: .infinity)

                    // 4. Hàng nút thao tác người chơi (hoặc thông báo chặt Đôi Heo ngồi không!)
                    if let fourPairCombo = viewModel.pendingHumanFourPairCombo {
                        fourPairInterruptBar(combo: fourPairCombo, isCompactH: isCompactH)
                            .padding(.horizontal, hPad)
                            .transition(.scale.combined(with: .opacity))
                    } else {
                        humanActionBar(isCompactH: isCompactH, isCompactW: isCompactW)
                            .padding(.horizontal, hPad)
                    }

                    // 5. Quạt bài trên tay Bạn (Seat 0) + Ánh sáng nổi bật khi tới lượt Bạn!
                    humanHandArea(geo: geo, isCompactH: isCompactH)
                        .padding(.horizontal, hPad)
                }
                .padding(.top, isCompactH ? 5 : 10)
                .padding(.bottom, isCompactH ? 6 : 12)
                .frame(width: geo.size.width, height: geo.size.height)

                // Lớp lá bài bay khi đang chia từng lá từ giữa chiếu về 4 ghế
                if viewModel.tablePhase == .dealing, let flight = viewModel.activeDealFlight {
                    FlyingDealCardView(
                        targetSeat: flight.targetSeat,
                        canvasSize: geo.size,
                        cardWidth: isCompactH ? 34 : 44
                    )
                    .id(flight.id)
                    .allowsHitTesting(false)
                    .zIndex(28)
                }
            }

            // Thông báo nổi (Chặt Heo, Chặt Chồng, Hưởng Sái, Luật Chống Ép Phe...)
            if let message = viewModel.bannerMessage {
                VStack {
                    HStack(spacing: 7) {
                        Image(systemName: viewModel.isDramaticBanner ? "bolt.fill" : "info.circle.fill")
                            .font(.system(size: viewModel.isDramaticBanner ? 15 : 13, weight: .bold))
                            .foregroundStyle(FolkTheme.brightGold)
                        Text(message)
                            .font(.system(size: viewModel.isDramaticBanner ? 15 : 13, weight: .bold, design: .serif))
                            .foregroundStyle(FolkTheme.brightGold)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 9)
                    .background(
                        Capsule()
                            .fill(viewModel.isDramaticBanner ? FolkTheme.lacquerRed.opacity(0.95) : FolkTheme.darkWood.opacity(0.92))
                            .overlay(Capsule().strokeBorder(FolkTheme.goldBorderGradient, lineWidth: viewModel.isDramaticBanner ? 2.0 : 1.2))
                            .shadow(color: Color.black.opacity(0.55), radius: 12, y: 5)
                    )
                    .padding(.top, 52)
                    Spacer()
                }
                .allowsHitTesting(false)
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(35)
            }
        }
        .background {
            ZStack {
                Image("tl_bg_courtyard")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.26), Color.clear, Color.black.opacity(0.32)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipped()
            .ignoresSafeArea()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true)) {
                turnGlowPulse = true
            }
        }
        .overlay {
            if viewModel.showSettlementOverlay, let settlement = viewModel.roundSettlement {
                RoundSettlementOverlayView(
                    settlement: settlement,
                    players: viewModel.players,
                    onNextRound: { viewModel.startNewRound() },
                    onReturnHome: onExitToMenu
                )
                .transition(.opacity)
            }
        }
        .overlay {
            if showExitConfirm {
                FolkConfirmDialog(
                    icon: "rectangle.portrait.and.arrow.right",
                    title: "Quay lại Menu chính?",
                    message: "Bạn muốn rời bàn Tiến Lên hiện tại? Ván đang chơi sẽ kết thúc nhé.",
                    cancelTitle: "Ở lại chơi",
                    confirmTitle: "Thoát bàn",
                    onCancel: { withAnimation { showExitConfirm = false } },
                    onConfirm: {
                        showExitConfirm = false
                        onExitToMenu()
                    }
                )
                .transition(.opacity)
            }
        }
        .overlay {
            if showRestartConfirm {
                FolkConfirmDialog(
                    icon: "arrow.counterclockwise.circle.fill",
                    title: "Chơi lại từ Ván 1?",
                    message: "Đặt lại điểm vui cả 4 người về 500k và chuẩn bị xáo lại Ván 1 (3♠ đi trước) nhé?",
                    cancelTitle: "Hủy",
                    confirmTitle: "Chơi lại",
                    onCancel: { withAnimation { showRestartConfirm = false } },
                    onConfirm: {
                        showRestartConfirm = false
                        viewModel.restartEntireMatch()
                    }
                )
                .transition(.opacity)
            }
        }
        .sheet(isPresented: $showRulesSheet) {
            TLRulesGuideView()
        }
        .sheet(isPresented: $showSettingsSheet, onDismiss: {
            viewModel.refreshPlayerName()
        }) {
            TLSettingsView(settings: settings)
        }
        .statusBarHidden(true)
    }

    // MARK: - Top Toolbar

    private func topToolbar(isCompactH: Bool, isCompactW: Bool) -> some View {
        HStack(spacing: isCompactW ? 5 : 8) {
            Button {
                TLSoundManager.shared.play(.uiTap, volume: 0.65)
                TLHapticManager.shared.tap()
                if viewModel.tablePhase == .playing && viewModel.roundSettlement == nil {
                    withAnimation { showExitConfirm = true }
                } else {
                    onExitToMenu()
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left").font(.system(size: 12, weight: .bold))
                    Text("Menu").font(.system(size: 12, weight: .bold))
                }
                .foregroundStyle(FolkTheme.parchment)
                .padding(.horizontal, isCompactW ? 9 : 13)
                .frame(minHeight: 32)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

            Text(viewModel.roundNumber == 0 ? "Ván 1 • \(viewModel.difficulty.title)" : "Ván \(viewModel.roundNumber) • \(viewModel.difficulty.title)")
                .font(.system(size: 11.5, weight: .semibold, design: .serif))
                .foregroundStyle(FolkTheme.brightGold)
                .padding(.horizontal, 10)
                .frame(minHeight: 30)
                .background(
                    Capsule()
                        .fill(FolkTheme.darkWood.opacity(0.80))
                        .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.42), lineWidth: 0.9))
                )
                .lineLimit(1)

            Spacer(minLength: 4)

            if !isCompactW {
                Text(viewModel.statusHeaderText)
                    .font(.system(size: isCompactH ? 11 : 12, weight: .semibold))
                    .foregroundStyle(viewModel.isHumanTurn ? FolkTheme.brightGold : FolkTheme.parchment)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 30)
                    .background(
                        Capsule()
                            .fill(viewModel.isHumanTurn ? FolkTheme.lacquerRed.opacity(0.86) : Color.black.opacity(0.48))
                            .overlay(Capsule().strokeBorder(viewModel.isHumanTurn ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.32), lineWidth: viewModel.isHumanTurn ? 1.3 : 0.8))
                    )
                Spacer(minLength: 4)
            }

            HStack(spacing: isCompactW ? 5 : 7) {
                toolbarIconButton(systemImage: settings.musicEnabled ? "music.note" : "speaker.slash.fill", compact: isCompactW) {
                    settings.musicEnabled.toggle()
                    TLSoundManager.shared.play(.uiTap, volume: 0.55)
                }
                toolbarIconButton(systemImage: "arrow.counterclockwise", compact: isCompactW) {
                    TLSoundManager.shared.play(.uiTap, volume: 0.6)
                    withAnimation { showRestartConfirm = true }
                }
                toolbarIconButton(systemImage: "book.closed.fill", compact: isCompactW) {
                    TLSoundManager.shared.play(.uiTap, volume: 0.6)
                    showRulesSheet = true
                }
                toolbarIconButton(systemImage: "gearshape.fill", compact: isCompactW) {
                    TLSoundManager.shared.play(.uiTap, volume: 0.6)
                    showSettingsSheet = true
                }
            }
        }
    }

    private func toolbarIconButton(systemImage: String, compact: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: compact ? 12.5 : 13.5, weight: .bold))
                .foregroundStyle(FolkTheme.parchment)
                .frame(minWidth: compact ? 32 : 36, minHeight: 32)
        }
        .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
    }

    // MARK: - Opponent Seat Badge (Top / Left / Right)

    private func opponentBadge(player: PlayerState, compact: Bool, horizontalCards: Bool) -> some View {
        let isTurn = viewModel.tablePhase == .playing && viewModel.roundSettlement == nil && viewModel.currentTurnSeat == player.seatIndex && !player.isFinished
        let badgeText = viewModel.seatActionBadge[player.seatIndex]

        return Group {
            if horizontalCards {
                HStack(spacing: 10) {
                    seatInfoPill(player: player, isTurn: isTurn, compact: compact)
                    opponentCardStack(count: player.hand.count, compact: compact)
                    if let badge = badgeText {
                        statusChip(text: badge, isWarning: badge.contains("CHẶT") || badge.contains("NHẤT"))
                            .transition(.scale.combined(with: .opacity))
                    }
                }
            } else {
                VStack(spacing: 5) {
                    seatInfoPill(player: player, isTurn: isTurn, compact: compact)
                    opponentCardStack(count: player.hand.count, compact: compact)
                    if let badge = badgeText {
                        statusChip(text: badge, isWarning: badge.contains("CHẶT") || badge.contains("NHẤT"))
                            .transition(.scale.combined(with: .opacity))
                    }
                }
            }
        }
        .opacity(player.hasPassedCurrentTrick && !player.isFinished ? 0.62 : 1.0)
        .animation(.easeInOut(duration: 0.25), value: isTurn)
    }

    private func seatInfoPill(player: PlayerState, isTurn: Bool, compact: Bool) -> some View {
        VStack(spacing: 1.5) {
            HStack(spacing: 4) {
                Circle()
                    .fill(isTurn ? FolkTheme.brightGold : Color.clear)
                    .frame(width: 6, height: 6)
                Text(player.name)
                    .font(.system(size: compact ? 11 : 12.5, weight: .bold, design: .serif))
                    .foregroundStyle(isTurn ? FolkTheme.brightGold : FolkTheme.parchment)
                    .lineLimit(1)
            }
            Text("\(player.scoreK)k")
                .font(.system(size: compact ? 10 : 11, weight: .bold, design: .rounded))
                .foregroundStyle(FolkTheme.warmGold)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, compact ? 4 : 6)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(isTurn ? FolkTheme.lacquerRed.opacity(0.92) : FolkTheme.darkWood.opacity(0.84))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(isTurn ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.45), lineWidth: isTurn ? 1.8 : 1.0)
                )
        )
        .shadow(color: isTurn ? FolkTheme.brightGold.opacity(0.4) : Color.black.opacity(0.35), radius: isTurn ? 9 : 4, y: 2)
    }

    private func opponentCardStack(count: Int, compact: Bool) -> some View {
        ZStack {
            if count > 0 {
                let w: CGFloat = compact ? 22 : 28
                ZStack {
                    if count > 2 { CardBackView(width: w).offset(x: -4, y: 2) }
                    if count > 1 { CardBackView(width: w).offset(x: 4, y: 1) }
                    CardBackView(width: w)
                }
                Text("\(count)")
                    .font(.system(size: compact ? 11 : 13, weight: .black, design: .rounded))
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(FolkTheme.darkWood.opacity(0.92))
                            .overlay(Capsule().strokeBorder(FolkTheme.warmGold, lineWidth: 1))
                    )
            } else if viewModel.tablePhase == .playing || viewModel.tablePhase == .roundOver {
                Text("Hết bài")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(FolkTheme.jadeGreen.opacity(0.9)))
            } else {
                Text("0 lá")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(FolkTheme.parchment.opacity(0.55))
            }
        }
    }

    private func statusChip(text: String, isWarning: Bool) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(isWarning ? FolkTheme.brightGold : FolkTheme.parchment)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                Capsule()
                    .fill(isWarning ? FolkTheme.lacquerRed.opacity(0.92) : Color.black.opacity(0.55))
                    .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.6), lineWidth: 0.8))
            )
            .lineLimit(1)
    }

    // MARK: - Center Stage (Nút Bắt Đầu -> Xáo Bài -> Chia Bài -> Bài Bay Ra Giữa Chiếu)

    private func centerTableArena(geo: GeometryProxy, isCompactH: Bool) -> some View {
        let cardW: CGFloat = isCompactH ? 46 : min(68, geo.size.height * 0.115)
        let deckCardW: CGFloat = isCompactH ? 46 : 62

        return ZStack {
            switch viewModel.tablePhase {
            case .readyToStart:
                // Xấp bài úp giữa chiếu + Nút BẮT ĐẦU VÁN rực rỡ!
                VStack(spacing: isCompactH ? 10 : 16) {
                    ZStack {
                        ForEach(0..<5, id: \.self) { idx in
                            CardBackView(width: deckCardW)
                                .offset(x: CGFloat(idx - 2) * 1.4, y: CGFloat(-idx) * 1.6)
                        }
                    }
                    .shadow(color: Color.black.opacity(0.45), radius: 10, y: 6)

                    Button {
                        TLSoundManager.shared.play(.uiTap, volume: 0.72)
                        TLHapticManager.shared.tap()
                        viewModel.startNewRound()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.fill")
                                .font(.system(size: isCompactH ? 14 : 17, weight: .bold))
                            Text("BẮT ĐẦU VÁN \(viewModel.roundNumber + 1)")
                                .font(.system(size: isCompactH ? 14.5 : 18, weight: .black, design: .serif))
                                .tracking(0.8)
                        }
                        .foregroundStyle(FolkTheme.brightGold)
                        .padding(.horizontal, isCompactH ? 20 : 28)
                        .padding(.vertical, isCompactH ? 10 : 14)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                    .scaleEffect(turnGlowPulse ? 1.03 : 0.99)
                }

            case .shuffling:
                // Hoạt ảnh xáo bài riffle tách 2 nửa trượt lồng vào nhau mượt mà
                let isSplit = viewModel.shuffleStep % 2 == 1
                let spread: CGFloat = isSplit ? (isCompactH ? 38 : 54) : 3
                let tilt: Double = isSplit ? 10 : 0

                VStack(spacing: isCompactH ? 10 : 14) {
                    ZStack {
                        // Nửa trái
                        ZStack {
                            CardBackView(width: deckCardW).offset(x: -2, y: -2)
                            CardBackView(width: deckCardW)
                        }
                        .rotationEffect(.degrees(-tilt))
                        .offset(x: -spread, y: isSplit ? -6 : 0)

                        // Nửa phải
                        ZStack {
                            CardBackView(width: deckCardW).offset(x: 2, y: -2)
                            CardBackView(width: deckCardW)
                        }
                        .rotationEffect(.degrees(tilt))
                        .offset(x: spread, y: isSplit ? 6 : 0)
                    }
                    .animation(.spring(response: 0.22, dampingFraction: 0.72), value: viewModel.shuffleStep)

                    Text("Đang xáo bài...")
                        .font(.system(size: isCompactH ? 12 : 14, weight: .bold, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 5)
                        .background(
                            Capsule()
                                .fill(FolkTheme.darkWood.opacity(0.86))
                                .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.65), lineWidth: 1))
                        )
                }

            case .dealing:
                // Xấp bài đang vơi dần giữa bàn khi chia từng lá cho 4 nhà
                VStack(spacing: 8) {
                    ZStack {
                        let visibleLayers = max(1, min(5, viewModel.deckRemainingCount / 10 + 1))
                        ForEach(0..<visibleLayers, id: \.self) { idx in
                            CardBackView(width: deckCardW)
                                .offset(x: CGFloat(idx) * 0.8, y: CGFloat(-idx) * 1.4)
                        }
                    }
                    .opacity(viewModel.deckRemainingCount > 0 ? 1.0 : 0.25)

                    Text("Đang chia bài... (\(viewModel.deckRemainingCount) lá)")
                        .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(FolkTheme.darkWood.opacity(0.84)))
                }

            case .playing, .roundOver:
                // Vùng bài đánh ra chính giữa chiếu cói
                if viewModel.trick.playedHistory.isEmpty {
                    VStack(spacing: 4) {
                        Image(systemName: "suit.spade.fill")
                            .font(.system(size: isCompactH ? 18 : 24))
                            .foregroundStyle(FolkTheme.darkWood.opacity(0.32))
                        Text(viewModel.isFirstTurnOfRound1 ? "Ván 1 • Bắt buộc có 3♠" : "Vòng mới tự do")
                            .font(.system(size: isCompactH ? 11.5 : 13.5, weight: .bold, design: .serif))
                            .foregroundStyle(FolkTheme.darkWood.opacity(0.55))
                    }
                } else {
                    let visibleHistory = Array(viewModel.trick.playedHistory.suffix(2))
                    ForEach(Array(visibleHistory.enumerated()), id: \.offset) { idx, entry in
                        let isLatest = idx == visibleHistory.count - 1
                        if isLatest {
                            ThrownComboView(
                                cards: entry.combo.cards,
                                playerName: viewModel.players[entry.playerIndex].name,
                                comboTitle: entry.combo.kind.displayName,
                                fromSeat: viewModel.lastPlayFromSeat,
                                cardWidth: cardW,
                                compact: isCompactH
                            )
                            .id(viewModel.lastPlayAnimationToken)
                        } else {
                            let overlap = cardW * (entry.combo.cards.count > 6 ? 0.56 : 0.44)
                            HStack(spacing: -overlap) {
                                ForEach(entry.combo.cards) { card in
                                    PlayingCardView(card: card, width: cardW, isDimmed: true)
                                }
                            }
                            .scaleEffect(0.84)
                            .offset(x: -16, y: -14)
                            .opacity(0.42)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Special Out-of-Turn 4-Pair Interrupt Prompt

    private func fourPairInterruptBar(combo: CardCombo, isCompactH: Bool) -> some View {
        HStack(spacing: 10) {
            Button {
                viewModel.humanDeclineFourPairInterrupt()
            } label: {
                Text("Bỏ qua")
                    .font(.system(size: isCompactH ? 12.5 : 14, weight: .bold))
                    .foregroundStyle(FolkTheme.parchment)
                    .padding(.horizontal, 16)
                    .padding(.vertical, isCompactH ? 8 : 10)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

            Button {
                viewModel.humanAcceptFourPairInterrupt()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                    Text("CHẶT NGỒI KHÔNG (4 ĐÔI THÔNG)!")
                }
                .font(.system(size: isCompactH ? 13 : 15, weight: .black, design: .serif))
                .foregroundStyle(FolkTheme.brightGold)
                .padding(.horizontal, 18)
                .padding(.vertical, isCompactH ? 8 : 10)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
        }
    }

    // MARK: - Human Action Row (Kèm hiệu ứng nổi bật khi TỚI LƯỢT BẠN!)

    private func humanActionBar(isCompactH: Bool, isCompactW: Bool) -> some View {
        let playTitle: String = {
            if let combo = viewModel.selectedComboPreview, viewModel.canHumanPlaySelected {
                if case .valid(let isChop, _, _) = viewModel.selectedPlayValidation, isChop {
                    return "CHẶT! (\(combo.kind.displayName))"
                }
                return "Đánh (\(combo.kind.displayName))"
            }
            return "Đánh Bài"
        }()

        return HStack(spacing: isCompactW ? 6 : 10) {
            // Huy hiệu Tên + Điểm + Tín hiệu TỚI LƯỢT BẠN nổi bật!
            HStack(spacing: 6) {
                Circle()
                    .fill(viewModel.isHumanTurn ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.35))
                    .frame(width: viewModel.isHumanTurn ? 9 : 7, height: viewModel.isHumanTurn ? 9 : 7)
                    .scaleEffect(viewModel.isHumanTurn && turnGlowPulse ? 1.25 : 1.0)

                Text(viewModel.humanPlayer.name)
                    .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold, design: .serif))
                    .foregroundStyle(FolkTheme.brightGold)
                Text("• \(viewModel.humanPlayer.scoreK)k")
                    .font(.system(size: isCompactH ? 11 : 12.5, weight: .bold, design: .rounded))
                    .foregroundStyle(FolkTheme.parchment)

                if viewModel.isHumanTurn {
                    Text("LƯỢT BẠN!")
                        .font(.system(size: isCompactH ? 9.5 : 11, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.inkBrown)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(FolkTheme.brightGold))
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, isCompactH ? 5 : 7)
            .background(
                Capsule()
                    .fill(viewModel.isHumanTurn ? FolkTheme.lacquerRed.opacity(0.92) : FolkTheme.darkWood.opacity(0.86))
                    .overlay(
                        Capsule()
                            .strokeBorder(viewModel.isHumanTurn ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.45), lineWidth: viewModel.isHumanTurn ? 1.8 : 1.2)
                    )
            )
            .shadow(color: viewModel.isHumanTurn ? FolkTheme.brightGold.opacity(0.45) : .clear, radius: 8, y: 2)

            Spacer(minLength: 4)

            if viewModel.tablePhase == .playing && !viewModel.humanPlayer.isFinished {
                Button {
                    viewModel.toggleSortMode()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.up.arrow.down")
                        Text(viewModel.sortMode == .byRank ? "Xếp bộ" : "Xếp số")
                    }
                    .font(.system(size: isCompactH ? 11.5 : 12.5, weight: .bold))
                    .foregroundStyle(FolkTheme.parchment)
                    .padding(.horizontal, isCompactW ? 9 : 12)
                    .padding(.vertical, isCompactH ? 7 : 9)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                Button {
                    viewModel.requestHint()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "lightbulb.fill")
                        Text("Gợi ý")
                    }
                    .font(.system(size: isCompactH ? 11.5 : 12.5, weight: .bold))
                    .foregroundStyle(viewModel.isHumanTurn ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.4))
                    .padding(.horizontal, isCompactW ? 9 : 12)
                    .padding(.vertical, isCompactH ? 7 : 9)
                }
                .disabled(!viewModel.isHumanTurn)
                .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                if !viewModel.selectedCardIds.isEmpty {
                    Button {
                        viewModel.clearSelection()
                    } label: {
                        Text("Bỏ chọn")
                            .font(.system(size: isCompactH ? 11.5 : 12.5, weight: .bold))
                            .foregroundStyle(FolkTheme.parchment)
                            .padding(.horizontal, 10)
                            .padding(.vertical, isCompactH ? 7 : 9)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))
                }

                Button {
                    viewModel.humanPass()
                } label: {
                    Text("Bỏ Lượt")
                        .font(.system(size: isCompactH ? 12 : 13.5, weight: .bold, design: .serif))
                        .foregroundStyle(viewModel.canHumanPass ? FolkTheme.parchment : FolkTheme.parchment.opacity(0.35))
                        .padding(.horizontal, isCompactW ? 11 : 16)
                        .padding(.vertical, isCompactH ? 7 : 9)
                }
                .disabled(!viewModel.canHumanPass)
                .opacity(viewModel.canHumanPass ? 1.0 : 0.55)
                .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                Button {
                    viewModel.humanPlaySelected()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.up.circle.fill")
                        Text(playTitle)
                    }
                    .font(.system(size: isCompactH ? 12.5 : 14, weight: .black, design: .serif))
                    .foregroundStyle(viewModel.canHumanPlaySelected ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.42))
                    .padding(.horizontal, isCompactW ? 13 : 18)
                    .padding(.vertical, isCompactH ? 7 : 9)
                }
                .disabled(!viewModel.isHumanTurn || viewModel.selectedCardIds.isEmpty)
                .opacity((viewModel.isHumanTurn && !viewModel.selectedCardIds.isEmpty) ? 1.0 : 0.55)
                .buttonStyle(FolkActionButtonStyle(variant: viewModel.canHumanPlaySelected ? .primaryRed : .secondaryWood))
            }
        }
    }

    // MARK: - Human Hand Fan (Ánh sáng vàng bao quanh quạt bài mỗi khi tới lượt Bạn!)

    private func humanHandArea(geo: GeometryProxy, isCompactH: Bool) -> some View {
        let hand = viewModel.humanPlayer.hand
        let cardW: CGFloat = isCompactH ? 54 : min(78, geo.size.height * 0.13)
        let cardH = cardW * 1.42
        let maxUsableWidth = geo.size.width - 36
        let step: CGFloat = {
            guard hand.count > 1 else { return cardW }
            let idealStep = cardW * 0.56
            let fitStep = (maxUsableWidth - cardW) / CGFloat(hand.count - 1)
            return max(22, min(idealStep, fitStep))
        }()
        let totalWidth = hand.isEmpty ? 0 : (cardW + step * CGFloat(max(0, hand.count - 1)))

        return ZStack(alignment: .bottom) {
            // Hào quang vàng dịu phía sau quạt bài khi tới lượt Bạn ra bài!
            if viewModel.isHumanTurn && !hand.isEmpty {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(
                        RadialGradient(
                            colors: [
                                FolkTheme.brightGold.opacity(turnGlowPulse ? 0.34 : 0.18),
                                FolkTheme.warmGold.opacity(0.08),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 20,
                            endRadius: max(180, totalWidth * 0.58)
                        )
                    )
                    .frame(width: min(maxUsableWidth, totalWidth + 56), height: cardH + 22)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .strokeBorder(FolkTheme.brightGold.opacity(turnGlowPulse ? 0.65 : 0.25), lineWidth: 1.5)
                    )
                    .allowsHitTesting(false)
            }

            if hand.isEmpty {
                if viewModel.canFastForwardRound {
                    VStack(spacing: isCompactH ? 6 : 10) {
                        Text(viewModel.humanPlayer.finishRank == 1
                             ? "Bạn đã về NHẤT! 3 máy đang tranh Nhì – Ba – Bét..."
                             : "Bạn đã về hạng \(viewModel.humanPlayer.finishRank ?? 2)! Các máy đang đánh nốt...")
                            .font(.system(size: isCompactH ? 11.5 : 13.5, weight: .bold, design: .serif))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(FolkTheme.darkWood.opacity(0.84)))

                        Button {
                            viewModel.fastForwardRemainingBots()
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "forward.end.fill")
                                    .font(.system(size: isCompactH ? 13 : 15, weight: .bold))
                                Text("KẾT THÚC NHANH VÁN")
                                    .font(.system(size: isCompactH ? 13 : 15.5, weight: .black, design: .serif))
                                    .tracking(0.6)
                            }
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, isCompactH ? 18 : 24)
                            .padding(.vertical, isCompactH ? 8 : 11)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                        .scaleEffect(turnGlowPulse ? 1.03 : 0.99)
                    }
                } else if viewModel.tablePhase == .playing {
                    Text(viewModel.humanPlayer.finishRank == 1 ? "Bạn đã về NHẤT! Chờ các nhà tranh Nhì – Ba – Bét..." : "Bạn đã hết bài!")
                        .font(.system(size: 13, weight: .bold, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(FolkTheme.darkWood.opacity(0.84)))
                }
            } else {
                ZStack(alignment: .leading) {
                    ForEach(Array(hand.enumerated()), id: \.element.id) { idx, card in
                        let isSelected = viewModel.selectedCardIds.contains(card.id)
                        let highlight3S = viewModel.isHumanTurn && viewModel.isFirstTurnOfRound1 && card.isThreeOfSpades
                        PlayingCardView(
                            card: card,
                            width: cardW,
                            isSelected: isSelected,
                            isSpecialGlow: highlight3S
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .offset(x: CGFloat(idx) * step, y: isSelected ? -(isCompactH ? 14 : 20) : 0)
                        .zIndex(Double(idx))
                        .onTapGesture {
                            viewModel.toggleCardSelection(card)
                        }
                        .animation(.spring(response: 0.22, dampingFraction: 0.72), value: isSelected)
                    }
                }
                .frame(width: totalWidth, height: cardH + (isCompactH ? 14 : 20), alignment: .bottomLeading)
                .opacity((viewModel.tablePhase == .playing && !viewModel.isHumanTurn) ? 0.86 : 1.0)
                .animation(.easeInOut(duration: 0.25), value: viewModel.isHumanTurn)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: cardH + (isCompactH ? 16 : 24), alignment: .bottom)
    }
}

// MARK: - Hoạt ảnh bộ bài bay mượt từ đúng ghế người đánh ra giữa bàn

private struct ThrownComboView: View {
    let cards: [Card]
    let playerName: String
    let comboTitle: String
    let fromSeat: Int
    let cardWidth: CGFloat
    let compact: Bool

    @State private var hasLanded = false

    private var startOffset: CGSize {
        switch fromSeat {
        case 0: return CGSize(width: 0, height: 115)    // Từ tay Bạn (dưới) bay lên
        case 1: return CGSize(width: 170, height: -8)   // Từ Chú Ba (phải) bay sang trái
        case 2: return CGSize(width: 0, height: -105)   // Từ Cô Tư (trên) bay xuống
        default: return CGSize(width: -170, height: -8) // Từ Anh Hai (trái) bay sang phải
        }
    }

    private var startRotation: Double {
        switch fromSeat {
        case 1: return 10
        case 3: return -10
        default: return 0
        }
    }

    var body: some View {
        let overlap = cardWidth * (cards.count > 6 ? 0.56 : 0.44)

        VStack(spacing: 4) {
            HStack(spacing: -overlap) {
                ForEach(cards) { card in
                    PlayingCardView(card: card, width: cardWidth)
                }
            }

            Text("\(playerName) • \(comboTitle)")
                .font(.system(size: compact ? 10.5 : 12, weight: .bold, design: .serif))
                .foregroundStyle(FolkTheme.brightGold)
                .padding(.horizontal, 10)
                .padding(.vertical, 3)
                .background(
                    Capsule()
                        .fill(FolkTheme.darkWood.opacity(0.86))
                        .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.65), lineWidth: 0.9))
                )
                .opacity(hasLanded ? 1.0 : 0.0)
        }
        .offset(hasLanded ? .zero : startOffset)
        .scaleEffect(hasLanded ? 1.0 : 0.72)
        .rotationEffect(.degrees(hasLanded ? 0 : startRotation))
        .opacity(hasLanded ? 1.0 : 0.35)
        .onAppear {
            hasLanded = false
            withAnimation(.spring(response: 0.46, dampingFraction: 0.78)) {
                hasLanded = true
            }
        }
    }
}

// MARK: - Hoạt ảnh từng lá bài bay từ xấp bài giữa bàn về 4 ghế khi chia bài

private struct FlyingDealCardView: View {
    let targetSeat: Int
    let canvasSize: CGSize
    let cardWidth: CGFloat

    @State private var arrived = false

    private var startPoint: CGPoint {
        CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.44)
    }

    private var endPoint: CGPoint {
        switch targetSeat {
        case 0: return CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.84)
        case 1: return CGPoint(x: canvasSize.width * 0.88, y: canvasSize.height * 0.44)
        case 2: return CGPoint(x: canvasSize.width * 0.5, y: canvasSize.height * 0.16)
        default: return CGPoint(x: canvasSize.width * 0.12, y: canvasSize.height * 0.44)
        }
    }

    var body: some View {
        CardBackView(width: cardWidth)
            .position(arrived ? endPoint : startPoint)
            .rotationEffect(.degrees(arrived ? (targetSeat == 1 ? 18 : targetSeat == 3 ? -18 : 0) : 0))
            .scaleEffect(arrived ? 0.82 : 1.0)
            .opacity(arrived ? 0.55 : 1.0)
            .onAppear {
                arrived = false
                withAnimation(.easeOut(duration: 0.14)) {
                    arrived = true
                }
            }
    }
}
