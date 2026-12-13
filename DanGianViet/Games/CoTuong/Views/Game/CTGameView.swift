import SwiftUI

/// Màn hình bàn đấu Cờ Tướng sân đình xưa (tối ưu màn hình ngang iPad & iPhone).
struct CTGameView: View {
    @StateObject private var viewModel: CTViewModel
    @ObservedObject var settings: CTSettingsStore
    let onExitToMenu: () -> Void

    @State private var showRules = false
    @State private var showSettings = false
    @State private var showExitConfirm = false
    @State private var showRestartConfirm = false
    @State private var showResignConfirm = false

    init(mode: CTGameMode, settings: CTSettingsStore, onExitToMenu: @escaping () -> Void) {
        self._viewModel = StateObject(wrappedValue: CTViewModel(mode: mode, settings: settings))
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
            let spacing: CGFloat = isCompactH ? 12 : 22
            let panelMinW: CGFloat = isCompactH ? 225 : 295

            // Tỷ lệ bàn Cờ Tướng chuẩn 9.2 : 10.2 (~0.902)
            let aspect: CGFloat = 9.2 / 10.2
            let maxBoardWBySpace = max(180, availW - panelMinW - spacing)
            let boardH = min(availH, maxBoardWBySpace / aspect)
            let boardW = boardH * aspect
            let panelW = max(panelMinW, min(365, availW - boardW - spacing))

            ZStack {
                VStack(spacing: isCompactH ? 6 : 10) {
                    topBar(compact: isCompactH)
                        .frame(height: topBarH)

                    HStack(alignment: .center, spacing: spacing) {
                        Spacer(minLength: 0)

                        CTBoardView(
                            viewModel: viewModel,
                            scriptStyle: settings.pieceScriptStyle,
                            boardWidth: boardW,
                            boardHeight: boardH
                        )

                        controlPanel(width: panelW, height: boardH, compact: isCompactH)

                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .padding(.horizontal, padH)
                .padding(.vertical, padV)

                // Banner Chiếu Tướng / Gợi Ý nổi bật
                if let alert = viewModel.bannerAlert {
                    VStack {
                        HStack(spacing: 10) {
                            Image(systemName: alert.isDanger ? "exclamationmark.triangle.fill" : "lightbulb.fill")
                                .font(.system(size: isCompactH ? 15 : 19, weight: .bold))
                                .foregroundStyle(FolkTheme.brightGold)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(alert.title)
                                    .font(.system(size: isCompactH ? 14 : 18, weight: .black, design: .serif))
                                    .foregroundStyle(FolkTheme.brightGold)
                                Text(alert.subtitle)
                                    .font(.system(size: isCompactH ? 10.5 : 12.5, weight: .semibold))
                                    .foregroundStyle(FolkTheme.parchment)
                            }
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, isCompactH ? 8 : 11)
                        .background(
                            Capsule()
                                .fill(alert.isDanger ? FolkTheme.lacquerRed.opacity(0.96) : FolkTheme.darkWood.opacity(0.96))
                                .overlay(Capsule().strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2))
                                .shadow(color: Color.black.opacity(0.55), radius: 12, y: 5)
                        )
                        .padding(.top, topBarH + 10)
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
                }

                // Bảng tổng kết cuối ván
                if let outcome = viewModel.boardState.outcome {
                    CTGameOverView(
                        outcome: outcome,
                        mode: viewModel.mode,
                        moveCount: viewModel.boardState.moveCount,
                        onPlayAgain: { viewModel.restartMatch() },
                        onExitToMenu: {
                            viewModel.stopAllActivity()
                            onExitToMenu()
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }

                // Hộp thoại xác nhận thoát về sảnh
                if showExitConfirm {
                    FolkConfirmDialog(
                        icon: "arrow.uturn.backward.circle.fill",
                        title: "Rời Bàn Cờ Tướng?",
                        message: "Ván cờ hiện tại đang diễn ra. Bạn có chắc muốn quay về sảnh Cờ Tướng không?",
                        cancelTitle: "Đánh tiếp",
                        confirmTitle: "Về sảnh",
                        onCancel: { showExitConfirm = false },
                        onConfirm: {
                            showExitConfirm = false
                            viewModel.stopAllActivity()
                            onExitToMenu()
                        }
                    )
                }

                // Hộp thoại xác nhận chơi lại
                if showRestartConfirm {
                    FolkConfirmDialog(
                        icon: "arrow.counterclockwise.circle.fill",
                        title: "Xếp Lại Ván Mới?",
                        message: "Bàn cờ sẽ được xếp lại 32 quân như lúc khai cuộc.",
                        cancelTitle: "Để sau",
                        confirmTitle: "Ván mới",
                        onCancel: { showRestartConfirm = false },
                        onConfirm: {
                            showRestartConfirm = false
                            viewModel.restartMatch()
                        }
                    )
                }

                // Hộp thoại xác nhận xin thua
                if showResignConfirm {
                    FolkConfirmDialog(
                        icon: "flag.fill",
                        title: "Xác Nhận Nhận Thua?",
                        message: "Bạn muốn dừng ván cờ hiện tại và nhận thua?",
                        cancelTitle: "Đánh tiếp",
                        confirmTitle: "Nhận thua",
                        onCancel: { showResignConfirm = false },
                        onConfirm: {
                            showResignConfirm = false
                            viewModel.resignCurrentTurn()
                        }
                    )
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background {
            ZStack {
                Image("ct_bg_courtyard")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.32), Color.black.opacity(0.18), Color.black.opacity(0.45)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipped()
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showRules) { CTRulesView() }
        .sheet(isPresented: $showSettings) { CTSettingsView(settings: settings) }
        .onDisappear { viewModel.stopAllActivity() }
        .statusBarHidden(true)
    }

    // MARK: - Top Bar

    private func topBar(compact: Bool) -> some View {
        HStack(spacing: 8) {
            Button {
                CTSoundManager.shared.play(.uiTap, volume: 0.5)
                if !viewModel.hasStarted || viewModel.boardState.isGameOver {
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
                CTMiniPieceView(side: viewModel.boardState.currentTurn, type: .general, size: compact ? 18 : 22, scriptStyle: settings.pieceScriptStyle)
                Text(viewModel.mode.displayTitle)
                    .font(.system(size: compact ? 11.5 : 14, weight: .black, design: .serif))
                    .foregroundStyle(FolkTheme.brightGold)
                    .lineLimit(1)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(FolkTheme.darkWood.opacity(0.86))
                    .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.6), lineWidth: 1))
            )

            Spacer(minLength: 6)

            // Nút chuyển nhanh kiểu chữ Hán ↔ Việt ngay trên bàn!
            Button {
                CTSoundManager.shared.play(.uiTap, volume: 0.5)
                let all = CTPieceScriptStyle.allCases
                if let idx = all.firstIndex(of: settings.pieceScriptStyle) {
                    settings.pieceScriptStyle = all[(idx + 1) % all.count]
                }
            } label: {
                Text(shortScriptButtonLabel)
                    .font(.system(size: compact ? 11 : 12.5, weight: .bold, design: .serif))
                    .foregroundStyle(FolkTheme.brightGold)
                    .padding(.horizontal, compact ? 9 : 11)
                    .frame(minHeight: compact ? 32 : 36)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
            .accessibilityLabel("Đổi kiểu chữ Hán hoặc Việt trên quân cờ")

            Button {
                settings.musicEnabled.toggle()
                CTSoundManager.shared.play(.uiTap, volume: 0.5)
            } label: {
                Image(systemName: settings.musicEnabled ? "music.note" : "speaker.slash.fill")
                    .font(.system(size: compact ? 12 : 14, weight: .bold))
                    .foregroundStyle(settings.musicEnabled ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.5))
                    .frame(width: compact ? 32 : 36, height: compact ? 32 : 36)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

            Button {
                CTSoundManager.shared.play(.uiTap, volume: 0.5)
                showRules = true
            } label: {
                Image(systemName: "book.fill")
                    .font(.system(size: compact ? 12 : 14, weight: .bold))
                    .foregroundStyle(FolkTheme.parchment)
                    .frame(width: compact ? 32 : 36, height: compact ? 32 : 36)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

            Button {
                CTSoundManager.shared.play(.uiTap, volume: 0.5)
                showSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: compact ? 12 : 14, weight: .bold))
                    .foregroundStyle(FolkTheme.parchment)
                    .frame(width: compact ? 32 : 36, height: compact ? 32 : 36)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

            Button {
                CTSoundManager.shared.play(.uiTap, volume: 0.5)
                if !viewModel.hasStarted {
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
        }
    }

    private var shortScriptButtonLabel: String {
        switch settings.pieceScriptStyle {
        case .traditionalHan: return "Hán"
        case .hanWithVietnameseSub: return "Hán+Việt"
        case .pureVietnamese: return "Việt"
        }
    }

    // MARK: - Right Control Console

    private func controlPanel(width: CGFloat, height: CGFloat, compact: Bool) -> some View {
        VStack(spacing: compact ? 7 : 11) {
            // 1. Thẻ Quân Đen (Phía trên)
            sideInfoCard(
                side: .black,
                title: viewModel.mode.isVsAI ? "Máy (\(viewModel.mode.aiDifficulty.displayName))" : "Người Chơi 2 (Đen)",
                remainingSeconds: viewModel.blackRemainingSeconds,
                captured: viewModel.boardState.capturedByBlack,
                isActiveTurn: viewModel.hasStarted && !viewModel.boardState.isGameOver && viewModel.boardState.currentTurn == .black,
                isChecked: viewModel.checkedSide == .black,
                compact: compact
            )

            // 2. Thanh Trạng Thái Lượt & Các Nút Thao Tác (Đi Lại • Gợi Ý • Nhận Thua)
            VStack(spacing: compact ? 7 : 10) {
                HStack(spacing: 7) {
                    Image(systemName: viewModel.checkedSide != nil ? "exclamationmark.triangle.fill" : "crown.fill")
                        .font(.system(size: compact ? 12 : 14, weight: .bold))
                        .foregroundStyle(viewModel.checkedSide != nil ? FolkTheme.emberRed : FolkTheme.brightGold)
                    Text(viewModel.isAIThinking ? "Máy đang suy tính nước cờ..." : viewModel.currentTurnLabel)
                        .font(.system(size: compact ? 11.5 : 13.5, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Spacer()
                    Text("Nước \(viewModel.boardState.moveCount)")
                        .font(.system(size: compact ? 10 : 11.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.78))
                }

                if !viewModel.hasStarted {
                    Button {
                        viewModel.startMatch()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.fill")
                            Text("BẮT ĐẦU VÁN")
                                .font(.system(size: compact ? 12.5 : 14.5, weight: .black, design: .serif))
                        }
                        .foregroundStyle(FolkTheme.brightGold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, compact ? 8 : 10)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                } else {
                    HStack(spacing: 7) {
                        Button {
                            viewModel.undoLastTurn()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.uturn.backward")
                                Text("Đi lại")
                            }
                            .font(.system(size: compact ? 11 : 12.5, weight: .bold))
                            .foregroundStyle(viewModel.canUndo ? FolkTheme.parchment : FolkTheme.parchment.opacity(0.38))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, compact ? 7 : 9)
                        }
                        .disabled(!viewModel.canUndo)
                        .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                        Button {
                            viewModel.requestHint()
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "lightbulb.fill")
                                Text("Gợi ý")
                            }
                            .font(.system(size: compact ? 11 : 12.5, weight: .bold))
                            .foregroundStyle(viewModel.isHumanInteractable ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.38))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, compact ? 7 : 9)
                        }
                        .disabled(!viewModel.isHumanInteractable)
                        .buttonStyle(FolkActionButtonStyle(variant: .jadeAccent))

                        Button {
                            CTSoundManager.shared.play(.uiTap, volume: 0.5)
                            showResignConfirm = true
                        } label: {
                            Image(systemName: "flag.fill")
                                .font(.system(size: compact ? 11 : 13, weight: .bold))
                                .foregroundStyle(viewModel.boardState.isGameOver ? FolkTheme.parchment.opacity(0.35) : FolkTheme.parchment)
                                .frame(width: compact ? 36 : 42)
                                .padding(.vertical, compact ? 7 : 9)
                        }
                        .disabled(viewModel.boardState.isGameOver)
                        .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))
                        .accessibilityLabel("Nhận thua")
                    }
                }
            }
            .padding(compact ? 9 : 13)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(FolkTheme.darkWood.opacity(0.90))
                    .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).strokeBorder(FolkTheme.warmGold.opacity(0.58), lineWidth: 1.4))
            )

            // 3. Kỳ Phổ (Lịch sử nước đi kiểu Việt Nam)
            VStack(alignment: .leading, spacing: compact ? 4 : 6) {
                HStack {
                    Text("KỲ PHỔ VÁN ĐẤU")
                        .font(.system(size: compact ? 9 : 10.5, weight: .bold))
                        .tracking(1.1)
                        .foregroundStyle(FolkTheme.warmGold)
                    Spacer()
                    if let last = viewModel.boardState.lastMove {
                        Text(last.vietnameseNotation)
                            .font(.system(size: compact ? 10 : 11.5, weight: .bold, design: .serif))
                            .foregroundStyle(FolkTheme.brightGold)
                    }
                }

                if viewModel.moveNotations.isEmpty {
                    Text("Chưa có nước đi nào — Quân Đỏ khai cuộc trước.")
                        .font(.system(size: compact ? 10.5 : 12))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.65))
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                } else {
                    ScrollViewReader { proxy in
                        ScrollView(.vertical, showsIndicators: false) {
                            LazyVStack(alignment: .leading, spacing: 4) {
                                ForEach(Array(viewModel.moveNotations.enumerated()), id: \.offset) { idx, line in
                                    Text(line)
                                        .font(.system(size: compact ? 10.5 : 12, weight: idx == viewModel.moveNotations.count - 1 ? .bold : .regular, design: .serif))
                                        .foregroundStyle(idx == viewModel.moveNotations.count - 1 ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.86))
                                        .id(idx)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .onChange(of: viewModel.moveNotations.count) { count in
                            if count > 0 {
                                withAnimation(.easeOut(duration: 0.18)) {
                                    proxy.scrollTo(count - 1, anchor: .bottom)
                                }
                            }
                        }
                    }
                }
            }
            .padding(compact ? 8 : 11)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(FolkTheme.darkWood.opacity(0.84))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(FolkTheme.warmGold.opacity(0.4), lineWidth: 1))
            )

            // 4. Thẻ Quân Đỏ (Phía dưới - Bạn)
            sideInfoCard(
                side: .red,
                title: viewModel.mode.isVsAI ? "Bạn (Quân Đỏ)" : "Người Chơi 1 (Đỏ)",
                remainingSeconds: viewModel.redRemainingSeconds,
                captured: viewModel.boardState.capturedByRed,
                isActiveTurn: viewModel.hasStarted && !viewModel.boardState.isGameOver && viewModel.boardState.currentTurn == .red,
                isChecked: viewModel.checkedSide == .red,
                compact: compact
            )
        }
        .frame(width: width, height: height)
    }

    private func sideInfoCard(
        side: CTSide,
        title: String,
        remainingSeconds: Int?,
        captured: [CTPiece],
        isActiveTurn: Bool,
        isChecked: Bool,
        compact: Bool
    ) -> some View {
        let cardFill = side == .red
            ? Color(red: 0.34, green: 0.09, blue: 0.07).opacity(0.92)
            : Color(red: 0.15, green: 0.11, blue: 0.09).opacity(0.92)

        return VStack(alignment: .leading, spacing: compact ? 4 : 6) {
            HStack(spacing: 7) {
                CTMiniPieceView(side: side, type: .general, size: compact ? 22 : 28, scriptStyle: settings.pieceScriptStyle)

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: compact ? 12 : 14.5, weight: .black, design: .serif))
                        .foregroundStyle(isActiveTurn ? FolkTheme.brightGold : FolkTheme.parchment)
                        .lineLimit(1)
                    if isChecked {
                        Text("ĐANG BỊ CHIẾU!")
                            .font(.system(size: compact ? 9 : 10, weight: .black))
                            .foregroundStyle(FolkTheme.emberRed)
                    } else if isActiveTurn {
                        Text("Đang tới lượt")
                            .font(.system(size: compact ? 9 : 10.5, weight: .semibold))
                            .foregroundStyle(FolkTheme.warmGold)
                    }
                }

                Spacer(minLength: 4)

                if let sec = remainingSeconds {
                    Text(formatClock(sec))
                        .font(.system(size: compact ? 12 : 14, weight: .heavy, design: .monospaced))
                        .foregroundStyle(sec <= 60 ? FolkTheme.emberRed : FolkTheme.brightGold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.black.opacity(0.38)))
                }
            }

            if !captured.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 3) {
                        ForEach(captured) { cap in
                            CTMiniPieceView(side: cap.side, type: cap.type, size: compact ? 16 : 20, scriptStyle: settings.pieceScriptStyle)
                        }
                    }
                }
                .frame(height: compact ? 18 : 22)
            }
        }
        .padding(compact ? 8 : 11)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(cardFill)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(
                            isChecked ? FolkTheme.emberRed : (isActiveTurn ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.42)),
                            lineWidth: (isActiveTurn || isChecked) ? 2.2 : 1.1
                        )
                )
        )
    }

    private func formatClock(_ totalSeconds: Int) -> String {
        let mins = max(0, totalSeconds) / 60
        let secs = max(0, totalSeconds) % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}
