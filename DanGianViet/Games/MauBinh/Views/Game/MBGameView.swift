import SwiftUI

/// Bàn chơi Mậu Binh (Binh Xập Xám) 4 người trên bàn gỗ khảm lụa ngọc bích & viền sơn mài vàng đồng (Landscape):
/// - Giai đoạn Chuẩn bị / Xáo / Chia bài: 4 ghế quanh bàn với hiệu ứng xáo bài & chia 13 lá mượt mà.
/// - Giai đoạn Xếp 3 Chi: Bố cục 3 hàng bài lớn rõ nét (Chi Đầu 3 lá, Chi Giữa 5 lá, Chi Cuối 5 lá)
///   + cảnh báo Binh Lủng trực tiếp + thanh công cụ Đổi Chi 2↔3, Sắp gọn, Gợi ý xếp & Báo Mậu Binh Tới Trắng.
/// - Giai đoạn So Bài Tuần Tự & Xem Lại Bài: Hiển thị đủ 4 nhà quanh bàn, lật từng chi từ Chi Đầu → Chi Giữa → Chi Cuối kèm điểm chi từng bước!
struct MBGameView: View {
    @ObservedObject var settings: MBSettingsStore
    @StateObject private var viewModel: MauBinhViewModel
    let onExitToMenu: () -> Void

    @State private var showRulesSheet = false
    @State private var showSettingsSheet = false
    @State private var showRestartConfirm = false
    @State private var showExitConfirm = false
    @State private var glowPulse = false

    init(difficulty: MBAIDifficulty, settings: MBSettingsStore, onExitToMenu: @escaping () -> Void) {
        self.settings = settings
        self.onExitToMenu = onExitToMenu
        _viewModel = StateObject(wrappedValue: MauBinhViewModel(difficulty: difficulty, settings: settings))
    }

    var body: some View {
        ZStack {
            GeometryReader { geo in
                let isCompactH = geo.size.height < 460
                let isCompactW = geo.size.width < 760
                let hPad = max(10, min(24, geo.size.width * 0.022))

                VStack(spacing: isCompactH ? 4 : 8) {
                    // 1. Thanh công cụ trên cùng
                    topToolbar(isCompactH: isCompactH, isCompactW: isCompactW)
                        .padding(.horizontal, hPad)
                        .zIndex(20)

                    // 2. Nội dung chính tùy theo giai đoạn bàn chơi
                    switch viewModel.tablePhase {
                    case .readyToStart, .shuffling, .dealing:
                        preArrangeArena(geo: geo, isCompactH: isCompactH, isCompactW: isCompactW, hPad: hPad)
                    case .arranging:
                        arrangingWorkspace(geo: geo, isCompactH: isCompactH, isCompactW: isCompactW, hPad: hPad)
                    case .comparing, .roundOver:
                        showdownArena(geo: geo, isCompactH: isCompactH, isCompactW: isCompactW, hPad: hPad)
                    }
                }
                .padding(.top, isCompactH ? 5 : 10)
                .padding(.bottom, isCompactH ? 6 : 12)
                .frame(width: geo.size.width, height: geo.size.height)

                // Lớp lá bài bay khi đang chia
                if viewModel.tablePhase == .dealing, let flight = viewModel.activeDealFlight {
                    MBFlyingDealCardView(
                        targetSeat: flight.targetSeat,
                        canvasSize: geo.size,
                        cardWidth: isCompactH ? 34 : 44
                    )
                    .id(flight.id)
                    .allowsHitTesting(false)
                    .zIndex(28)
                }
            }

            // Thông báo nổi trên đầu bàn
            if let message = viewModel.bannerMessage {
                VStack {
                    HStack(spacing: 7) {
                        Image(systemName: viewModel.isDramaticBanner ? "sparkles" : "info.circle.fill")
                            .font(.system(size: viewModel.isDramaticBanner ? 14.5 : 12.5, weight: .bold))
                            .foregroundStyle(FolkTheme.brightGold)
                        Text(message)
                            .font(.system(size: viewModel.isDramaticBanner ? 14.5 : 12.5, weight: .bold, design: .serif))
                            .foregroundStyle(FolkTheme.brightGold)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(
                        Capsule()
                            .fill(viewModel.isDramaticBanner ? FolkTheme.lacquerRed.opacity(0.95) : FolkTheme.darkWood.opacity(0.92))
                            .overlay(Capsule().strokeBorder(FolkTheme.goldBorderGradient, lineWidth: viewModel.isDramaticBanner ? 2.0 : 1.2))
                            .shadow(color: Color.black.opacity(0.55), radius: 12, y: 5)
                    )
                    .padding(.top, 48)
                    Spacer()
                }
                .allowsHitTesting(false)
                .transition(.move(edge: .top).combined(with: .opacity))
                .zIndex(35)
            }
        }
        .background {
            ZStack {
                Image("mb_bg_courtyard")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.28), Color.clear, Color.black.opacity(0.32)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipped()
            .ignoresSafeArea()
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true)) {
                glowPulse = true
            }
        }
        .overlay {
            if viewModel.showSettlementOverlay, let settlement = viewModel.roundSettlement {
                MBRoundSettlementView(
                    settlement: settlement,
                    players: viewModel.players,
                    onInspectTable: { viewModel.dismissSettlementOverlayToInspect() },
                    onNextRound: { viewModel.startNewRound() },
                    onReturnHome: onExitToMenu
                )
                .transition(.opacity)
            }
        }
        .overlay {
            if viewModel.showBinhLungConfirm {
                FolkConfirmDialog(
                    icon: "exclamationmark.triangle.fill",
                    title: "Bài đang bị Binh Lủng!",
                    message: "Thứ tự 3 chi của Bạn chưa thỏa mãn Chi Cuối ≥ Chi Giữa ≥ Chi Đầu. Nếu so bài ngay sẽ bị phạt Binh Lủng (×2 chi). Bạn muốn quay lại xếp tiếp chứ?",
                    cancelTitle: "Quay lại xếp",
                    confirmTitle: "Vẫn so bài",
                    onCancel: { viewModel.cancelBinhLungConfirm() },
                    onConfirm: { viewModel.confirmBinhLungAndShowdown() }
                )
                .transition(.opacity)
            }
        }
        .overlay {
            if showExitConfirm {
                FolkConfirmDialog(
                    icon: "rectangle.portrait.and.arrow.right",
                    title: "Quay lại Menu chính?",
                    message: "Bạn muốn rời bàn Mậu Binh hiện tại? Ván đang xếp sẽ kết thúc nhé.",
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
                    message: "Đặt lại điểm vui cả 4 nhà về 500k và chuẩn bị xáo lại Ván 1 nhé?",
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
            MBRulesGuideView()
        }
        .sheet(isPresented: $showSettingsSheet, onDismiss: {
            viewModel.refreshPlayerName()
        }) {
            MBSettingsView(settings: settings)
        }
        .statusBarHidden(true)
    }

    // MARK: - Top Toolbar

    private func topToolbar(isCompactH: Bool, isCompactW: Bool) -> some View {
        HStack(spacing: isCompactW ? 5 : 8) {
            Button {
                MBSoundManager.shared.play(.uiTap, volume: 0.65)
                MBHapticManager.shared.tap()
                if viewModel.tablePhase == .arranging {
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
                        .fill(FolkTheme.darkWood.opacity(0.84))
                        .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.45), lineWidth: 0.9))
                )
                .lineLimit(1)

            Spacer(minLength: 4)

            if !isCompactW {
                Text(viewModel.statusHeaderText)
                    .font(.system(size: isCompactH ? 11 : 12, weight: .semibold))
                    .foregroundStyle(viewModel.isHumanBinhLung && viewModel.tablePhase == .arranging ? .white : FolkTheme.brightGold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 30)
                    .background(
                        Capsule()
                            .fill(viewModel.isHumanBinhLung && viewModel.tablePhase == .arranging ? FolkTheme.lacquerRed.opacity(0.92) : Color.black.opacity(0.52))
                            .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.45), lineWidth: 0.9))
                    )
                Spacer(minLength: 4)
            }

            HStack(spacing: isCompactW ? 5 : 7) {
                toolbarIconButton(systemImage: settings.musicEnabled ? "music.note" : "speaker.slash.fill", compact: isCompactW) {
                    settings.musicEnabled.toggle()
                    MBSoundManager.shared.play(.uiTap, volume: 0.55)
                }
                toolbarIconButton(systemImage: "arrow.counterclockwise", compact: isCompactW) {
                    MBSoundManager.shared.play(.uiTap, volume: 0.6)
                    withAnimation { showRestartConfirm = true }
                }
                toolbarIconButton(systemImage: "book.closed.fill", compact: isCompactW) {
                    MBSoundManager.shared.play(.uiTap, volume: 0.6)
                    showRulesSheet = true
                }
                toolbarIconButton(systemImage: "gearshape.fill", compact: isCompactW) {
                    MBSoundManager.shared.play(.uiTap, volume: 0.6)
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

    // MARK: - Phase 1: Ready / Shuffle / Deal Arena

    private func preArrangeArena(geo: GeometryProxy, isCompactH: Bool, isCompactW: Bool, hPad: CGFloat) -> some View {
        let deckCardW: CGFloat = isCompactH ? 46 : 64

        return VStack(spacing: isCompactH ? 6 : 12) {
            // Ghế Trên (Cô Tư)
            compactSeatPill(player: viewModel.players[2], compact: isCompactH, subtitle: nil)

            // Hàng giữa: Anh Hai | Xấp bài / Bắt đầu | Chú Ba
            HStack(spacing: isCompactW ? 8 : 16) {
                compactSeatPill(player: viewModel.players[3], compact: isCompactH, subtitle: nil)
                    .frame(width: isCompactW ? 94 : 124)

                ZStack {
                    switch viewModel.tablePhase {
                    case .readyToStart:
                        VStack(spacing: isCompactH ? 10 : 16) {
                            ZStack {
                                ForEach(0..<5, id: \.self) { idx in
                                    MBCardBackView(width: deckCardW)
                                        .offset(x: CGFloat(idx - 2) * 1.4, y: CGFloat(-idx) * 1.6)
                                }
                            }
                            .shadow(color: Color.black.opacity(0.45), radius: 10, y: 6)

                            Button {
                                MBSoundManager.shared.play(.uiTap, volume: 0.72)
                                MBHapticManager.shared.tap()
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
                            .scaleEffect(glowPulse ? 1.03 : 0.99)
                        }

                    case .shuffling:
                        let isSplit = viewModel.shuffleStep % 2 == 1
                        let spread: CGFloat = isSplit ? (isCompactH ? 38 : 54) : 3
                        let tilt: Double = isSplit ? 10 : 0

                        VStack(spacing: isCompactH ? 10 : 14) {
                            ZStack {
                                ZStack {
                                    MBCardBackView(width: deckCardW).offset(x: -2, y: -2)
                                    MBCardBackView(width: deckCardW)
                                }
                                .rotationEffect(.degrees(-tilt))
                                .offset(x: -spread, y: isSplit ? -6 : 0)

                                ZStack {
                                    MBCardBackView(width: deckCardW).offset(x: 2, y: -2)
                                    MBCardBackView(width: deckCardW)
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
                        VStack(spacing: 8) {
                            ZStack {
                                let visibleLayers = max(1, min(5, viewModel.deckRemainingCount / 10 + 1))
                                ForEach(0..<visibleLayers, id: \.self) { idx in
                                    MBCardBackView(width: deckCardW)
                                        .offset(x: CGFloat(idx) * 0.8, y: CGFloat(-idx) * 1.4)
                                }
                            }
                            .opacity(viewModel.deckRemainingCount > 0 ? 1.0 : 0.25)

                            Text("Đang chia 13 lá... (\(viewModel.deckRemainingCount) lá)")
                                .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold, design: .serif))
                                .foregroundStyle(FolkTheme.brightGold)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(FolkTheme.darkWood.opacity(0.84)))
                        }

                    default:
                        EmptyView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                compactSeatPill(player: viewModel.players[1], compact: isCompactH, subtitle: nil)
                    .frame(width: isCompactW ? 94 : 124)
            }
            .padding(.horizontal, hPad)
            .frame(maxHeight: .infinity)

            // Ghế Dưới (Bạn)
            compactSeatPill(player: viewModel.players[0], compact: isCompactH, subtitle: "1 chi = 5k")
        }
    }

    // MARK: - Phase 2: Interactive 3-Chi Arranging Workspace

    private func arrangingWorkspace(geo: GeometryProxy, isCompactH: Bool, isCompactW: Bool, hPad: CGFloat) -> some View {
        let foulLinks = viewModel.humanFoulLinks
        let railWidth: CGFloat = isCompactW ? 156 : min(215, geo.size.width * 0.25)
        // Tính toán kích thước lá bài tối ưu cho 3 hàng xếp bài trên cả iPhone & iPad!
        let availableBoardH = max(210, geo.size.height - (isCompactH ? 84 : 118))
        let rowBudgetH = (availableBoardH - (isCompactH ? 16 : 26)) / 3.0
        let cardH = max(56, min(isCompactH ? 84 : 116, rowBudgetH - (isCompactH ? 8 : 14)))
        let cardW = cardH / 1.42

        return VStack(spacing: isCompactH ? 4 : 8) {
            // Dải trạng thái gọn gàng của 3 đối thủ AI phía trên
            HStack(spacing: isCompactW ? 6 : 12) {
                ForEach([3, 2, 1], id: \.self) { seat in
                    let p = viewModel.players[seat]
                    HStack(spacing: 6) {
                        Circle()
                            .fill(p.isReady ? FolkTheme.jadeGreen : FolkTheme.warmGold)
                            .frame(width: 7, height: 7)
                        Text(p.name)
                            .font(.system(size: isCompactH ? 10.5 : 12, weight: .bold, design: .serif))
                            .foregroundStyle(FolkTheme.parchment)
                        Text("\(p.scoreK)k")
                            .font(.system(size: isCompactH ? 10 : 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(FolkTheme.warmGold)
                        Text(p.isReady ? "✓ Xong" : "Đang xếp...")
                            .font(.system(size: isCompactH ? 9.5 : 10.5, weight: .bold))
                            .foregroundStyle(p.isReady ? Color(red: 0.62, green: 0.96, blue: 0.72) : FolkTheme.parchment.opacity(0.68))
                    }
                    .padding(.horizontal, isCompactW ? 8 : 11)
                    .padding(.vertical, isCompactH ? 3.5 : 5)
                    .background(
                        Capsule()
                            .fill(FolkTheme.darkWood.opacity(0.84))
                            .overlay(Capsule().strokeBorder(p.isReady ? FolkTheme.jadeGreen.opacity(0.7) : FolkTheme.warmGold.opacity(0.38), lineWidth: 1))
                    )
                }
            }
            .padding(.horizontal, hPad)

            // Không gian chính: Trái = 3 hàng chi lớn dễ chạm | Phải = Thanh nút điều khiển xếp bài
            HStack(spacing: isCompactW ? 8 : 14) {
                // Bảng 3 chi của Bạn
                VStack(spacing: isCompactH ? 4 : 8) {
                    arrangingChiRow(
                        slot: .front,
                        cards: viewModel.humanArrangement.front,
                        rank: viewModel.humanFrontRank,
                        isFoulRow: foulLinks.frontMiddleFoul,
                        cardW: cardW,
                        isCompactH: isCompactH
                    )

                    if foulLinks.frontMiddleFoul {
                        foulConnectorBanner(text: "⚠️ BINH LỦNG: Chi Giữa phải ≥ Chi Đầu!", compact: isCompactH)
                    }

                    arrangingChiRow(
                        slot: .middle,
                        cards: viewModel.humanArrangement.middle,
                        rank: viewModel.humanMiddleRank,
                        isFoulRow: foulLinks.frontMiddleFoul || foulLinks.middleBackFoul,
                        cardW: cardW,
                        isCompactH: isCompactH
                    )

                    if foulLinks.middleBackFoul {
                        foulConnectorBanner(text: "⚠️ BINH LỦNG: Chi Cuối phải ≥ Chi Giữa!", compact: isCompactH)
                    }

                    arrangingChiRow(
                        slot: .back,
                        cards: viewModel.humanArrangement.back,
                        rank: viewModel.humanBackRank,
                        isFoulRow: foulLinks.middleBackFoul,
                        cardW: cardW,
                        isCompactH: isCompactH
                    )
                }
                .padding(.horizontal, isCompactH ? 8 : 14)
                .padding(.vertical, isCompactH ? 6 : 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.black.opacity(0.26))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(
                                    viewModel.isHumanBinhLung
                                        ? FolkTheme.emberRed.opacity(0.85)
                                        : (viewModel.humanNaturalActive != nil ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.45)),
                                    lineWidth: (viewModel.isHumanBinhLung || viewModel.humanNaturalActive != nil) ? 2.2 : 1.2
                                )
                        )
                )

                // Thanh thao tác bên phải
                arrangingControlRail(width: railWidth, isCompactH: isCompactH)
            }
            .padding(.horizontal, hPad)
            .frame(maxHeight: .infinity)
        }
    }

    private func arrangingChiRow(
        slot: MBChiSlot,
        cards: [MBCard],
        rank: MBHandRank,
        isFoulRow: Bool,
        cardW: CGFloat,
        isCompactH: Bool
    ) -> some View {
        let special = MauBinhEngine.specialHandLabel(for: rank, in: slot)
        let cardSpacing: CGFloat = isCompactH ? 4 : 7

        return HStack(spacing: isCompactH ? 8 : 12) {
            // Nhãn bên trái: Tên chi + Bộ bài hiện tại
            VStack(alignment: .leading, spacing: 2) {
                Text(slot.title)
                    .font(.system(size: isCompactH ? 10 : 12, weight: .bold, design: .serif))
                    .foregroundStyle(FolkTheme.parchment.opacity(0.8))

                Text(rank.displayName)
                    .font(.system(size: isCompactH ? 11.5 : 14, weight: .black, design: .serif))
                    .foregroundStyle(isFoulRow ? Color(red: 1.0, green: 0.62, blue: 0.58) : (rank.category.isHighlight ? FolkTheme.brightGold : FolkTheme.parchment))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                if let special {
                    Text(special)
                        .font(.system(size: isCompactH ? 8.5 : 10, weight: .black))
                        .foregroundStyle(FolkTheme.inkBrown)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(FolkTheme.brightGold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
            }
            .frame(width: isCompactH ? 86 : 124, alignment: .leading)

            // Các lá bài trong chi (chạm để chọn / đổi chỗ)
            HStack(spacing: cardSpacing) {
                ForEach(Array(cards.enumerated()), id: \.element.id) { idx, card in
                    let isSelected = viewModel.selectedLocation == MauBinhViewModel.CardLocation(slot: slot, index: idx)
                    MBPlayingCardView(
                        card: card,
                        width: cardW,
                        isSelected: isSelected,
                        isFoul: isFoulRow
                    )
                    .offset(y: isSelected ? -(isCompactH ? 7 : 10) : 0)
                    .scaleEffect(isSelected ? 1.05 : 1.0)
                    .onTapGesture {
                        viewModel.tapCard(slot: slot, index: idx)
                    }
                    .animation(.spring(response: 0.22, dampingFraction: 0.72), value: isSelected)
                }
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .padding(.horizontal, isCompactH ? 8 : 12)
        .padding(.vertical, isCompactH ? 3 : 5)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isFoulRow ? FolkTheme.lacquerRed.opacity(0.24) : Color.black.opacity(0.18))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(isFoulRow ? FolkTheme.emberRed.opacity(0.75) : FolkTheme.warmGold.opacity(0.24), lineWidth: 1)
                )
        )
    }

    private func foulConnectorBanner(text: String, compact: Bool) -> some View {
        Text(text)
            .font(.system(size: compact ? 9.5 : 11, weight: .black))
            .foregroundStyle(FolkTheme.brightGold)
            .padding(.horizontal, 10)
            .padding(.vertical, 2)
            .background(Capsule().fill(FolkTheme.lacquerRed.opacity(0.95)))
    }

    private func arrangingControlRail(width: CGFloat, isCompactH: Bool) -> some View {
        VStack(spacing: isCompactH ? 6 : 10) {
            // Điểm Bạn + Đồng hồ đếm ngược
            VStack(spacing: 3) {
                HStack(spacing: 5) {
                    Text(viewModel.humanPlayer.name)
                        .font(.system(size: isCompactH ? 11.5 : 13.5, weight: .bold, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .lineLimit(1)
                    Spacer()
                    Text("\(viewModel.humanPlayer.scoreK)k")
                        .font(.system(size: isCompactH ? 11.5 : 13, weight: .black, design: .rounded))
                        .foregroundStyle(FolkTheme.parchment)
                }

                HStack(spacing: 5) {
                    Image(systemName: viewModel.remainingSeconds != nil ? "timer" : "infinity")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle((viewModel.remainingSeconds ?? 99) <= 10 ? FolkTheme.emberRed : FolkTheme.warmGold)
                    Text(viewModel.remainingSeconds.map { "Còn \($0) giây" } ?? "Không giới hạn")
                        .font(.system(size: isCompactH ? 10.5 : 12, weight: .bold, design: .rounded))
                        .foregroundStyle((viewModel.remainingSeconds ?? 99) <= 10 ? Color(red: 1.0, green: 0.65, blue: 0.6) : FolkTheme.parchment.opacity(0.88))
                    Spacer()
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, isCompactH ? 6 : 8)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(FolkTheme.darkWood.opacity(0.9))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(FolkTheme.warmGold.opacity(0.55), lineWidth: 1))
            )

            // Nếu Bạn có Tới Trắng -> Nút BÁO MẬU BINH phát sáng vàng rực!
            if let nat = viewModel.availableNaturalForHuman {
                Button {
                    viewModel.declareNaturalWin()
                } label: {
                    VStack(spacing: 1) {
                        HStack(spacing: 4) {
                            Image(systemName: "sparkles")
                            Text("BÁO MẬU BINH!")
                        }
                        .font(.system(size: isCompactH ? 11.5 : 13, weight: .black, design: .serif))
                        Text("\(nat.natural.vietnameseName) (+\(nat.natural.chiPerOpponent) chi)")
                            .font(.system(size: 9.5, weight: .bold))
                    }
                    .foregroundStyle(FolkTheme.brightGold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, isCompactH ? 7 : 10)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                .scaleEffect(glowPulse ? 1.03 : 0.99)
            }

            // Gợi ý xếp bài thông minh (luân phiên nhiều thế bài)
            Button {
                viewModel.applyNextSuggestion()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "lightbulb.fill")
                        .foregroundStyle(FolkTheme.brightGold)
                    Text(viewModel.suggestionIndex >= 0
                         ? "Gợi ý (\(viewModel.suggestionIndex + 1)/\(max(1, viewModel.suggestions.count)))"
                         : "Gợi ý xếp")
                }
                .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold))
                .foregroundStyle(FolkTheme.brightGold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, isCompactH ? 7 : 10)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .jadeAccent))

            // Đổi nhanh Chi 2 <-> Chi 3
            Button {
                viewModel.swapMiddleAndBack()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "arrow.up.arrow.down")
                    Text("Đổi Chi 2 ↔ 3")
                }
                .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold))
                .foregroundStyle(FolkTheme.parchment)
                .frame(maxWidth: .infinity)
                .padding(.vertical, isCompactH ? 7 : 10)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

            // Sắp gọn các lá trong từng chi
            Button {
                viewModel.sortCardsInsideChis()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "line.3.horizontal.decrease")
                    Text("Sắp gọn bài")
                }
                .font(.system(size: isCompactH ? 11.5 : 13, weight: .bold))
                .foregroundStyle(FolkTheme.parchment)
                .frame(maxWidth: .infinity)
                .padding(.vertical, isCompactH ? 7 : 10)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

            Spacer(minLength: 2)

            // Nút XONG BÀI (chốt so bài)
            Button {
                viewModel.requestConfirmArrangement()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: viewModel.isHumanBinhLung ? "exclamationmark.triangle.fill" : "checkmark.seal.fill")
                        .font(.system(size: isCompactH ? 13 : 15, weight: .bold))
                    Text(viewModel.isHumanBinhLung ? "XONG (LỦNG)" : "XONG BÀI")
                        .font(.system(size: isCompactH ? 13 : 15.5, weight: .black, design: .serif))
                        .tracking(0.5)
                }
                .foregroundStyle(FolkTheme.brightGold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, isCompactH ? 10 : 14)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
            .scaleEffect(!viewModel.isHumanBinhLung && glowPulse ? 1.025 : 0.995)
        }
        .padding(isCompactH ? 8 : 12)
        .frame(width: width)
        .frame(maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(FolkTheme.darkWood.opacity(0.80))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 1.5))
        )
    }

    // MARK: - Phase 3 & 4: Full 4-Player Showdown & Inspection Table

    private func showdownArena(geo: GeometryProxy, isCompactH: Bool, isCompactW: Bool, hPad: CGFloat) -> some View {
        let oppCardW: CGFloat = isCompactH ? 23 : min(36, geo.size.height * 0.048)
        let humanCardW: CGFloat = isCompactH ? 26 : min(42, geo.size.height * 0.056)

        return VStack(spacing: isCompactH ? 2 : 6) {
            // Ghế Trên: Cô Tư (Seat 2)
            showdownPlayerBoard(player: viewModel.players[2], cardW: oppCardW, isCompactH: isCompactH, horizontalMeta: true)

            // Hàng Giữa: Anh Hai (Seat 3) | Khung trạng thái so chi giữa bàn | Chú Ba (Seat 1)
            HStack(spacing: isCompactW ? 6 : 14) {
                showdownPlayerBoard(player: viewModel.players[3], cardW: oppCardW, isCompactH: isCompactH, horizontalMeta: false)

                showdownCenterStage(isCompactH: isCompactH)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                showdownPlayerBoard(player: viewModel.players[1], cardW: oppCardW, isCompactH: isCompactH, horizontalMeta: false)
            }
            .padding(.horizontal, hPad)
            .frame(maxHeight: .infinity)

            // Ghế Dưới: Bạn (Seat 0)
            showdownPlayerBoard(player: viewModel.players[0], cardW: humanCardW, isCompactH: isCompactH, horizontalMeta: true)
        }
    }

    private func showdownCenterStage(isCompactH: Bool) -> some View {
        VStack(spacing: isCompactH ? 7 : 12) {
            if case .comparing(let step) = viewModel.tablePhase {
                VStack(spacing: 4) {
                    Text(step.bannerTitle)
                        .font(.system(size: isCompactH ? 13 : 17, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .multilineTextAlignment(.center)

                    // Tiến độ 3 chi
                    HStack(spacing: 6) {
                        stepDot(label: "Chi 1", active: step == .frontChi, done: step.rawValue > 1)
                        stepDot(label: "Chi 2", active: step == .middleChi, done: step.rawValue > 2)
                        stepDot(label: "Chi 3", active: step == .backChi, done: step.rawValue > 3)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, isCompactH ? 7 : 10)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(FolkTheme.darkWood.opacity(0.88))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 1.5))
                )

                Button {
                    viewModel.skipToSummary()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "forward.fill")
                        Text("Xem nhanh kết quả")
                    }
                    .font(.system(size: isCompactH ? 11 : 12.5, weight: .bold))
                    .foregroundStyle(FolkTheme.parchment)
                    .padding(.horizontal, 13)
                    .padding(.vertical, isCompactH ? 6 : 8)
                }
                .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))
            } else if viewModel.tablePhase == .roundOver {
                VStack(spacing: isCompactH ? 6 : 10) {
                    Button {
                        MBSoundManager.shared.play(.uiTap, volume: 0.65)
                        viewModel.openSettlementOverlay()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "list.bullet.rectangle.portrait.fill")
                            Text("Bảng Tổng Kết")
                        }
                        .font(.system(size: isCompactH ? 11.5 : 13.5, weight: .bold))
                        .foregroundStyle(FolkTheme.parchment)
                        .padding(.horizontal, 14)
                        .padding(.vertical, isCompactH ? 7 : 9)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .jadeAccent))

                    Button {
                        MBSoundManager.shared.play(.uiTap, volume: 0.72)
                        MBHapticManager.shared.tap()
                        viewModel.startNewRound()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                            Text("VÁN \(viewModel.roundNumber + 1)")
                        }
                        .font(.system(size: isCompactH ? 13 : 15, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .padding(.horizontal, 18)
                        .padding(.vertical, isCompactH ? 8 : 11)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                }
            }
        }
    }

    private func stepDot(label: String, active: Bool, done: Bool) -> some View {
        Text(label)
            .font(.system(size: 9.5, weight: .bold))
            .foregroundStyle(active ? FolkTheme.inkBrown : (done ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.55)))
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(
                Capsule().fill(active ? FolkTheme.brightGold : (done ? FolkTheme.jadeGreen.opacity(0.85) : Color.white.opacity(0.12)))
            )
    }

    private func showdownPlayerBoard(player: MBPlayerState, cardW: CGFloat, isCompactH: Bool, horizontalMeta: Bool) -> some View {
        let delta = viewModel.seatStepDelta[player.seatIndex]
        let badge = viewModel.seatStepBadge[player.seatIndex]
        let isFoul = viewModel.roundSettlement?.entries.first(where: { $0.seatIndex == player.seatIndex })?.isBinhLung ?? false

        let metaView = HStack(spacing: 6) {
            Text(player.name)
                .font(.system(size: isCompactH ? 10.5 : 12.5, weight: .bold, design: .serif))
                .foregroundStyle(player.isHuman ? FolkTheme.brightGold : FolkTheme.parchment)
                .lineLimit(1)

            Text("\(player.scoreK)k")
                .font(.system(size: isCompactH ? 10 : 11.5, weight: .bold, design: .rounded))
                .foregroundStyle(FolkTheme.warmGold)

            if let badge {
                Text(badge)
                    .font(.system(size: isCompactH ? 9 : 10.5, weight: .bold))
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1.5)
                    .background(Capsule().fill(isFoul ? FolkTheme.lacquerRed : Color.black.opacity(0.6)))
                    .lineLimit(1)
            }

            if let delta, delta != 0 {
                Text(delta > 0 ? "+\(delta)" : "\(delta)")
                    .font(.system(size: isCompactH ? 10 : 12, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 1.5)
                    .background(Capsule().fill(delta > 0 ? FolkTheme.jadeGreen : FolkTheme.lacquerRed))
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(
            Capsule()
                .fill(FolkTheme.darkWood.opacity(0.88))
                .overlay(Capsule().strokeBorder(player.isHuman ? FolkTheme.brightGold.opacity(0.8) : FolkTheme.warmGold.opacity(0.45), lineWidth: 1))
        )

        let overlapX = -(cardW * 0.24)
        let rowOverlapY = -(cardW * 0.44)

        let cardsStack = VStack(spacing: rowOverlapY) {
            showdownChiRow(cards: player.arrangement.front, slot: .front, seatIndex: player.seatIndex, cardW: cardW, overlapX: overlapX, isFoul: isFoul)
                .zIndex(viewModel.isSlotHighlightedInCompare(.front) ? 20 : 1)
            showdownChiRow(cards: player.arrangement.middle, slot: .middle, seatIndex: player.seatIndex, cardW: cardW, overlapX: overlapX, isFoul: isFoul)
                .zIndex(viewModel.isSlotHighlightedInCompare(.middle) ? 20 : 2)
            showdownChiRow(cards: player.arrangement.back, slot: .back, seatIndex: player.seatIndex, cardW: cardW, overlapX: overlapX, isFoul: isFoul)
                .zIndex(viewModel.isSlotHighlightedInCompare(.back) ? 20 : 3)
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.black.opacity(0.26))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(isFoul ? FolkTheme.emberRed : FolkTheme.warmGold.opacity(0.32), lineWidth: isFoul ? 1.6 : 1)
                )
        )

        return Group {
            if horizontalMeta {
                HStack(spacing: 10) {
                    cardsStack
                    metaView
                }
            } else {
                VStack(spacing: 4) {
                    metaView
                    cardsStack
                }
            }
        }
    }

    private func showdownChiRow(
        cards: [MBCard],
        slot: MBChiSlot,
        seatIndex: Int,
        cardW: CGFloat,
        overlapX: CGFloat,
        isFoul: Bool
    ) -> some View {
        let revealed = viewModel.isSlotRevealed(slot, for: seatIndex)
        let highlighted = viewModel.isSlotHighlightedInCompare(slot)

        return HStack(spacing: overlapX) {
            ForEach(cards) { card in
                if revealed {
                    MBPlayingCardView(
                        card: card,
                        width: cardW,
                        isHighlighted: highlighted,
                        isFoul: isFoul,
                        isDimmed: !highlighted && viewModel.tablePhase != .roundOver
                    )
                } else {
                    MBCardBackView(width: cardW)
                }
            }
        }
        .scaleEffect(highlighted ? 1.07 : 1.0)
        .zIndex(highlighted ? 10 : 1)
        .animation(.spring(response: 0.28, dampingFraction: 0.74), value: revealed)
        .animation(.spring(response: 0.28, dampingFraction: 0.74), value: highlighted)
    }

    // MARK: - Shared Helpers

    private func compactSeatPill(player: MBPlayerState, compact: Bool, subtitle: String?) -> some View {
        VStack(spacing: 2) {
            Text(player.name)
                .font(.system(size: compact ? 11.5 : 13, weight: .bold, design: .serif))
                .foregroundStyle(player.isHuman ? FolkTheme.brightGold : FolkTheme.parchment)
                .lineLimit(1)
            HStack(spacing: 4) {
                Text("\(player.scoreK)k")
                    .font(.system(size: compact ? 10.5 : 11.5, weight: .bold, design: .rounded))
                    .foregroundStyle(FolkTheme.warmGold)
                if let subtitle {
                    Text("• \(subtitle)")
                        .font(.system(size: compact ? 9.5 : 10.5, weight: .semibold))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.78))
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, compact ? 5 : 7)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(FolkTheme.darkWood.opacity(0.86))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(player.isHuman ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.5), lineWidth: player.isHuman ? 1.5 : 1)
                )
        )
    }
}

// MARK: - Hoạt ảnh lá bài bay từ giữa bàn về 4 ghế khi chia bài

private struct MBFlyingDealCardView: View {
    let targetSeat: Int
    let canvasSize: CGSize
    let cardWidth: CGFloat

    @State private var hasArrived = false

    private var destinationOffset: CGSize {
        let halfW = canvasSize.width * 0.38
        let halfH = canvasSize.height * 0.35
        switch targetSeat {
        case 0: return CGSize(width: 0, height: halfH)
        case 1: return CGSize(width: halfW, height: 0)
        case 2: return CGSize(width: 0, height: -halfH)
        default: return CGSize(width: -halfW, height: 0)
        }
    }

    var body: some View {
        MBCardBackView(width: cardWidth)
            .position(x: canvasSize.width * 0.5, y: canvasSize.height * 0.5)
            .offset(hasArrived ? destinationOffset : .zero)
            .rotationEffect(.degrees(hasArrived ? Double(targetSeat * 24 - 30) : 0))
            .opacity(hasArrived ? 0.12 : 0.96)
            .onAppear {
                withAnimation(.easeOut(duration: 0.16)) {
                    hasArrived = true
                }
            }
    }
}
