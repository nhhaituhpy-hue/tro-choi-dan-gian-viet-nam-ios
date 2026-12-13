import SwiftUI

/// Bàn chơi Tiến Lên Miền Nam 4 người trên chiếu cói sân gạch đỏ dưới bóng cây đa (Landscape).
struct TLGameView: View {
    @ObservedObject var settings: TLSettingsStore
    @StateObject private var viewModel: TienLenViewModel
    let onExitToMenu: () -> Void

    @State private var showRulesSheet = false
    @State private var showSettingsSheet = false
    @State private var showRestartConfirm = false
    @State private var showExitConfirm = false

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

                    // 3. Hàng giữa: Đối thủ Trái (Seat 3) + Vùng bài đánh giữa chiếu + Đối thủ Phải (Seat 1)
                    HStack(spacing: isCompactW ? 8 : 16) {
                        opponentBadge(player: viewModel.players[3], compact: isCompactH, horizontalCards: false)
                            .frame(width: isCompactW ? 88 : 118)

                        // Vùng bài vừa đánh chính giữa chiếu cói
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

                    // 5. Quạt bài trên tay Bạn (Seat 0) + Thẻ thông tin người chơi
                    humanHandArea(geo: geo, isCompactH: isCompactH)
                        .padding(.horizontal, hPad)
                }
                .padding(.top, isCompactH ? 5 : 10)
                .padding(.bottom, isCompactH ? 6 : 12)
                .frame(width: geo.size.width, height: geo.size.height)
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
            .ignoresSafeArea()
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
                    message: "Đặt lại điểm vui cả 4 người về 500k và chia lại Ván 1 (3♠ đi trước) nhé?",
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
                if viewModel.roundSettlement == nil {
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

            Text("Ván \(viewModel.roundNumber) • \(viewModel.difficulty.title)")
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
                    .foregroundStyle(FolkTheme.parchment)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 30)
                    .background(
                        Capsule()
                            .fill(Color.black.opacity(0.48))
                            .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.32), lineWidth: 0.8))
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
        let isTurn = viewModel.roundSettlement == nil && viewModel.currentTurnSeat == player.seatIndex && !player.isFinished
        let badgeText = viewModel.seatActionBadge[player.seatIndex]

        return Group {
            if horizontalCards {
                HStack(spacing: 10) {
                    seatInfoPill(player: player, isTurn: isTurn, compact: compact)
                    opponentCardStack(count: player.hand.count, compact: compact)
                    if let badge = badgeText {
                        statusChip(text: badge, isWarning: badge.contains("CHẶT") || badge.contains("NHẤT"))
                    }
                }
            } else {
                VStack(spacing: 5) {
                    seatInfoPill(player: player, isTurn: isTurn, compact: compact)
                    opponentCardStack(count: player.hand.count, compact: compact)
                    if let badge = badgeText {
                        statusChip(text: badge, isWarning: badge.contains("CHẶT") || badge.contains("NHẤT"))
                    }
                }
            }
        }
        .opacity(player.hasPassedCurrentTrick && !player.isFinished ? 0.65 : 1.0)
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
        .shadow(color: isTurn ? FolkTheme.brightGold.opacity(0.35) : Color.black.opacity(0.35), radius: isTurn ? 8 : 4, y: 2)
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
            } else {
                Text("Hết bài")
                    .font(.system(size: 10.5, weight: .bold))
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(FolkTheme.jadeGreen.opacity(0.9)))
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

    // MARK: - Center Played Cards Arena (Chính giữa chiếu cói)

    private func centerTableArena(geo: GeometryProxy, isCompactH: Bool) -> some View {
        let cardW: CGFloat = isCompactH ? 46 : min(68, geo.size.height * 0.115)

        return ZStack {
            // Vòng đánh trống mờ gợi ý mở vòng mới
            if viewModel.trick.playedHistory.isEmpty {
                VStack(spacing: 4) {
                    Image(systemName: "suit.spade.fill")
                        .font(.system(size: isCompactH ? 18 : 24))
                        .foregroundStyle(FolkTheme.darkWood.opacity(0.32))
                    Text(viewModel.isFirstTurnOfRound1 ? "Ván 1 • Bắt buộc có 3♠" : "Vòng mới tự do")
                        .font(.system(size: isCompactH ? 11.5 : 13.5, weight: .bold, design: .serif))
                        .foregroundStyle(FolkTheme.darkWood.opacity(0.52))
                }
            } else {
                // Hiển thị bài đánh trước đó mờ nhẹ bên dưới + bài hiện tại sắc nét trên cùng
                let visibleHistory = Array(viewModel.trick.playedHistory.suffix(2))
                ForEach(Array(visibleHistory.enumerated()), id: \.offset) { idx, entry in
                    let isLatest = idx == visibleHistory.count - 1
                    let cards = entry.combo.cards
                    let overlap = cardW * (cards.count > 6 ? 0.56 : 0.44)

                    VStack(spacing: 4) {
                        HStack(spacing: -overlap) {
                            ForEach(cards) { card in
                                PlayingCardView(card: card, width: cardW, isDimmed: !isLatest)
                            }
                        }
                        if isLatest {
                            Text("\(viewModel.players[entry.playerIndex].name) • \(entry.combo.kind.displayName)")
                                .font(.system(size: isCompactH ? 10.5 : 12, weight: .bold, design: .serif))
                                .foregroundStyle(FolkTheme.brightGold)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 3)
                                .background(
                                    Capsule()
                                        .fill(FolkTheme.darkWood.opacity(0.84))
                                        .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.6), lineWidth: 0.9))
                                )
                        }
                    }
                    .scaleEffect(isLatest ? 1.0 : 0.84)
                    .offset(x: isLatest ? 0 : -14, y: isLatest ? 0 : -14)
                    .opacity(isLatest ? 1.0 : 0.48)
                    .animation(.spring(response: 0.34, dampingFraction: 0.78), value: viewModel.trick.playedHistory.count)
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

    // MARK: - Human Action Row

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
            // Điểm & tên của Bạn
            HStack(spacing: 6) {
                Circle()
                    .fill(viewModel.isHumanTurn ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.35))
                    .frame(width: 7, height: 7)
                Text(viewModel.humanPlayer.name)
                    .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold, design: .serif))
                    .foregroundStyle(FolkTheme.brightGold)
                Text("• \(viewModel.humanPlayer.scoreK)k")
                    .font(.system(size: isCompactH ? 11 : 12.5, weight: .bold, design: .rounded))
                    .foregroundStyle(FolkTheme.parchment)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, isCompactH ? 5 : 7)
            .background(
                Capsule()
                    .fill(FolkTheme.darkWood.opacity(0.86))
                    .overlay(Capsule().strokeBorder(viewModel.isHumanTurn ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.45), lineWidth: 1.2))
            )

            Spacer(minLength: 4)

            // Xếp bài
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

            // Gợi ý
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

            // Bỏ chọn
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

            // Bỏ lượt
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

            // Đánh Bài (nổi bật đỏ sơn mài hoặc xanh ngọc khi hợp lệ!)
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

    // MARK: - Human Hand Fan (Tối ưu chạm mượt từ iPhone SE đến iPad Pro 13")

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
            if hand.isEmpty {
                Text(viewModel.humanPlayer.finishRank == 1 ? "Bạn đã về NHẤT! Chờ các nhà tranh Nhì – Ba – Bét..." : "Bạn đã hết bài!")
                    .font(.system(size: 13, weight: .bold, design: .serif))
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(FolkTheme.darkWood.opacity(0.84)))
            } else {
                ZStack(alignment: .leading) {
                    ForEach(Array(hand.enumerated()), id: \.element.id) { idx, card in
                        let isSelected = viewModel.selectedCardIds.contains(card.id)
                        PlayingCardView(card: card, width: cardW, isSelected: isSelected)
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
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: cardH + (isCompactH ? 16 : 22), alignment: .bottom)
    }
}
