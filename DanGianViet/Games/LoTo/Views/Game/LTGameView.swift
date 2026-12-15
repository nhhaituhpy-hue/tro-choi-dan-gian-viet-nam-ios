import SwiftUI

/// Bàn chơi Lô Tô Việt Nam màn hình ngang:
/// - Thanh trên: Quay lại Menu, số ván & tiến độ bốc, dải chuyển tờ giấy của 2–8 người chơi, nút Bảng 90 số / Luật / Cài đặt.
/// - Cột trái: Khu bốc con cờ gỗ (1–90), câu rao dân gian, dải số gần nhất, nút Bốc Số & Tự Bốc.
/// - Cột phải: Tờ giấy dò Lô Tô 9×9 sắc màu của người chơi đang xem.
struct LTGameView: View {
    @StateObject private var vm: LTViewModel
    @ObservedObject var settings: LTSettingsStore
    let onExitToMenu: () -> Void

    @State private var showExitConfirm = false
    @State private var showDrawnBoard = false
    @State private var showRules = false
    @State private var showSettings = false

    init(mode: LTGameMode, settings: LTSettingsStore, onExitToMenu: @escaping () -> Void) {
        self._vm = StateObject(wrappedValue: LTViewModel(mode: mode, settings: settings))
        self.settings = settings
        self.onExitToMenu = onExitToMenu
    }

    var body: some View {
        GeometryReader { geo in
            let isCompactH = geo.size.height < 460
            let hPad = max(10, min(24, geo.size.width * 0.02))
            let leftWidth = max(210, min(330, geo.size.width * (isCompactH ? 0.33 : 0.34)))

            ZStack {
                VStack(spacing: isCompactH ? 6 : 10) {
                    topBar(isCompactH: isCompactH)

                    HStack(alignment: .center, spacing: isCompactH ? 10 : 16) {
                        callerStagePanel(width: leftWidth, isCompactH: isCompactH)
                            .frame(width: leftWidth)
                            .frame(maxHeight: .infinity)

                        ticketStagePanel(isCompactH: isCompactH)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(.horizontal, hPad)
                .padding(.vertical, isCompactH ? 7 : 12)
                .frame(width: geo.size.width, height: geo.size.height)

                // Hộp chúc mừng KINH! khi có người thắng ván
                if vm.showKinhOverlay && !vm.state.winners.isEmpty {
                    LTKinhOverlayView(
                        winners: vm.state.winners,
                        players: vm.state.players,
                        drawnCount: vm.state.drawnNumbers.count,
                        roundNumber: vm.state.roundNumber,
                        onInspectTicket: { winnerId in
                            vm.inspectWinningTicket(playerId: winnerId)
                        },
                        onNewRound: {
                            vm.startNewRound()
                        },
                        onReturnToMenu: {
                            vm.cleanupOnExit()
                            onExitToMenu()
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.94)))
                    .zIndex(20)
                }

                // Hộp xác nhận thoát khi đang dở ván
                if showExitConfirm {
                    FolkConfirmDialog(
                        icon: "arrow.uturn.backward.circle.fill",
                        title: "Rời Bàn Lô Tô?",
                        message: "Ván Lô Tô hiện tại đang diễn ra. Bạn có chắc muốn quay về màn hình chọn số người chơi?",
                        cancelTitle: "Ở lại chơi",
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
                Image("lt_bg_courtyard")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.36), Color.black.opacity(0.24), Color.black.opacity(0.48)],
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
        .onChange(of: settings.autoMarkEnabled) { isEnabled in
            if isEnabled {
                vm.syncAutoMarkIfNeeded()
            }
        }
        .sheet(isPresented: $showDrawnBoard) {
            LTDrawnBoardSheet(
                drawnNumbers: vm.state.drawnNumbers,
                currentNumber: vm.state.currentNumber
            )
        }
        .sheet(isPresented: $showRules) {
            LTRulesGuideView()
        }
        .sheet(isPresented: $showSettings) {
            LTSettingsView(settings: settings)
        }
        .statusBarHidden(true)
    }

    // MARK: - Top Bar & Player Tabs

    private func topBar(isCompactH: Bool) -> some View {
        HStack(spacing: isCompactH ? 6 : 9) {
            // Nút quay lại Menu
            Button {
                LTSoundManager.shared.play(.uiTap, volume: 0.5)
                if vm.state.hasStarted && !vm.state.isFinished {
                    vm.stopAutoDraw()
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

            // Huy hiệu ván & số lượng đã bốc
            Text("Ván \(vm.state.roundNumber) • \(vm.state.drawnNumbers.count)/90")
                .font(.system(size: isCompactH ? 10.5 : 12, weight: .bold, design: .rounded))
                .foregroundStyle(FolkTheme.brightGold)
                .padding(.horizontal, 9)
                .frame(minHeight: isCompactH ? 32 : 36)
                .background(
                    Capsule()
                        .fill(FolkTheme.darkWood.opacity(0.88))
                        .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.55), lineWidth: 1))
                )

            // Dải chọn tờ giấy dò của tất cả người chơi (tự cuộn đồng bộ khi người dùng vuốt ngang phiếu)
            ScrollViewReader { tabProxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(vm.state.players) { player in
                            playerTabPill(player: player, isCompactH: isCompactH)
                                .id(player.id)
                        }
                    }
                    .padding(.horizontal, 2)
                }
                .onChange(of: vm.selectedPlayerId) { newId in
                    LTSoundManager.shared.play(.uiTap, volume: 0.4)
                    LTHapticManager.shared.tap()
                    withAnimation(.easeInOut(duration: 0.22)) {
                        tabProxy.scrollTo(newId, anchor: .center)
                    }
                }
            }
            .frame(maxWidth: .infinity)

            // Các nút tiện ích bên phải
            HStack(spacing: 6) {
                if vm.state.mode.isVsAI {
                    Button {
                        vm.toggleAutoMarkMode()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: vm.effectiveAutoMark ? "wand.and.stars" : "hand.tap.fill")
                            if !isCompactH {
                                Text(vm.effectiveAutoMark ? "Tự dò" : "Tay dò")
                            }
                        }
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(vm.effectiveAutoMark ? FolkTheme.brightGold : FolkTheme.parchment)
                        .padding(.horizontal, 9)
                        .frame(minHeight: isCompactH ? 32 : 36)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
                    .accessibilityLabel(vm.effectiveAutoMark ? "Đang tự động dò số" : "Đang tự tay dò số")
                }

                Button {
                    LTSoundManager.shared.play(.uiTap, volume: 0.5)
                    showDrawnBoard = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "square.grid.3x3.fill")
                        if !isCompactH { Text("90 số") }
                    }
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(FolkTheme.parchment)
                    .padding(.horizontal, 9)
                    .frame(minHeight: isCompactH ? 32 : 36)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
                .accessibilityLabel("Xem bảng 90 số đã bốc")

                Button {
                    LTSoundManager.shared.play(.uiTap, volume: 0.5)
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
                    LTSoundManager.shared.play(.uiTap, volume: 0.5)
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

    private func playerTabPill(player: LTPlayer, isCompactH: Bool) -> some View {
        let isSelected = player.id == vm.selectedPlayerId
        let isWinner = vm.state.winners.contains(where: { $0.playerId == player.id })
        let isWaiting = !isWinner && !player.waitingKinhRows.isEmpty
        let best = player.bestRowCount

        return Button {
            vm.selectPlayer(player.id)
        } label: {
            HStack(spacing: 5) {
                Circle()
                    .fill(player.ticket.color.badgeColor)
                    .frame(width: 9, height: 9)
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.8), lineWidth: 0.9))

                Text(player.name)
                    .font(.system(size: isCompactH ? 11 : 12.5, weight: .bold))
                    .foregroundStyle(isSelected ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.9))
                    .lineLimit(1)

                if isWinner {
                    Text("KINH")
                        .font(.system(size: 8.5, weight: .black))
                        .foregroundStyle(FolkTheme.darkWood)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(FolkTheme.brightGold))
                } else if isWaiting {
                    Text("4/5!")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .foregroundStyle(FolkTheme.brightGold)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(FolkTheme.emberRed))
                } else {
                    Text("\(best)/5")
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.7))
                }

                if player.wins > 0 {
                    HStack(spacing: 1) {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 8.5))
                        Text("\(player.wins)")
                            .font(.system(size: 9.5, weight: .black, design: .rounded))
                    }
                    .foregroundStyle(FolkTheme.warmGold)
                }
            }
            .padding(.horizontal, isCompactH ? 9 : 11)
            .frame(minHeight: isCompactH ? 32 : 36)
            .background(
                Capsule()
                    .fill(isSelected ? FolkTheme.lacquerRed.opacity(0.94) : FolkTheme.darkWood.opacity(0.84))
                    .overlay(
                        Capsule().strokeBorder(
                            isWinner
                                ? FolkTheme.brightGold
                                : (isSelected ? FolkTheme.brightGold : (isWaiting ? FolkTheme.emberRed : FolkTheme.warmGold.opacity(0.4))),
                            lineWidth: (isSelected || isWinner) ? 1.7 : 1
                        )
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Left Caller Stage Panel

    private func callerStagePanel(width: CGFloat, isCompactH: Bool) -> some View {
        let tokenSize: CGFloat = isCompactH ? min(92, width * 0.42) : min(142, width * 0.48)
        let recentNumbers = Array(vm.state.drawnNumbers.reversed().prefix(6))

        return VStack(spacing: isCompactH ? 7 : 12) {
            // Khu hiển thị con cờ gỗ vừa bốc (chạm trực tiếp cũng bốc số nhanh!)
            Button {
                if !vm.state.isFinished {
                    vm.drawSingleNumber()
                }
            } label: {
                VStack(spacing: isCompactH ? 4 : 6) {
                    LTTokenView(
                        number: vm.displayRollingNumber ?? vm.state.currentNumber,
                        size: tokenSize,
                        isRolling: vm.isDrawingAnimation,
                        pulseToken: vm.lastDrawPulseToken
                    )

                    if vm.state.currentNumber != nil, !vm.isDrawingAnimation {
                        Text("Số vừa bốc • Còn \(vm.state.remainingBag.count) con")
                            .font(.system(size: isCompactH ? 9.5 : 11, weight: .bold))
                            .foregroundStyle(FolkTheme.warmGold)
                    } else if vm.isDrawingAnimation {
                        Text("Đang xóc túi bốc số...")
                            .font(.system(size: isCompactH ? 9.5 : 11, weight: .bold))
                            .foregroundStyle(FolkTheme.brightGold)
                    } else {
                        Text("Chạm con cờ hoặc nút Bốc Số")
                            .font(.system(size: isCompactH ? 9.5 : 11, weight: .bold))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.82))
                    }
                }
            }
            .buttonStyle(.plain)
            .disabled(vm.state.isFinished || vm.isDrawingAnimation)

            // Câu rao Lô Tô dân gian
            if settings.showRhymesBanner {
                Text(vm.currentRhyme)
                    .font(.system(size: isCompactH ? 11 : 13.5, weight: .semibold, design: .serif))
                    .foregroundStyle(FolkTheme.inkBrown)
                    .multilineTextAlignment(.center)
                    .lineLimit(isCompactH ? 2 : 3)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 10)
                    .padding(.vertical, isCompactH ? 6 : 9)
                    .frame(maxWidth: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(FolkTheme.parchmentGradient)
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .strokeBorder(FolkTheme.warmGold.opacity(0.85), lineWidth: 1.2)
                            )
                    )
            }

            // Dải 6 con số vừa bốc gần nhất
            VStack(spacing: 4) {
                HStack {
                    Text("SỐ VỪA RA")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(1.0)
                        .foregroundStyle(FolkTheme.warmGold.opacity(0.9))
                    Spacer()
                    Button {
                        LTSoundManager.shared.play(.uiTap, volume: 0.45)
                        showDrawnBoard = true
                    } label: {
                        Text("Xem hết (\(vm.state.drawnNumbers.count))")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(FolkTheme.brightGold)
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 5) {
                    if recentNumbers.isEmpty {
                        Text("Chưa bốc con số nào")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.6))
                            .frame(maxWidth: .infinity, minHeight: isCompactH ? 24 : 30)
                    } else {
                        ForEach(Array(recentNumbers.enumerated()), id: \.offset) { idx, num in
                            Text("\(num)")
                                .font(.system(size: isCompactH ? 11.5 : 13.5, weight: .black, design: .rounded))
                                .foregroundStyle(idx == 0 ? FolkTheme.darkWood : FolkTheme.parchment)
                                .frame(maxWidth: .infinity)
                                .frame(height: isCompactH ? 25 : 31)
                                .background(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .fill(idx == 0 ? FolkTheme.brightGold : Color.white.opacity(0.11))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                .strokeBorder(
                                                    idx == 0 ? FolkTheme.lacquerRed : FolkTheme.warmGold.opacity(0.35),
                                                    lineWidth: idx == 0 ? 1.4 : 0.8
                                                )
                                        )
                                )
                        }
                    }
                }
            }

            Spacer(minLength: 0)

            // Cụm nút điều khiển chính
            VStack(spacing: isCompactH ? 6 : 9) {
                if vm.state.isFinished {
                    Button {
                        vm.startNewRound()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.clockwise.circle.fill")
                            Text("VÁN MỚI • PHÁT GIẤY MỚI")
                                .font(.system(size: isCompactH ? 12 : 14, weight: .black, design: .serif))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, isCompactH ? 10 : 13)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))

                    if !vm.state.winners.isEmpty {
                        Button {
                            LTSoundManager.shared.play(.uiTap, volume: 0.5)
                            withAnimation(.spring(response: 0.34, dampingFraction: 0.8)) {
                                vm.showKinhOverlay = true
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "crown.fill")
                                Text("Xem Bảng Vinh Danh KINH!")
                                    .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold))
                            }
                            .foregroundStyle(FolkTheme.parchment)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, isCompactH ? 7 : 10)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))
                    }
                } else {
                    // Nút HÔ KINH! rực rỡ khi người chơi dò tay đủ 5 số trên 1 hàng
                    if !vm.effectiveAutoMark && vm.humanCanClaimKinh && !vm.viewedPlayer.isAI {
                        Button {
                            vm.claimKinhForViewedPlayer()
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: "crown.fill")
                                Text("HÔ KINH! THẮNG VÁN")
                                    .font(.system(size: isCompactH ? 13 : 15.5, weight: .black, design: .serif))
                            }
                            .foregroundStyle(FolkTheme.brightGold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, isCompactH ? 10 : 13)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .jadeAccent))
                    }

                    // Nút BỐC SỐ chính
                    Button {
                        vm.drawSingleNumber()
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: "hand.point.up.left.fill")
                            Text(vm.isDrawingAnimation ? "ĐANG XÓC TÚI..." : "BỐC SỐ")
                                .font(.system(size: isCompactH ? 14 : 17, weight: .black, design: .serif))
                        }
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, isCompactH ? 10 : 14)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                    .disabled(vm.isDrawingAnimation)

                    // Hàng nút Tự Động Bốc + Nhịp tốc độ
                    HStack(spacing: 6) {
                        Button {
                            vm.toggleAutoDraw()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: vm.isAutoDrawing ? "pause.circle.fill" : "play.circle.fill")
                                Text(vm.isAutoDrawing ? "Dừng Bốc" : "Tự Bốc")
                                    .lineLimit(1)
                            }
                            .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold))
                            .foregroundStyle(vm.isAutoDrawing ? FolkTheme.brightGold : FolkTheme.parchment)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, isCompactH ? 7 : 10)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: vm.isAutoDrawing ? .jadeAccent : .secondaryWood))

                        Button {
                            LTSoundManager.shared.play(.uiTap, volume: 0.5)
                            let all = LTDrawSpeed.allCases
                            if let idx = all.firstIndex(of: settings.drawSpeed) {
                                settings.drawSpeed = all[(idx + 1) % all.count]
                            }
                        } label: {
                            Text(settings.drawSpeed.shortLabel)
                                .font(.system(size: isCompactH ? 11 : 12.5, weight: .bold))
                                .foregroundStyle(FolkTheme.warmGold)
                                .padding(.horizontal, 10)
                                .padding(.vertical, isCompactH ? 7 : 10)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))
                        .accessibilityLabel("Đổi tốc độ tự bốc số")
                    }
                }
            }
        }
        .padding(isCompactH ? 10 : 14)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(FolkTheme.darkWood.opacity(0.90))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2)
                )
                .shadow(color: Color.black.opacity(0.5), radius: 12, y: 6)
        )
    }

    // MARK: - Right Ticket Stage Panel

    private func ticketStagePanel(isCompactH: Bool) -> some View {
        ZStack(alignment: .bottom) {
            // Vuốt ngang mượt mà qua lại giữa tờ giấy dò của tất cả người chơi (đồng bộ 2 chiều với thanh tên phía trên)
            TabView(selection: $vm.selectedPlayerId) {
                ForEach(vm.state.players) { player in
                    let winnerRow = vm.state.winners.first(where: { $0.playerId == player.id })?.winningRowIndex
                    LTTicketView(
                        player: player,
                        lastDrawnNumber: vm.state.currentNumber,
                        unmarkedCalledNumbers: vm.unmarkedCalledNumbers(for: player),
                        winningRowIndex: winnerRow,
                        isInteractiveManualMode: !vm.effectiveAutoMark && !player.isAI
                    ) { tappedNum in
                        vm.handleCellTap(number: tappedNum)
                    }
                    .padding(.horizontal, 2)
                    .tag(player.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            if let banner = vm.statusBanner {
                Text(banner)
                    .font(.system(size: isCompactH ? 11 : 13, weight: .bold))
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(
                        Capsule()
                            .fill(FolkTheme.darkWood.opacity(0.93))
                            .overlay(Capsule().strokeBorder(FolkTheme.brightGold.opacity(0.85), lineWidth: 1.2))
                            .shadow(color: Color.black.opacity(0.45), radius: 8, y: 3)
                    )
                    .padding(.bottom, isCompactH ? 8 : 14)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
    }
}

/// Bảng tôn vinh chiến thắng khi có người chơi hô KINH! (hỗ trợ cả Đồng Kinh nhiều người).
private struct LTKinhOverlayView: View {
    let winners: [LTWinnerInfo]
    let players: [LTPlayer]
    let drawnCount: Int
    let roundNumber: Int
    let onInspectTicket: (Int) -> Void
    let onNewRound: () -> Void
    let onReturnToMenu: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.66)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(FolkTheme.lacquerRed)
                    Text(winners.count > 1 ? "ĐỒNG KINH RỒI!" : "KINH RỒI!")
                        .font(.system(size: 26, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.lacquerRed)
                    Image(systemName: "crown.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(FolkTheme.lacquerRed)
                }

                Text("Ván \(roundNumber) • Chiến thắng sau \(drawnCount) con số được bốc")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(FolkTheme.subtleInk)

                // Danh sách người thắng và 5 số trên hàng Kinh
                VStack(spacing: 8) {
                    ForEach(winners) { w in
                        VStack(spacing: 6) {
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(w.ticketColor.badgeColor)
                                    .frame(width: 11, height: 11)
                                Text("Chúc mừng \(w.playerName) (Hàng \(w.winningRowIndex + 1))")
                                    .font(.system(size: 15, weight: .black, design: .serif))
                                    .foregroundStyle(FolkTheme.inkBrown)
                            }

                            HStack(spacing: 7) {
                                ForEach(w.winningNumbers, id: \.self) { num in
                                    let isLast = (num == w.winningNumber)
                                    Text("\(num)")
                                        .font(.system(size: 15, weight: .black, design: .rounded))
                                        .foregroundStyle(isLast ? FolkTheme.brightGold : FolkTheme.inkBrown)
                                        .frame(width: 36, height: 36)
                                        .background(
                                            Circle()
                                                .fill(isLast ? FolkTheme.lacquerRed : Color.white.opacity(0.92))
                                                .overlay(
                                                    Circle().strokeBorder(
                                                        isLast ? FolkTheme.brightGold : FolkTheme.warmGold,
                                                        lineWidth: isLast ? 2 : 1.4
                                                    )
                                                )
                                        )
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                .fill(Color.white.opacity(0.55))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .strokeBorder(w.ticketColor.headerColor.opacity(0.45), lineWidth: 1.2)
                                )
                        )
                    }
                }

                // Tóm tắt số ván thắng của các người chơi (nếu có nhiều hơn 1 ván)
                if players.contains(where: { $0.wins > 0 }) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(players) { p in
                                HStack(spacing: 4) {
                                    Circle().fill(p.ticket.color.badgeColor).frame(width: 7, height: 7)
                                    Text("\(p.name): \(p.wins)")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(FolkTheme.inkBrown)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Color.black.opacity(0.07)))
                            }
                        }
                    }
                }

                HStack(spacing: 10) {
                    if let first = winners.first {
                        Button {
                            onInspectTicket(first.playerId)
                        } label: {
                            Text("Xem Giấy Dò")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(FolkTheme.parchment)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))
                    }

                    Button {
                        onNewRound()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "sparkles")
                            Text("Chơi Ván Mới")
                        }
                        .font(.system(size: 14, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))

                    Button {
                        onReturnToMenu()
                    } label: {
                        Text("Menu")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(FolkTheme.parchment)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))
                }
                .padding(.top, 2)
            }
            .padding(.horizontal, 22)
            .padding(.vertical, 18)
            .frame(maxWidth: 490)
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
