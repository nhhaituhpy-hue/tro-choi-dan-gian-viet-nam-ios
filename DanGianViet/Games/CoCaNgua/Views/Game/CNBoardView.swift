import SwiftUI

/// Bàn cờ Cá Ngựa 15×15 phong cách sân đình xưa (gỗ gụ chạm khắc, giấy dó trầm ấm,
/// sắc tố sơn mài Đông Hồ: Son Ta, Hoàng Thổ, Lục Bích, Lam Chàm — đồng bộ 100% với Ô Ăn Quan, Bầu Cua & Tiến Lên).
struct CNBoardView: View {
    @ObservedObject var viewModel: CNViewModel
    let boardSize: CGFloat

    @State private var targetPulse = false

    var body: some View {
        let frameInset: CGFloat = max(9, boardSize * 0.028)
        let innerSize = max(180, boardSize - frameInset * 2)
        let cell = innerSize / CGFloat(CNBoardGeometry.gridSize)
        let outerRadius = max(12, boardSize * 0.036)
        let innerRadius = max(7, boardSize * 0.020)

        ZStack {
            // Khung bàn gỗ gụ sơn mài có vân gỗ tự nhiên + đinh đồng cổ 4 góc
            ZStack {
                RoundedRectangle(cornerRadius: outerRadius, style: .continuous)
                    .fill(FolkTheme.woodButtonGradient)

                Image("wood_texture")
                    .resizable()
                    .scaledToFill()
                    .frame(width: boardSize, height: boardSize)
                    .opacity(0.32)
                    .blendMode(.overlay)
                    .clipShape(RoundedRectangle(cornerRadius: outerRadius, style: .continuous))
                    .allowsHitTesting(false)

                RoundedRectangle(cornerRadius: outerRadius, style: .continuous)
                    .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2.8)

                // Đường chỉ son mảnh bọc quanh mặt bàn
                RoundedRectangle(cornerRadius: max(9, outerRadius - 4), style: .continuous)
                    .strokeBorder(FolkTheme.lacquerRed.opacity(0.65), lineWidth: 1.0)
                    .padding(4)
            }
            .shadow(color: Color.black.opacity(0.6), radius: 14, y: 7)

            // Mặt bàn cờ 15×15 nền giấy dó cổ & hoa văn dân gian
            ZStack(alignment: .topLeading) {
                // Nền giấy dó cổ ấm áp (có vân giấy/gỗ cực nhẹ)
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(red: 0.94, green: 0.87, blue: 0.73),
                            Color(red: 0.89, green: 0.80, blue: 0.64)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Image("wood_texture")
                        .resizable()
                        .scaledToFill()
                        .frame(width: innerSize, height: innerSize)
                        .opacity(0.08)
                        .allowsHitTesting(false)
                }

                // 1. 56 ô đường vòng ngoài (viền mực nâu cổ, ô xuất quân đóng dấu triện sao vàng)
                ForEach(0..<CNBoardGeometry.outerTrackCoords.count, id: \.self) { idx in
                    let coord = CNBoardGeometry.outerTrackCoords[idx]
                    trackCellView(trackIndex: idx, cell: cell)
                        .position(
                            x: (CGFloat(coord.col) + 0.5) * cell,
                            y: (CGFloat(coord.row) + 0.5) * cell
                        )
                }

                // 2. 4 cầu thang chuồng sơn mài đánh số thư pháp 1 → 6
                ForEach(CNPlayerColor.allCases) { color in
                    ForEach(1...6, id: \.self) { step in
                        let coord = CNBoardGeometry.homeStepCoord(for: color, step: step)
                        homeStairCellView(color: color, step: step, cell: cell)
                            .position(
                                x: (CGFloat(coord.col) + 0.5) * cell,
                                y: (CGFloat(coord.row) + 0.5) * cell
                            )
                    }
                }

                // 3. Ô trung tâm (7,7) — Huy hiệu Đình Làng & Hoa Sen Thếp Vàng
                centerMedallionView(cell: cell)
                    .position(x: 7.5 * cell, y: 7.5 * cell)

                // 4. 4 Chuồng xuất phát phong cách trại ngựa sơn mài cổ ở 4 góc
                ForEach(CNPlayerColor.allCases) { color in
                    stableCornerView(color: color, cell: cell)
                }

                // 5. Vòng sáng gợi ý ô đích hợp lệ (chạm thẳng vào ô đích cũng đi được!)
                if viewModel.isHumanTurnToChoose {
                    ForEach(viewModel.validMoves) { move in
                        let pt = CNBoardGeometry.boardUnitPoint(
                            color: move.color,
                            horseIndex: move.horseIndex,
                            position: move.toPosition
                        )
                        Button {
                            viewModel.humanSelectMove(move)
                        } label: {
                            ZStack {
                                Circle()
                                    .fill((move.kickedPiece != nil ? FolkTheme.lacquerRed : FolkTheme.warmGold).opacity(0.32))
                                    .frame(width: cell * 0.94, height: cell * 0.94)
                                Circle()
                                    .strokeBorder(
                                        move.kickedPiece != nil ? FolkTheme.emberRed : FolkTheme.brightGold,
                                        style: StrokeStyle(lineWidth: 2.2, dash: [4, 2.5])
                                    )
                                    .frame(width: cell * 0.92, height: cell * 0.92)
                                    .scaleEffect(targetPulse ? 1.12 : 0.92)
                                if move.kickedPiece != nil {
                                    Image(systemName: "bolt.fill")
                                        .font(.system(size: max(8, cell * 0.34), weight: .black))
                                        .foregroundStyle(FolkTheme.brightGold)
                                }
                            }
                            .frame(width: cell * 1.15, height: cell * 1.15)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .position(x: pt.x * cell, y: pt.y * cell)
                        .zIndex(15)
                    }
                }

                // 6. Toàn bộ quân Cá Ngựa gỗ chạm khắc (gắn số 1, 2, 3, 4 rõ nét trên đầu mỗi con!)
                ForEach(viewModel.boardState.pieces) { piece in
                    let displayPos = viewModel.currentDisplayPosition(for: piece)
                    let pt = CNBoardGeometry.boardUnitPoint(
                        color: piece.color,
                        horseIndex: piece.horseIndex,
                        position: displayPos
                    )
                    let isSelectable = viewModel.validMove(for: piece.id) != nil
                    let isHopping = viewModel.hoppingPieceId == piece.id
                    let isHighlighted = viewModel.highlightedPieceId == piece.id

                    Button {
                        if isSelectable {
                            viewModel.humanSelectPiece(pieceId: piece.id)
                        }
                    } label: {
                        CNPieceView(
                            color: piece.color,
                            horseNumber: piece.horseIndex + 1,
                            size: cell * 0.92,
                            isSelectable: isSelectable,
                            isHopping: isHopping,
                            isHighlighted: isHighlighted
                        )
                        .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .allowsHitTesting(isSelectable)
                    .position(x: pt.x * cell, y: pt.y * cell)
                    .zIndex(isHopping ? 45 : (isSelectable ? 35 : (isHighlighted ? 28 : 20)))
                }

                // 7. Hiệu ứng bùng sáng tại điểm Đá Ngựa / Về Chuồng
                if let burst = viewModel.activeBurst {
                    VStack(spacing: 2) {
                        Text(burst.label)
                            .font(.system(size: max(10, cell * 0.44), weight: .black, design: .serif))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3.5)
                            .background(
                                Capsule()
                                    .fill(burst.color.opacity(0.96))
                                    .overlay(Capsule().strokeBorder(FolkTheme.brightGold, lineWidth: 1.4))
                            )
                            .shadow(color: Color.black.opacity(0.6), radius: 5, y: 2)
                    }
                    .position(
                        x: min(innerSize - 46, max(46, burst.unitX * cell)),
                        y: max(22, burst.unitY * cell - cell * 0.95)
                    )
                    .transition(.scale.combined(with: .opacity))
                    .zIndex(55)
                    .allowsHitTesting(false)
                }

                // 8. Khung Sắc Phong "Bắt Đầu Ván" ngay giữa bàn khi mới vào trận
                if viewModel.phase == .readyToStart {
                    ZStack {
                        Color.black.opacity(0.42)
                            .clipShape(RoundedRectangle(cornerRadius: innerRadius, style: .continuous))

                        VStack(spacing: 12) {
                            HStack(spacing: 7) {
                                ForEach(viewModel.boardState.players) { p in
                                    CNMiniHorseIcon(color: p.color, size: max(24, cell * 1.05))
                                }
                            }

                            Text("Cờ Cá Ngựa")
                                .font(.system(size: max(21, boardSize * 0.058), weight: .black, design: .serif))
                                .foregroundStyle(FolkTheme.lacquerRed)

                            Text("Đổ 1 hoặc 6 xuất chuồng & thêm lượt • Đá ngựa về chuồng")
                                .font(.system(size: max(10.5, boardSize * 0.025), weight: .semibold))
                                .foregroundStyle(FolkTheme.subtleInk)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 10)

                            Button {
                                viewModel.startMatch()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "play.fill")
                                    Text("BẮT ĐẦU VÁN")
                                        .font(.system(size: max(14, boardSize * 0.036), weight: .black, design: .serif))
                                }
                                .foregroundStyle(FolkTheme.brightGold)
                                .padding(.horizontal, 26)
                                .padding(.vertical, 11)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                        }
                        .padding(.horizontal, 22)
                        .padding(.vertical, 18)
                        .frame(maxWidth: innerSize * 0.78)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(FolkTheme.parchmentGradient)
                                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2.8))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(FolkTheme.lacquerRed.opacity(0.35), lineWidth: 1.1).padding(5))
                                .shadow(color: Color.black.opacity(0.55), radius: 18, y: 8)
                        )
                    }
                    .frame(width: innerSize, height: innerSize)
                    .zIndex(60)
                }
            }
            .frame(width: innerSize, height: innerSize)
            .clipShape(RoundedRectangle(cornerRadius: innerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: innerRadius, style: .continuous)
                    .strokeBorder(FolkTheme.darkWood.opacity(0.85), lineWidth: 1.6)
            )
        }
        .frame(width: boardSize, height: boardSize)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.72).repeatForever(autoreverses: true)) {
                targetPulse = true
            }
        }
    }

    // MARK: - Sub-Cells (Phong cách dân gian trầm ấm)

    private func trackCellView(trackIndex: Int, cell: CGFloat) -> some View {
        let spawnOwner = CNPlayerColor.allCases.first { $0.startTrackIndex == trackIndex }
        let gateOwner = CNPlayerColor.allCases.first { $0.homeGateTrackIndex == trackIndex }

        let fillColor: Color = {
            if let s = spawnOwner { return s.primaryColor.opacity(0.92) }
            if let g = gateOwner { return g.lightTint }
            return trackIndex.isMultiple(of: 2)
                ? Color(red: 0.94, green: 0.88, blue: 0.75)
                : Color(red: 0.89, green: 0.81, blue: 0.66)
        }()

        return ZStack {
            Rectangle()
                .fill(fillColor)
                .overlay(
                    Rectangle()
                        .strokeBorder(FolkTheme.inkBrown.opacity(0.36), lineWidth: 0.8)
                )

            if spawnOwner != nil {
                // Dấu ấn xuất quân hình hoa thị / sao vàng cổ
                Circle()
                    .strokeBorder(FolkTheme.brightGold.opacity(0.65), lineWidth: 0.9)
                    .frame(width: cell * 0.72, height: cell * 0.72)
                Image(systemName: "star.fill")
                    .font(.system(size: max(6.5, cell * 0.34), weight: .bold))
                    .foregroundStyle(FolkTheme.brightGold)
            } else if let g = gateOwner {
                Image(systemName: gateArrowSymbol(for: g))
                    .font(.system(size: max(7, cell * 0.38), weight: .black))
                    .foregroundStyle(g.deepColor)
            } else {
                // Họa tiết đồng tiền cổ tinh tế ở tâm ô
                Circle()
                    .strokeBorder(FolkTheme.inkBrown.opacity(0.16), lineWidth: 0.7)
                    .frame(width: cell * 0.32, height: cell * 0.32)
            }
        }
        .frame(width: cell, height: cell)
    }

    private func homeStairCellView(color: CNPlayerColor, step: Int, cell: CGFloat) -> some View {
        let isWinningSlot = step >= 3
        return ZStack {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            color.primaryColor.opacity(isWinningSlot ? 0.94 : 0.74),
                            color.deepColor.opacity(isWinningSlot ? 0.96 : 0.80)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    Rectangle()
                        .strokeBorder(
                            isWinningSlot ? FolkTheme.brightGold.opacity(0.85) : FolkTheme.parchment.opacity(0.55),
                            lineWidth: isWinningSlot ? 1.25 : 0.8
                        )
                )

            Text("\(step)")
                .font(.system(size: max(8, cell * 0.46), weight: .black, design: .serif))
                .foregroundStyle(isWinningSlot ? FolkTheme.brightGold : FolkTheme.parchment)
                .shadow(color: Color.black.opacity(0.55), radius: 1, y: 0.5)
        }
        .frame(width: cell, height: cell)
    }

    private func centerMedallionView(cell: CGFloat) -> some View {
        ZStack {
            Rectangle()
                .fill(
                    RadialGradient(
                        colors: [FolkTheme.lacquerRed, FolkTheme.darkWood],
                        center: .center,
                        startRadius: 1,
                        endRadius: cell * 0.7
                    )
                )
                .overlay(Rectangle().strokeBorder(FolkTheme.brightGold, lineWidth: 1.5))

            Image(systemName: "crown.fill")
                .font(.system(size: max(9, cell * 0.52), weight: .black))
                .foregroundStyle(FolkTheme.brightGold)
                .shadow(color: Color.black.opacity(0.6), radius: 2, y: 1)
        }
        .frame(width: cell, height: cell)
    }

    @ViewBuilder
    private func stableCornerView(color: CNPlayerColor, cell: CGFloat) -> some View {
        let originCol: CGFloat = (color == .red || color == .yellow) ? 0 : 9
        let originRow: CGFloat = (color == .yellow || color == .green) ? 0 : 9
        let boxSize = cell * 6.0

        let playerInfo = viewModel.boardState.players.first { $0.color == color }
        let isParticipating = playerInfo != nil
        let isActiveTurn = isParticipating && viewModel.phase != .readyToStart && !viewModel.boardState.isGameOver && viewModel.currentPlayer.color == color
        let finishedCount = isParticipating ? viewModel.boardState.finishedCount(for: color, rules: viewModel.rules) : 0

        ZStack {
            // Khung trại ngựa gỗ sơn mài trầm ấm có vân gỗ nhẹ
            ZStack {
                RoundedRectangle(cornerRadius: max(6, cell * 0.28), style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                color.primaryColor.opacity(isParticipating ? 0.94 : 0.36),
                                color.deepColor.opacity(isParticipating ? 0.98 : 0.44)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Image("wood_texture")
                    .resizable()
                    .scaledToFill()
                    .frame(width: boxSize - 3, height: boxSize - 3)
                    .opacity(isParticipating ? 0.16 : 0.08)
                    .blendMode(.overlay)
                    .clipShape(RoundedRectangle(cornerRadius: max(6, cell * 0.28), style: .continuous))
                    .allowsHitTesting(false)

                RoundedRectangle(cornerRadius: max(6, cell * 0.28), style: .continuous)
                    .strokeBorder(
                        isActiveTurn ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(isParticipating ? 0.78 : 0.38),
                        lineWidth: isActiveTurn ? 3.2 : 1.5
                    )
            }
            .shadow(color: isActiveTurn ? FolkTheme.brightGold.opacity(0.62) : .clear, radius: 8)

            // Sân trong màu giấy dó cổ có viền kẻ đôi truyền thống
            RoundedRectangle(cornerRadius: max(5, cell * 0.22), style: .continuous)
                .fill(FolkTheme.parchmentGradient)
                .opacity(isParticipating ? 0.95 : 0.45)
                .overlay(
                    RoundedRectangle(cornerRadius: max(5, cell * 0.22), style: .continuous)
                        .strokeBorder(color.deepColor.opacity(isParticipating ? 0.45 : 0.2), lineWidth: 1.0)
                )
                .padding(.top, cell * 1.15)
                .padding(.horizontal, cell * 0.46)
                .padding(.bottom, cell * 0.44)

            // Biển tên & tiến độ về chuồng (0/4) ở đỉnh trại ngựa
            VStack(spacing: 0) {
                HStack(spacing: 3) {
                    if let p = playerInfo {
                        if isActiveTurn {
                            Circle()
                                .fill(FolkTheme.brightGold)
                                .frame(width: max(5, cell * 0.22), height: max(5, cell * 0.22))
                        }
                        Text(p.name)
                            .font(.system(size: max(8.5, cell * 0.38), weight: .black, design: .serif))
                            .foregroundStyle(isActiveTurn ? FolkTheme.brightGold : FolkTheme.parchment)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                        Spacer(minLength: 2)
                        Text("\(finishedCount)/4")
                            .font(.system(size: max(8, cell * 0.34), weight: .heavy, design: .monospaced))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 4.5)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(Color.black.opacity(0.36)))
                    } else {
                        Text(color.displayName)
                            .font(.system(size: max(8.5, cell * 0.35), weight: .bold, design: .serif))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.55))
                    }
                }
                .padding(.horizontal, cell * 0.45)
                .padding(.top, cell * 0.25)

                Spacer()
            }

            // 4 bệ gỗ tròn khắc mờ số 1, 2, 3, 4 trong chuồng
            ForEach(0..<4, id: \.self) { slotIdx in
                let absPt = CNBoardGeometry.stableSlotPoint(for: color, horseIndex: slotIdx)
                let relX = (absPt.x - originCol) * cell
                let relY = (absPt.y - originRow) * cell
                ZStack {
                    Circle()
                        .fill(color.lightTint.opacity(isParticipating ? 0.65 : 0.25))
                        .overlay(
                            Circle()
                                .strokeBorder(color.deepColor.opacity(isParticipating ? 0.52 : 0.22), lineWidth: 1.2)
                        )
                    Text("\(slotIdx + 1)")
                        .font(.system(size: max(7, cell * 0.34), weight: .bold, design: .serif))
                        .foregroundStyle(color.deepColor.opacity(isParticipating ? 0.45 : 0.22))
                }
                .frame(width: cell * 1.12, height: cell * 1.12)
                .position(x: relX, y: relY)
            }
        }
        .frame(width: boxSize - 3, height: boxSize - 3)
        .position(x: (originCol + 3.0) * cell, y: (originRow + 3.0) * cell)
    }

    private func gateArrowSymbol(for color: CNPlayerColor) -> String {
        switch color {
        case .red: return "arrow.up"
        case .yellow: return "arrow.right"
        case .green: return "arrow.down"
        case .blue: return "arrow.left"
        }
    }
}
