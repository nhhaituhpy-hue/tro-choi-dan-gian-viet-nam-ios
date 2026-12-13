import SwiftUI

/// Bàn Cờ Tướng 9×10 cổ điển Việt Nam: khung gỗ gụ chạm khắc vân gỗ thật, mặt bàn gỗ lát trầm ấm,
/// Cửu Cung chéo, hoa thị Pháo/Tốt chuẩn cổ điển và dòng sông Sở Hà – Hán Giới.
struct CTBoardView: View {
    @ObservedObject var viewModel: CTViewModel
    let scriptStyle: CTPieceScriptStyle
    let boardWidth: CGFloat
    let boardHeight: CGFloat

    var body: some View {
        let framePad: CGFloat = max(10, min(boardWidth, boardHeight) * 0.032)
        let innerW = max(180, boardWidth - framePad * 2)
        let innerH = max(200, boardHeight - framePad * 2)

        // Khoảng cách lưới sao cho toàn bộ 9 cột × 10 hàng và quân cờ ở biên nằm gọn trong mặt bàn
        let cellSize = min(innerW / 9.2, innerH / 10.2)
        let gridW = cellSize * 8.0
        let gridH = cellSize * 9.0
        let originX = (innerW - gridW) / 2.0
        let originY = (innerH - gridH) / 2.0
        let pieceSize = cellSize * 0.88

        let outerRadius = max(12, min(boardWidth, boardHeight) * 0.035)
        let innerRadius = max(7, outerRadius - 5)

        ZStack {
            // Khung bàn gỗ gụ sơn mài có vân gỗ tự nhiên + viền vàng đồng
            ZStack {
                RoundedRectangle(cornerRadius: outerRadius, style: .continuous)
                    .fill(FolkTheme.woodButtonGradient)

                Image("wood_texture")
                    .resizable()
                    .scaledToFill()
                    .frame(width: boardWidth, height: boardHeight)
                    .opacity(0.34)
                    .blendMode(.overlay)
                    .clipShape(RoundedRectangle(cornerRadius: outerRadius, style: .continuous))
                    .allowsHitTesting(false)

                RoundedRectangle(cornerRadius: outerRadius, style: .continuous)
                    .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2.8)

                RoundedRectangle(cornerRadius: max(8, outerRadius - 4), style: .continuous)
                    .strokeBorder(FolkTheme.lacquerRed.opacity(0.65), lineWidth: 1.0)
                    .padding(4)
            }
            .shadow(color: Color.black.opacity(0.62), radius: 14, y: 7)

            // Mặt bàn gỗ lát / giấy dó cổ 9×10
            ZStack(alignment: .topLeading) {
                // Nền mặt bàn gỗ vàng mật ong trầm ấm
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(red: 0.90, green: 0.78, blue: 0.56),
                            Color(red: 0.84, green: 0.69, blue: 0.45),
                            Color(red: 0.79, green: 0.63, blue: 0.39)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    Image("wood_texture")
                        .resizable()
                        .scaledToFill()
                        .frame(width: innerW, height: innerH)
                        .opacity(0.16)
                        .blendMode(.multiply)
                        .allowsHitTesting(false)
                }

                // 1. Vẽ toàn bộ đường kẻ lưới, Cửu Cung, hoa thị Pháo/Tốt chuẩn Cờ Tướng
                boardLinesCanvas(
                    originX: originX,
                    originY: originY,
                    cell: cellSize,
                    gridW: gridW,
                    gridH: gridH
                )
                .allowsHitTesting(false)

                // 2. Chữ "楚 河   漢 界" (Sở Hà — Hán Giới) giữa dòng sông (giữa hàng 4 và hàng 5)
                HStack {
                    Spacer()
                    Text("楚  河")
                        .font(.system(size: max(13, cellSize * 0.46), weight: .bold, design: .serif))
                        .foregroundStyle(FolkTheme.inkBrown.opacity(0.68))
                    Spacer()
                    Text("•")
                        .font(.system(size: max(10, cellSize * 0.32), weight: .bold))
                        .foregroundStyle(FolkTheme.lacquerRed.opacity(0.45))
                    Spacer()
                    Text("漢  界")
                        .font(.system(size: max(13, cellSize * 0.46), weight: .bold, design: .serif))
                        .foregroundStyle(FolkTheme.inkBrown.opacity(0.68))
                    Spacer()
                }
                .frame(width: gridW, height: cellSize)
                .position(x: originX + gridW / 2.0, y: originY + 4.5 * cellSize)
                .allowsHitTesting(false)

                // 3. Dấu vết ô xuất phát của nước vừa đi
                if let lastMove = viewModel.boardState.lastMove {
                    let fromPt = point(for: lastMove.from, originX: originX, originY: originY, cell: cellSize)
                    Circle()
                        .strokeBorder(FolkTheme.warmGold.opacity(0.9), style: StrokeStyle(lineWidth: 2, dash: [4, 3]))
                        .frame(width: pieceSize * 0.62, height: pieceSize * 0.62)
                        .position(fromPt)
                        .allowsHitTesting(false)
                }

                // 4. Đánh dấu nước Gợi Ý (nếu người chơi bấm Gợi Ý)
                if let hint = viewModel.suggestedMove {
                    let hintTo = point(for: hint.to, originX: originX, originY: originY, cell: cellSize)
                    Circle()
                        .strokeBorder(FolkTheme.brightGold, lineWidth: 2.8)
                        .background(Circle().fill(FolkTheme.brightGold.opacity(0.24)))
                        .frame(width: pieceSize * 1.04, height: pieceSize * 1.04)
                        .position(hintTo)
                        .allowsHitTesting(false)
                        .zIndex(12)
                }

                // 5. Chấm gợi ý các ô trống hợp lệ của quân đang chọn
                ForEach(viewModel.legalTargetsForSelected.filter { $0.captured == nil }, id: \.to) { move in
                    let pt = point(for: move.to, originX: originX, originY: originY, cell: cellSize)
                    ZStack {
                        Circle()
                            .fill(FolkTheme.lacquerRed.opacity(0.86))
                            .frame(width: max(8, cellSize * 0.28), height: max(8, cellSize * 0.28))
                            .overlay(Circle().strokeBorder(FolkTheme.brightGold, lineWidth: 1.3))
                            .shadow(color: Color.black.opacity(0.35), radius: 2, y: 1)
                    }
                    .position(pt)
                    .allowsHitTesting(false)
                    .zIndex(14)
                }

                // 6. Toàn bộ các quân Cờ Tướng trên bàn (keyed theo piece.id để trượt mượt khi di chuyển!)
                ForEach(activePiecesWithCoords, id: \.piece.id) { item in
                    let pt = point(for: item.coord, originX: originX, originY: originY, cell: cellSize)
                    let isSelected = (viewModel.selectedCoord == item.coord)
                    let isLastMoved = (viewModel.boardState.lastMove?.to == item.coord)
                    let isInCheck = (item.piece.type == .general && viewModel.checkedSide == item.piece.side)
                    let isCapturable = viewModel.legalTargetsForSelected.contains { $0.to == item.coord }

                    CTPieceView(
                        piece: item.piece,
                        size: pieceSize,
                        scriptStyle: scriptStyle,
                        isSelected: isSelected,
                        isLastMoved: isLastMoved,
                        isInCheck: isInCheck,
                        isCapturableTarget: isCapturable
                    )
                    .position(pt)
                    .allowsHitTesting(false)
                    .zIndex(isSelected ? 35 : (isLastMoved ? 26 : 20))
                }

                // 7. Lưới 90 vùng chạm chính xác từng giao điểm (chạm quân hoặc chạm ô đích đều nhạy 100%)
                ForEach(0..<90, id: \.self) { flatIdx in
                    let coord = CTCoord.fromFlatIndex(flatIdx)
                    let pt = point(for: coord, originX: originX, originY: originY, cell: cellSize)
                    Color.clear
                        .frame(width: cellSize * 0.98, height: cellSize * 0.98)
                        .contentShape(Rectangle())
                        .position(pt)
                        .onTapGesture {
                            viewModel.tapIntersection(coord)
                        }
                        .zIndex(40)
                }

                // 8. Thẻ Sắc Phong "BẮT ĐẦU VÁN" ngay giữa bàn khi mới vào
                if !viewModel.hasStarted {
                    ZStack {
                        Color.black.opacity(0.42)
                            .clipShape(RoundedRectangle(cornerRadius: innerRadius, style: .continuous))

                        VStack(spacing: 12) {
                            HStack(spacing: 12) {
                                CTMiniPieceView(side: .red, type: .general, size: max(30, cellSize * 0.95), scriptStyle: scriptStyle)
                                CTMiniPieceView(side: .black, type: .general, size: max(30, cellSize * 0.95), scriptStyle: scriptStyle)
                            }

                            Text("Cờ Tướng")
                                .font(.system(size: max(22, innerW * 0.07), weight: .black, design: .serif))
                                .foregroundStyle(FolkTheme.lacquerRed)

                            Text("Quân Đỏ đi trước • Luật chuẩn Việt Nam • Cấm lộ mặt Tướng")
                                .font(.system(size: max(10.5, innerW * 0.03), weight: .semibold))
                                .foregroundStyle(FolkTheme.subtleInk)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 10)

                            Button {
                                viewModel.startMatch()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "play.fill")
                                    Text("BẮT ĐẦU VÁN")
                                        .font(.system(size: max(14, innerW * 0.044), weight: .black, design: .serif))
                                }
                                .foregroundStyle(FolkTheme.brightGold)
                                .padding(.horizontal, 26)
                                .padding(.vertical, 11)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                        }
                        .padding(.horizontal, 22)
                        .padding(.vertical, 18)
                        .frame(maxWidth: innerW * 0.82)
                        .background(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(FolkTheme.parchmentGradient)
                                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2.8))
                                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(FolkTheme.lacquerRed.opacity(0.35), lineWidth: 1.1).padding(5))
                                .shadow(color: Color.black.opacity(0.58), radius: 18, y: 8)
                        )
                    }
                    .frame(width: innerW, height: innerH)
                    .zIndex(60)
                }
            }
            .frame(width: innerW, height: innerH)
            .clipShape(RoundedRectangle(cornerRadius: innerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: innerRadius, style: .continuous)
                    .strokeBorder(FolkTheme.darkWood.opacity(0.85), lineWidth: 1.6)
            )
        }
        .frame(width: boardWidth, height: boardHeight)
    }

    private var activePiecesWithCoords: [(coord: CTCoord, piece: CTPiece)] {
        var list: [(CTCoord, CTPiece)] = []
        list.reserveCapacity(32)
        for idx in 0..<90 {
            if let p = viewModel.boardState.grid[idx] {
                list.append((CTCoord.fromFlatIndex(idx), p))
            }
        }
        return list
    }

    private func point(for coord: CTCoord, originX: CGFloat, originY: CGFloat, cell: CGFloat) -> CGPoint {
        CGPoint(
            x: originX + CGFloat(coord.col) * cell,
            y: originY + CGFloat(coord.row) * cell
        )
    }

    private func boardLinesCanvas(
        originX: CGFloat,
        originY: CGFloat,
        cell: CGFloat,
        gridW: CGFloat,
        gridH: CGFloat
    ) -> some View {
        Canvas { ctx, _ in
            let ink = Color(red: 0.24, green: 0.14, blue: 0.07)
            let lineWidth: CGFloat = max(1.1, cell * 0.032)

            // Khung viền đôi ngoài cùng kiểu bàn cờ gỗ truyền thống
            let outerBorder = CGRect(x: originX - 4, y: originY - 4, width: gridW + 8, height: gridH + 8)
            ctx.stroke(Path(outerBorder), with: .color(ink.opacity(0.85)), lineWidth: lineWidth * 1.6)

            var gridPath = Path()

            // 10 đường ngang (hàng 0...9)
            for r in 0..<10 {
                let y = originY + CGFloat(r) * cell
                gridPath.move(to: CGPoint(x: originX, y: y))
                gridPath.addLine(to: CGPoint(x: originX + gridW, y: y))
            }

            // 9 đường dọc (cột 0 & 8 xuyên sông; cột 1...7 ngắt ở sông giữa hàng 4 và 5)
            for c in 0..<9 {
                let x = originX + CGFloat(c) * cell
                if c == 0 || c == 8 {
                    gridPath.move(to: CGPoint(x: x, y: originY))
                    gridPath.addLine(to: CGPoint(x: x, y: originY + gridH))
                } else {
                    gridPath.move(to: CGPoint(x: x, y: originY))
                    gridPath.addLine(to: CGPoint(x: x, y: originY + 4 * cell))
                    gridPath.move(to: CGPoint(x: x, y: originY + 5 * cell))
                    gridPath.addLine(to: CGPoint(x: x, y: originY + 9 * cell))
                }
            }

            // Đường chéo Cửu Cung trên (Đen: (3,0)-(5,2) & (5,0)-(3,2))
            gridPath.move(to: CGPoint(x: originX + 3 * cell, y: originY))
            gridPath.addLine(to: CGPoint(x: originX + 5 * cell, y: originY + 2 * cell))
            gridPath.move(to: CGPoint(x: originX + 5 * cell, y: originY))
            gridPath.addLine(to: CGPoint(x: originX + 3 * cell, y: originY + 2 * cell))

            // Đường chéo Cửu Cung dưới (Đỏ: (3,7)-(5,9) & (5,7)-(3,9))
            gridPath.move(to: CGPoint(x: originX + 3 * cell, y: originY + 7 * cell))
            gridPath.addLine(to: CGPoint(x: originX + 5 * cell, y: originY + 9 * cell))
            gridPath.move(to: CGPoint(x: originX + 5 * cell, y: originY + 7 * cell))
            gridPath.addLine(to: CGPoint(x: originX + 3 * cell, y: originY + 9 * cell))

            ctx.stroke(gridPath, with: .color(ink.opacity(0.88)), lineWidth: lineWidth)

            // Hoa thị (dấu góc) tại 4 vị trí Pháo & 10 vị trí Tốt
            let marks: [(Int, Int)] = [
                (1, 2), (7, 2), (1, 7), (7, 7),
                (0, 3), (2, 3), (4, 3), (6, 3), (8, 3),
                (0, 6), (2, 6), (4, 6), (6, 6), (8, 6)
            ]
            var markPath = Path()
            let gap = max(2.5, cell * 0.09)
            let arm = max(4.5, cell * 0.17)
            for (mc, mr) in marks {
                let cx = originX + CGFloat(mc) * cell
                let cy = originY + CGFloat(mr) * cell
                if mc > 0 {
                    // Góc trên trái & dưới trái
                    markPath.move(to: CGPoint(x: cx - gap - arm, y: cy - gap))
                    markPath.addLine(to: CGPoint(x: cx - gap, y: cy - gap))
                    markPath.addLine(to: CGPoint(x: cx - gap, y: cy - gap - arm))
                    markPath.move(to: CGPoint(x: cx - gap - arm, y: cy + gap))
                    markPath.addLine(to: CGPoint(x: cx - gap, y: cy + gap))
                    markPath.addLine(to: CGPoint(x: cx - gap, y: cy + gap + arm))
                }
                if mc < 8 {
                    // Góc trên phải & dưới phải
                    markPath.move(to: CGPoint(x: cx + gap + arm, y: cy - gap))
                    markPath.addLine(to: CGPoint(x: cx + gap, y: cy - gap))
                    markPath.addLine(to: CGPoint(x: cx + gap, y: cy - gap - arm))
                    markPath.move(to: CGPoint(x: cx + gap + arm, y: cy + gap))
                    markPath.addLine(to: CGPoint(x: cx + gap, y: cy + gap))
                    markPath.addLine(to: CGPoint(x: cx + gap, y: cy + gap + arm))
                }
            }
            ctx.stroke(markPath, with: .color(ink.opacity(0.75)), lineWidth: max(1.0, lineWidth * 0.9))
        }
    }
}
