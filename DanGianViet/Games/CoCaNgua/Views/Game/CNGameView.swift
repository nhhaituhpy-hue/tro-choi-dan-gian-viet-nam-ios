import SwiftUI

/// Màn hình bàn chơi Cờ Cá Ngựa cổ điển (tối ưu màn hình ngang iPad & iPhone).
struct CNGameView: View {
    @StateObject private var viewModel: CNViewModel
    @ObservedObject var settings: CNSettingsStore
    let onExitToMenu: () -> Void

    @State private var showRules = false
    @State private var showSettings = false
    @State private var showExitConfirm = false
    @State private var showRestartConfirm = false

    init(mode: CNGameMode, settings: CNSettingsStore, onExitToMenu: @escaping () -> Void) {
        self._viewModel = StateObject(wrappedValue: CNViewModel(mode: mode, settings: settings))
        self.settings = settings
        self.onExitToMenu = onExitToMenu
    }

    var body: some View {
        GeometryReader { geo in
            let isCompactH = geo.size.height < 460
            let topBarH: CGFloat = isCompactH ? 42 : 52
            let padH: CGFloat = isCompactH ? 12 : 22
            let padV: CGFloat = isCompactH ? 6 : 12
            let availH = max(220, geo.size.height - topBarH - padV * 2 - 8)
            let availW = max(320, geo.size.width - padH * 2)
            let panelMinW: CGFloat = isCompactH ? 215 : 285
            let spacing: CGFloat = isCompactH ? 12 : 20
            let boardSize = max(210, min(availH, availW - panelMinW - spacing))
            let panelWidth = max(panelMinW, min(350, availW - boardSize - spacing))

            ZStack {
                VStack(spacing: isCompactH ? 6 : 10) {
                    topBar(compact: isCompactH)
                        .frame(height: topBarH)

                    HStack(alignment: .center, spacing: spacing) {
                        Spacer(minLength: 0)

                        CNBoardView(viewModel: viewModel, boardSize: boardSize)

                        controlPanel(width: panelWidth, height: boardSize, compact: isCompactH)

                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(.horizontal, padH)
                .padding(.vertical, padV)

                // Banner sự kiện nổi bật (Đá Ngựa / Xuất Chuồng / Về Chuồng)
                if let banner = viewModel.eventBanner {
                    VStack {
                        HStack(spacing: 10) {
                            Image(systemName: "sparkles")
                                .font(.system(size: isCompactH ? 15 : 19, weight: .bold))
                                .foregroundStyle(FolkTheme.brightGold)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(banner.title)
                                    .font(.system(size: isCompactH ? 14 : 18, weight: .black, design: .serif))
                                    .foregroundStyle(FolkTheme.brightGold)
                                Text(banner.subtitle)
                                    .font(.system(size: isCompactH ? 10.5 : 12.5, weight: .semibold))
                                    .foregroundStyle(FolkTheme.parchment)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, isCompactH ? 8 : 11)
                        .background(
                            Capsule()
                                .fill(banner.accentColor.opacity(0.95))
                                .overlay(Capsule().strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2))
                                .shadow(color: Color.black.opacity(0.55), radius: 12, y: 5)
                        )
                        .padding(.top, topBarH + 10)
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
                }

                // Bảng chiến thắng cuối ván
                if viewModel.phase == .gameOver, let winner = viewModel.boardState.winner {
                    CNGameOverView(
                        winnerColor: winner,
                        boardState: viewModel.boardState,
                        rules: viewModel.rules,
                        onPlayAgain: {
                            viewModel.restartMatch()
                        },
                        onExitToMenu: {
                            viewModel.stopAllActivity()
                            onExitToMenu()
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }

                // Hộp thoại xác nhận thoát về menu
                if showExitConfirm {
                    FolkConfirmDialog(
                        icon: "arrow.uturn.backward.circle.fill",
                        title: "Rời Bàn Cờ Cá Ngựa?",
                        message: "Ván đấu hiện tại đang diễn ra. Bạn có chắc muốn quay về sảnh Cờ Cá Ngựa không?",
                        cancelTitle: "Chơi tiếp",
                        confirmTitle: "Về sảnh",
                        onCancel: { showExitConfirm = false },
                        onConfirm: {
                            showExitConfirm = false
                            viewModel.stopAllActivity()
                            onExitToMenu()
                        }
                    )
                }

                // Hộp thoại xác nhận chơi lại từ đầu
                if showRestartConfirm {
                    FolkConfirmDialog(
                        icon: "arrow.counterclockwise.circle.fill",
                        title: "Chơi Lại Ván Mới?",
                        message: "Toàn bộ quân ngựa sẽ quay về chuồng để bắt đầu một ván mới.",
                        cancelTitle: "Để sau",
                        confirmTitle: "Chơi lại",
                        onCancel: { showRestartConfirm = false },
                        onConfirm: {
                            showRestartConfirm = false
                            viewModel.restartMatch()
                        }
                    )
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background {
            ZStack {
                Image("cn_bg_courtyard")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.32), Color.black.opacity(0.18), Color.black.opacity(0.42)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipped()
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showRules) {
            CNRulesView()
        }
        .sheet(isPresented: $showSettings) {
            CNSettingsView(settings: settings)
        }
        .onDisappear {
            viewModel.stopAllActivity()
        }
        .statusBarHidden(true)
    }

    // MARK: - Top Bar

    private func topBar(compact: Bool) -> some View {
        HStack(spacing: 8) {
            Button {
                CNSoundManager.shared.play(.uiTap, volume: 0.5)
                if viewModel.phase == .readyToStart || viewModel.phase == .gameOver {
                    viewModel.stopAllActivity()
                    onExitToMenu()
                } else {
                    showExitConfirm = true
                }
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                    Text("Sảnh")
                }
                .font(.system(size: compact ? 11.5 : 13, weight: .bold))
                .foregroundStyle(FolkTheme.parchment)
                .padding(.horizontal, compact ? 10 : 13)
                .frame(minHeight: compact ? 32 : 36)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

            HStack(spacing: 7) {
                CNMiniHorseIcon(color: viewModel.currentPlayer.color, size: compact ? 18 : 22)
                Text(viewModel.mode.displayTitle)
                    .font(.system(size: compact ? 11.5 : 14, weight: .black, design: .serif))
                    .foregroundStyle(FolkTheme.brightGold)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(FolkTheme.darkWood.opacity(0.84))
                    .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.6), lineWidth: 1))
            )

            Spacer(minLength: 6)

            Button {
                settings.musicEnabled.toggle()
                CNSoundManager.shared.play(.uiTap, volume: 0.5)
            } label: {
                Image(systemName: settings.musicEnabled ? "music.note" : "speaker.slash.fill")
                    .font(.system(size: compact ? 12 : 14, weight: .bold))
                    .foregroundStyle(settings.musicEnabled ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.5))
                    .frame(width: compact ? 32 : 36, height: compact ? 32 : 36)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
            .accessibilityLabel("Bật hoặc tắt nhạc sáo trúc")

            Button {
                CNSoundManager.shared.play(.uiTap, volume: 0.5)
                showRules = true
            } label: {
                Image(systemName: "book.fill")
                    .font(.system(size: compact ? 12 : 14, weight: .bold))
                    .foregroundStyle(FolkTheme.parchment)
                    .frame(width: compact ? 32 : 36, height: compact ? 32 : 36)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
            .accessibilityLabel("Luật chơi Cờ Cá Ngựa")

            Button {
                CNSoundManager.shared.play(.uiTap, volume: 0.5)
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: compact ? 12 : 14, weight: .bold))
                    .foregroundStyle(FolkTheme.parchment)
                    .frame(width: compact ? 32 : 36, height: compact ? 32 : 36)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
            .accessibilityLabel("Cài đặt")

            Button {
                CNSoundManager.shared.play(.uiTap, volume: 0.5)
                if viewModel.phase == .readyToStart {
                    viewModel.restartMatch()
                } else {
                    showRestartConfirm = true
                }
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: compact ? 12 : 14, weight: .bold))
                    .foregroundStyle(FolkTheme.parchment)
                    .frame(width: compact ? 32 : 36, height: compact ? 32 : 36)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
            .accessibilityLabel("Chơi lại ván mới")
        }
    }

    // MARK: - Right Control Console

    private func controlPanel(width: CGFloat, height: CGFloat, compact: Bool) -> some View {
        let actor = viewModel.currentPlayer
        let diceSize: CGFloat = compact ? 62 : 84

        return VStack(spacing: compact ? 8 : 13) {
            // 1. Thẻ báo lượt hiện tại rõ ràng
            VStack(spacing: compact ? 4 : 6) {
                HStack(spacing: 8) {
                    CNMiniHorseIcon(color: actor.color, size: compact ? 24 : 30)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(actor.isAI ? "LƯỢT MÁY" : "LƯỢT CỦA BẠN")
                            .font(.system(size: compact ? 9.5 : 11, weight: .bold))
                            .tracking(1.0)
                            .foregroundStyle(FolkTheme.brightGold)
                        Text(actor.name)
                            .font(.system(size: compact ? 14 : 18, weight: .black, design: .serif))
                            .foregroundStyle(Color.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    Spacer()
                    if viewModel.lastBonusTurnGranted && viewModel.phase == .waitingForRoll {
                        Text("+1 LƯỢT")
                            .font(.system(size: compact ? 9 : 10.5, weight: .black))
                            .foregroundStyle(FolkTheme.darkWood)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Capsule().fill(FolkTheme.brightGold))
                    }
                }

                Text(viewModel.statusBanner)
                    .font(.system(size: compact ? 10.5 : 12.5, weight: .semibold))
                    .foregroundStyle(FolkTheme.parchment.opacity(0.92))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(compact ? 9 : 13)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(actor.color.deepColor.opacity(0.92))
                    .overlay(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .strokeBorder(
                                viewModel.isHumanTurnToRoll || viewModel.isHumanTurnToChoose
                                    ? FolkTheme.brightGold
                                    : actor.color.lightTint.opacity(0.5),
                                lineWidth: (viewModel.isHumanTurnToRoll || viewModel.isHumanTurnToChoose) ? 2.4 : 1.2
                            )
                    )
            )

            // 2. Khu vực Xúc Xắc + Nút Tung / Chọn Nhanh
            VStack(spacing: compact ? 8 : 12) {
                Button {
                    viewModel.humanRollDice()
                } label: {
                    CNDiceView(
                        value: viewModel.diceValue,
                        size: diceSize,
                        spinCount: viewModel.diceRollSpinCount,
                        isRolling: viewModel.phase == .rollingDice,
                        isHighlightedForTap: viewModel.isHumanTurnToRoll
                    )
                }
                .buttonStyle(.plain)
                .disabled(!viewModel.isHumanTurnToRoll)

                if viewModel.isHumanTurnToRoll {
                    Button {
                        viewModel.humanRollDice()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "dice.fill")
                            Text("TUNG XÚC XẮC")
                                .font(.system(size: compact ? 12.5 : 15, weight: .black, design: .serif))
                        }
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, compact ? 8 : 11)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                } else if viewModel.isHumanTurnToChoose {
                    // Nút chọn nhanh từng nước đi hợp lệ (bên cạnh việc chạm trực tiếp quân ngựa trên bàn!)
                    VStack(spacing: 5) {
                        Text("Chạm quân ngựa sáng hoặc chọn nhanh:")
                            .font(.system(size: compact ? 9.5 : 11, weight: .semibold))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.85))

                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: 5) {
                                ForEach(viewModel.validMoves) { move in
                                    Button {
                                        viewModel.humanSelectMove(move)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: moveIcon(for: move))
                                                .font(.system(size: 11, weight: .bold))
                                            Text(moveLabel(for: move))
                                                .font(.system(size: compact ? 11 : 12.5, weight: .bold))
                                                .lineLimit(1)
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.system(size: 10, weight: .bold))
                                        }
                                        .foregroundStyle(move.kickedPiece != nil ? FolkTheme.brightGold : FolkTheme.parchment)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, compact ? 6 : 7.5)
                                        .frame(maxWidth: .infinity)
                                    }
                                    .buttonStyle(FolkActionButtonStyle(variant: move.kickedPiece != nil ? .primaryRed : .secondaryWood))
                                }
                            }
                        }
                        .frame(maxHeight: compact ? 72 : 112)
                    }
                } else if viewModel.phase == .readyToStart {
                    Button {
                        viewModel.startMatch()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                            Text("BẮT ĐẦU VÁN")
                                .font(.system(size: compact ? 12.5 : 15, weight: .black, design: .serif))
                        }
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, compact ? 8 : 11)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                } else {
                    // Không hiển thị vòng xoay loading (ProgressView) — hiển thị dải trạng thái dân gian mượt mà!
                    HStack(spacing: 7) {
                        Image(systemName: viewModel.phase == .rollingDice ? "dice.fill" : "sparkles")
                            .font(.system(size: compact ? 12 : 14, weight: .bold))
                            .foregroundStyle(FolkTheme.brightGold)
                        Text(nonInteractivePhaseLabel)
                            .font(.system(size: compact ? 11.5 : 13, weight: .bold, design: .serif))
                            .foregroundStyle(FolkTheme.parchment)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, compact ? 8 : 11)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.white.opacity(0.06))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(FolkTheme.warmGold.opacity(0.35), lineWidth: 1)
                            )
                    )
                }
            }
            .padding(compact ? 10 : 14)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(FolkTheme.darkWood.opacity(0.88))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(FolkTheme.warmGold.opacity(0.55), lineWidth: 1.4)
                    )
            )

            // 3. Bảng tiến độ & số lần Đá Ngựa của từng màu
            VStack(alignment: .leading, spacing: compact ? 4 : 6) {
                Text("TIẾN ĐỘ CÁC ĐỘI")
                    .font(.system(size: compact ? 9 : 10.5, weight: .bold))
                    .tracking(1.1)
                    .foregroundStyle(FolkTheme.warmGold)

                ForEach(viewModel.boardState.players) { p in
                    let done = viewModel.boardState.finishedCount(for: p.color, rules: viewModel.rules)
                    let kicks = viewModel.boardState.kickCounts[p.color, default: 0]
                    let isTurn = (p.color == actor.color && viewModel.phase != .readyToStart && !viewModel.boardState.isGameOver)

                    HStack(spacing: 6) {
                        CNMiniHorseIcon(color: p.color, size: compact ? 16 : 20)
                        Text(p.name)
                            .font(.system(size: compact ? 10.5 : 12, weight: isTurn ? .black : .semibold))
                            .foregroundStyle(isTurn ? FolkTheme.brightGold : FolkTheme.parchment)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        if kicks > 0 {
                            Text("⚡\(kicks)")
                                .font(.system(size: compact ? 9.5 : 11, weight: .bold))
                                .foregroundStyle(Color.orange)
                        }
                        Text("\(done)/4")
                            .font(.system(size: compact ? 10.5 : 12, weight: .heavy, design: .monospaced))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(p.color.primaryColor.opacity(0.75)))
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, compact ? 3 : 4.5)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(isTurn ? p.color.primaryColor.opacity(0.32) : Color.white.opacity(0.04))
                    )
                }
            }
            .padding(compact ? 8 : 11)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(FolkTheme.darkWood.opacity(0.84))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(FolkTheme.warmGold.opacity(0.4), lineWidth: 1))
            )

            Spacer(minLength: 0)
        }
        .frame(width: width, height: height, alignment: .top)
    }

    private var nonInteractivePhaseLabel: String {
        switch viewModel.phase {
        case .rollingDice:
            return "Đang lắc xúc xắc..."
        case .animatingMove:
            return "Quân ngựa đang phi nước đại..."
        case .choosingPiece:
            return "\(viewModel.currentPlayer.name) đang chọn ngựa..."
        case .waitingForRoll:
            return "Lượt \(viewModel.currentPlayer.name) chuẩn bị tung..."
        default:
            return "Sẵn sàng"
        }
    }

    private func moveIcon(for move: CNMove) -> String {
        if move.kickedPiece != nil { return "bolt.fill" }
        switch move.kind {
        case .deploy: return "flag.fill"
        case .enterHome, .climbHome: return "crown.fill"
        case .advanceTrack: return "arrow.forward.circle.fill"
        }
    }

    private func moveLabel(for move: CNMove) -> String {
        let horseNum = move.horseIndex + 1
        if let kicked = move.kickedPiece {
            if case .deploy = move.kind {
                return "Ngựa #\(horseNum): Xuất chuồng & ĐÁ \(kicked.color.shortName)!"
            }
            return "Ngựa #\(horseNum): ĐÁ ngựa \(kicked.color.shortName)!"
        }
        switch move.kind {
        case .deploy:
            return "Ngựa #\(horseNum): Xuất chuồng"
        case let .enterHome(toStep):
            return "Ngựa #\(horseNum): Vào chuồng bậc \(toStep)"
        case let .climbHome(fromStep, toStep):
            return "Ngựa #\(horseNum): Lên bậc \(fromStep) → \(toStep)"
        case let .advanceTrack(_, toProgress):
            if toProgress == 55 {
                return "Ngựa #\(horseNum): Tới cửa chuồng!"
            }
            return "Ngựa #\(horseNum): Đi \(move.diceValue) bước"
        }
    }
}
