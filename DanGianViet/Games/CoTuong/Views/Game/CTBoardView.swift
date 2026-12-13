import SwiftUI

/// Sàn đấu Cờ Tướng 9×10 chuyên nghiệp: khung gỗ gụ nạm góc đồng cổ, khắc số cột Hán/Việt,
/// Cửu Cung phủ men hổ phách, sông Sở Hà – Hán Giới viết bằng Hán Thư viết tay,
/// trượt quân 3D cực mượt + hiệu ứng ăn quân & đại ấn Chiếu Tướng hoành tráng!
struct CTBoardView: View {
    @ObservedObject var viewModel: CTViewModel
    let scriptStyle: CTPieceScriptStyle
    let boardWidth: CGFloat
    let boardHeight: CGFloat

    private let blackFileNumerals = ["一", "二", "三", "四", "五", "六", "七", "八", "九"]
    private let redFileNumerals = ["9", "8", "7", "6", "5", "4", "3", "2", "1"]

    var body: some View {
        let framePad: CGFloat = max(13, min(boardWidth, boardHeight) * 0.042)
        let innerW = max(180, boardWidth - framePad * 2)
        let innerH = max(200, boardHeight - framePad * 2)

        let cellSize = min(innerW / 9.25, innerH / 10.35)
        let gridW = cellSize * 8.0
        let gridH = cellSize * 9.0
        let originX = (innerW - gridW) / 2.0
        let originY = (innerH - gridH) / 2.0
        let pieceSize = cellSize * 0.87

        let outerRadius = max(13, min(boardWidth, boardHeight) * 0.036)
        let innerRadius = max(7, outerRadius - 5)

        ZStack {
            // 1. Khung bàn cờ gỗ gụ sơn mài nạm họa tiết đồng cổ 4 góc + khắc số lộ 1–9
            ZStack {
                RoundedRectangle(cornerRadius: outerRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.34, green: 0.17, blue: 0.08),
                                Color(red: 0.21, green: 0.10, blue: 0.04),
                                Color(red: 0.14, green: 0.06, blue: 0.02)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                Image("wood_texture")
                    .resizable()
                    .scaledToFill()
                    .frame(width: boardWidth, height: boardHeight)
                    .opacity(0.38)
                    .blendMode(.overlay)
                    .clipShape(RoundedRectangle(cornerRadius: outerRadius, style: .continuous))
                    .allowsHitTesting(false)

                RoundedRectangle(cornerRadius: outerRadius, style: .continuous)
                    .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 3.0)

                // Đường chỉ son mảnh & hoa văn đồng 4 góc kiểu bàn cờ cung đình
                RoundedRectangle(cornerRadius: max(8, outerRadius - 4), style: .continuous)
                    .strokeBorder(FolkTheme.lacquerRed.opacity(0.75), lineWidth: 1.1)
                    .padding(4)

                cornerBrassOrnaments(width: boardWidth, height: boardHeight, pad: framePad)
                    .allowsHitTesting(false)

                // Số lộ khắc chìm vàng kim trên viền gỗ trên (一..九) & dưới (9..1)
                VStack {
                    HStack(spacing: 0) {
                        ForEach(0..<9, id: \.self) { idx in
                            Text(blackFileNumerals[idx])
                                .font(CTCalligraphyFont.hanThu(size: max(8.5, framePad * 0.62)))
                                .foregroundStyle(FolkTheme.warmGold.opacity(0.88))
                                .frame(width: cellSize)
                        }
                    }
                    .frame(width: gridW + cellSize)
                    .frame(height: framePad)

                    Spacer()

                    HStack(spacing: 0) {
                        ForEach(0..<9, id: \.self) { idx in
                            Text(redFileNumerals[idx])
                                .font(.system(size: max(8, framePad * 0.54), weight: .bold, design: .serif))
                                .foregroundStyle(FolkTheme.warmGold.opacity(0.88))
                                .frame(width: cellSize)
                        }
                    }
                    .frame(width: gridW + cellSize)
                    .frame(height: framePad)
                }
                .allowsHitTesting(false)
            }
            .shadow(color: Color.black.opacity(0.68), radius: 16, y: 8)

            // 2. Mặt sàn đấu gỗ lát trầm ấm 9×10
            ZStack(alignment: .topLeading) {
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(red: 0.91, green: 0.79, blue: 0.56),
                            Color(red: 0.85, green: 0.70, blue: 0.45),
                            Color(red: 0.78, green: 0.61, blue: 0.37)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    Image("wood_texture")
                        .resizable()
                        .scaledToFill()
                        .frame(width: innerW, height: innerH)
                        .opacity(0.18)
                        .blendMode(.multiply)
                        .allowsHitTesting(false)

                    // Bóng đổ nhẹ dọc mép trong của khung gỗ (tạo chiều sâu lòng bàn cờ)
                    RoundedRectangle(cornerRadius: innerRadius, style: .continuous)
                        .stroke(Color.black.opacity(0.38), lineWidth: 5)
                        .blur(radius: 4)
                        .clipShape(RoundedRectangle(cornerRadius: innerRadius, style: .continuous))
                        .allowsHitTesting(false)
                }

                // Lưới 9×10, men hổ phách Cửu Cung, hoa văn sóng sông & hoa thị Pháo/Tốt
                boardLinesCanvas(
                    originX: originX,
                    originY: originY,
                    cell: cellSize,
                    gridW: gridW,
                    gridH: gridH
                )
                .allowsHitTesting(false)

                // Chữ Hán Thư viết tay "楚 河    漢 界" khắc chìm giữa dòng sông
                HStack {
                    Spacer()
                    engravedRiverText("楚  河", size: max(15, cellSize * 0.54))
                    Spacer()
                    Image(systemName: "seal.fill")
                        .font(.system(size: max(9, cellSize * 0.28)))
                        .foregroundStyle(FolkTheme.lacquerRed.opacity(0.45))
                    Spacer()
                    engravedRiverText("漢  界", size: max(15, cellSize * 0.54))
                    Spacer()
                }
                .frame(width: gridW, height: cellSize)
                .position(x: originX + gridW / 2.0, y: originY + 4.5 * cellSize)
                .allowsHitTesting(false)

                // Quỹ đạo mũi tên vàng thanh thoát của nước vừa đi (từ ô đi -> ô đến)
                if let lastMove = viewModel.boardState.lastMove {
                    let fromPt = point(for: lastMove.from, originX: originX, originY: originY, cell: cellSize)
                    let toPt = point(for: lastMove.to, originX: originX, originY: originY, cell: cellSize)
                    lastMoveTrailView(from: fromPt, to: toPt, pieceSize: pieceSize)
                        .allowsHitTesting(false)
                        .zIndex(10)
                }

                // Đánh dấu nước Gợi Ý (nếu người chơi bấm Gợi Ý)
                if let hint = viewModel.suggestedMove {
                    let hintTo = point(for: hint.to, originX: originX, originY: originY, cell: cellSize)
                    Circle()
                        .strokeBorder(FolkTheme.brightGold, lineWidth: 3.0)
                        .background(Circle().fill(FolkTheme.brightGold.opacity(0.26)))
                        .frame(width: pieceSize * 1.06, height: pieceSize * 1.06)
                        .position(hintTo)
                        .allowsHitTesting(false)
                        .zIndex(12)
                }

                // Chấm gợi ý ô trống hợp lệ của quân đang chọn
                ForEach(viewModel.legalTargetsForSelected.filter { $0.captured == nil }, id: \.to) { move in
                    let pt = point(for: move.to, originX: originX, originY: originY, cell: cellSize)
                    Circle()
                        .fill(FolkTheme.lacquerRed.opacity(0.9))
                        .frame(width: max(8.5, cellSize * 0.29), height: max(8.5, cellSize * 0.29))
                        .overlay(Circle().strokeBorder(FolkTheme.brightGold, lineWidth: 1.4))
                        .shadow(color: Color.black.opacity(0.4), radius: 2, y: 1)
                        .position(pt)
                        .allowsHitTesting(false)
                        .zIndex(14)
                }

                // Sóng gỗ lan tỏa khi quân hạ xuống mặt bàn
                if let ripple = viewModel.landingRipple {
                    let pt = point(for: ripple.coord, originX: originX, originY: originY, cell: cellSize)
                    CTLandingRippleView(size: pieceSize, isCapture: ripple.isCapture)
                        .id(ripple.id)
                        .position(pt)
                        .allowsHitTesting(false)
                        .zIndex(16)
                }

                // Toàn bộ các quân cờ 3D (SẮP XẾP CỐ ĐỊNH THEO `piece.id` ĐỂ SWIFTUI TRƯỢT MƯỢT 100%, KHÔNG BAO GIỜ BIẾN MẤT RỒI HIỆN LẠI!)
                ForEach(sortedActivePieces, id: \.piece.id) { item in
                    let pt = point(for: item.coord, originX: originX, originY: originY, cell: cellSize)
                    let isSelected = (viewModel.selectedCoord == item.coord)
                    let isMoving = (viewModel.movingPieceId == item.piece.id)
                    let isLastMoved = (viewModel.boardState.lastMove?.to == item.coord)
                    let isInCheck = (item.piece.type == .general && viewModel.checkedSide == item.piece.side)
                    let isCapturable = viewModel.legalTargetsForSelected.contains { $0.to == item.coord }

                    CTPieceView(
                        piece: item.piece,
                        size: pieceSize,
                        scriptStyle: scriptStyle,
                        isSelected: isSelected,
                        isMoving: isMoving,
                        isLastMoved: isLastMoved,
                        isInCheck: isInCheck,
                        isCapturableTarget: isCapturable
                    )
                    .position(pt)
                    .allowsHitTesting(false)
                    .zIndex(isMoving ? 50 : (isSelected ? 38 : (isLastMoved ? 26 : 20)))
                }

                // Hiệu ứng Ăn Quân bùng nổ tia lửa vàng son & nhãn thư pháp "ĂN XE! / ĂN PHÁO!"
                if let burst = viewModel.captureBurst {
                    let pt = point(for: burst.coord, originX: originX, originY: originY, cell: cellSize)
                    CTCaptureBurstFXView(label: burst.label, size: pieceSize)
                        .id(burst.id)
                        .position(
                            x: min(innerW - 44, max(44, pt.x)),
                            y: max(26, pt.y)
                        )
                        .allowsHitTesting(false)
                        .zIndex(54)
                }

                // Đại ấn "將軍 • CHIẾU TƯỚNG!" hoành tráng quét ngang sàn đấu khi chiếu tướng!
                if let splash = viewModel.checkSplash {
                    CTCheckSplashOverlay(isCheckmate: splash.isCheckmate, innerWidth: innerW)
                        .id(splash.id)
                        .position(x: innerW / 2.0, y: innerH / 2.0)
                        .allowsHitTesting(false)
                        .zIndex(58)
                }

                // Lưới 90 điểm chạm siêu nhạy phủ trên cùng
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
                        .zIndex(42)
                }

                // Thẻ Sắc Phong "BẮT ĐẦU VÁN" khi mới vào bàn
                if !viewModel.hasStarted {
                    ZStack {
                        Color.black.opacity(0.45)
                            .clipShape(RoundedRectangle(cornerRadius: innerRadius, style: .continuous))

                        VStack(spacing: 12) {
                            HStack(spacing: 14) {
                                CTMiniPieceView(side: .red, type: .general, size: max(34, cellSize * 1.02), scriptStyle: scriptStyle)
                                CTMiniPieceView(side: .black, type: .general, size: max(34, cellSize * 1.02), scriptStyle: scriptStyle)
                            }

                            Text("Cờ Tướng")
                                .font(.system(size: max(23, innerW * 0.072), weight: .black, design: .serif))
                                .foregroundStyle(FolkTheme.lacquerRed)

                            Text("Quân gỗ tiện 3D khắc Hán Thư • Quân Đỏ khai cuộc trước")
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
                    .zIndex(65)
                }
            }
            .frame(width: innerW, height: innerH)
            .clipShape(RoundedRectangle(cornerRadius: innerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: innerRadius, style: .continuous)
                    .strokeBorder(FolkTheme.darkWood.opacity(0.88), lineWidth: 1.8)
            )
        }
        .frame(width: boardWidth, height: boardHeight)
        .offset(x: viewModel.boardShakeOffset)
    }

    /// Danh sách quân cờ đang trên bàn, SẮP XẾP CỐ ĐỊNH theo `piece.id` để hoạt ảnh trượt `.position` mượt 100%!
    private var sortedActivePieces: [(coord: CTCoord, piece: CTPiece)] {
        var list: [(coord: CTCoord, piece: CTPiece)] = []
        list.reserveCapacity(32)
        for idx in 0..<90 {
            if let p = viewModel.boardState.grid[idx] {
                list.append((CTCoord.fromFlatIndex(idx), p))
            }
        }
        list.sort { $0.piece.id < $1.piece.id }
        return list
    }

    private func point(for coord: CTCoord, originX: CGFloat, originY: CGFloat, cell: CGFloat) -> CGPoint {
        CGPoint(
            x: originX + CGFloat(coord.col) * cell,
            y: originY + CGFloat(coord.row) * cell
        )
    }

    private func engravedRiverText(_ text: String, size: CGFloat) -> some View {
        ZStack {
            Text(text)
                .font(CTCalligraphyFont.hanThu(size: size))
                .foregroundStyle(Color(red: 0.99, green: 0.94, blue: 0.80).opacity(0.55))
                .offset(x: 0.8, y: 1.0)
            Text(text)
                .font(CTCalligraphyFont.hanThu(size: size))
                .foregroundStyle(FolkTheme.inkBrown.opacity(0.76))
        }
    }

    private func lastMoveTrailView(from: CGPoint, to: CGPoint, pieceSize: CGFloat) -> some View {
        ZStack {
            Path { p in
                p.move(to: from)
                p.addLine(to: to)
            }
            .stroke(
                LinearGradient(
                    colors: [FolkTheme.warmGold.opacity(0.25), FolkTheme.brightGold.opacity(0.78)],
                    startPoint: .init(x: from.x / max(1, boardWidth), y: from.y / max(1, boardHeight)),
                    endPoint: .init(x: to.x / max(1, boardWidth), y: to.y / max(1, boardHeight))
                ),
                style: StrokeStyle(lineWidth: 2.6, lineCap: .round, dash: [6, 4])
            )

            // Vòng đánh dấu nơi quân vừa xuất phát
            Circle()
                .fill(FolkTheme.brightGold.opacity(0.18))
                .overlay(Circle().strokeBorder(FolkTheme.warmGold.opacity(0.9), lineWidth: 1.8))
                .frame(width: pieceSize * 0.44, height: pieceSize * 0.44)
                .position(from)
        }
    }

    private func cornerBrassOrnaments(width: CGFloat, height: CGFloat, pad: CGFloat) -> some View {
        Canvas { ctx, size in
            let inset: CGFloat = 6.5
            let arm: CGFloat = max(14, pad * 1.45)
            let brass = FolkTheme.brightGold.opacity(0.75)

            func drawBracket(x: CGFloat, y: CGFloat, sx: CGFloat, sy: CGFloat) {
                var p = Path()
                p.move(to: CGPoint(x: x + sx * arm, y: y))
                p.addLine(to: CGPoint(x: x, y: y))
                p.addLine(to: CGPoint(x: x, y: y + sy * arm))
                ctx.stroke(p, with: .color(brass), style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))

                // Chấm đinh đồng góc
                let dotRect = CGRect(x: x + sx * 4.5 - 2, y: y + sy * 4.5 - 2, width: 4, height: 4)
                ctx.fill(Path(ellipseIn: dotRect), with: .color(FolkTheme.warmGold))
            }

            drawBracket(x: inset, y: inset, sx: 1, sy: 1)
            drawBracket(x: size.width - inset, y: inset, sx: -1, sy: 1)
            drawBracket(x: inset, y: size.height - inset, sx: 1, sy: -1)
            drawBracket(x: size.width - inset, y: size.height - inset, sx: -1, sy: -1)
        }
    }

    private func boardLinesCanvas(
        originX: CGFloat,
        originY: CGFloat,
        cell: CGFloat,
        gridW: CGFloat,
        gridH: CGFloat
    ) -> some View {
        Canvas { ctx, _ in
            let ink = Color(red: 0.24, green: 0.13, blue: 0.06)
            let lineWidth: CGFloat = max(1.1, cell * 0.032)

            // 1. Nền hổ phách trầm nhẹ nổi bật 2 Cửu Cung trên & dưới
            let palaceTint = Color(red: 0.52, green: 0.28, blue: 0.08).opacity(0.11)
            let topPalace = CGRect(x: originX + 3 * cell, y: originY, width: 2 * cell, height: 2 * cell)
            let bottomPalace = CGRect(x: originX + 3 * cell, y: originY + 7 * cell, width: 2 * cell, height: 2 * cell)
            ctx.fill(Path(topPalace), with: .color(palaceTint))
            ctx.fill(Path(bottomPalace), with: .color(palaceTint))

            // 2. Dải màu nhẹ dọc sông Sở Hà – Hán Giới cùng họa tiết sóng nước cổ
            let riverRect = CGRect(x: originX, y: originY + 4 * cell, width: gridW, height: cell)
            ctx.fill(Path(riverRect), with: .color(Color(red: 0.35, green: 0.44, blue: 0.40).opacity(0.10)))
            var wavePath = Path()
            let midY = originY + 4.5 * cell
            for step in 0..<16 {
                let x0 = originX + CGFloat(step) * (gridW / 16.0)
                let x1 = originX + CGFloat(step + 1) * (gridW / 16.0)
                let xm = (x0 + x1) * 0.5
                wavePath.move(to: CGPoint(x: x0, y: midY + cell * 0.32))
                wavePath.addQuadCurve(to: CGPoint(x: x1, y: midY + cell * 0.32), control: CGPoint(x: xm, y: midY + cell * 0.20))
                wavePath.move(to: CGPoint(x: x0, y: midY - cell * 0.32))
                wavePath.addQuadCurve(to: CGPoint(x: x1, y: midY - cell * 0.32), control: CGPoint(x: xm, y: midY - cell * 0.20))
            }
            ctx.stroke(wavePath, with: .color(ink.opacity(0.12)), lineWidth: 0.9)

            // 3. Khung viền đôi ngoài cùng kiểu bàn cờ gỗ cung đình
            let outerBorder = CGRect(x: originX - 4.5, y: originY - 4.5, width: gridW + 9, height: gridH + 9)
            ctx.stroke(Path(outerBorder), with: .color(ink.opacity(0.88)), lineWidth: lineWidth * 1.75)

            var gridPath = Path()
            for r in 0..<10 {
                let y = originY + CGFloat(r) * cell
                gridPath.move(to: CGPoint(x: originX, y: y))
                gridPath.addLine(to: CGPoint(x: originX + gridW, y: y))
            }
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

            // Đường chéo Cửu Cung trên & dưới
            gridPath.move(to: CGPoint(x: originX + 3 * cell, y: originY))
            gridPath.addLine(to: CGPoint(x: originX + 5 * cell, y: originY + 2 * cell))
            gridPath.move(to: CGPoint(x: originX + 5 * cell, y: originY))
            gridPath.addLine(to: CGPoint(x: originX + 3 * cell, y: originY + 2 * cell))

            gridPath.move(to: CGPoint(x: originX + 3 * cell, y: originY + 7 * cell))
            gridPath.addLine(to: CGPoint(x: originX + 5 * cell, y: originY + 9 * cell))
            gridPath.move(to: CGPoint(x: originX + 5 * cell, y: originY + 7 * cell))
            gridPath.addLine(to: CGPoint(x: originX + 3 * cell, y: originY + 9 * cell))

            ctx.stroke(gridPath, with: .color(ink.opacity(0.88)), lineWidth: lineWidth)

            // Hoa thị 4 Pháo & 10 Tốt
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
                    markPath.move(to: CGPoint(x: cx - gap - arm, y: cy - gap))
                    markPath.addLine(to: CGPoint(x: cx - gap, y: cy - gap))
                    markPath.addLine(to: CGPoint(x: cx - gap, y: cy - gap - arm))
                    markPath.move(to: CGPoint(x: cx - gap - arm, y: cy + gap))
                    markPath.addLine(to: CGPoint(x: cx - gap, y: cy + gap))
                    markPath.addLine(to: CGPoint(x: cx - gap, y: cy + gap + arm))
                }
                if mc < 8 {
                    markPath.move(to: CGPoint(x: cx + gap + arm, y: cy - gap))
                    markPath.addLine(to: CGPoint(x: cx + gap, y: cy - gap))
                    markPath.addLine(to: CGPoint(x: cx + gap, y: cy - gap - arm))
                    markPath.move(to: CGPoint(x: cx + gap + arm, y: cy + gap))
                    markPath.addLine(to: CGPoint(x: cx + gap, y: cy + gap))
                    markPath.addLine(to: CGPoint(x: cx + gap, y: cy + gap + arm))
                }
            }
            ctx.stroke(markPath, with: .color(ink.opacity(0.78)), lineWidth: max(1.0, lineWidth * 0.92))
        }
    }
}

// MARK: - Hiệu ứng Sóng Hạ Quân, Bùng Nổ Ăn Quân & Đại Ấn Chiếu Tướng

private struct CTLandingRippleView: View {
    let size: CGFloat
    let isCapture: Bool
    @State private var expand = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(isCapture ? FolkTheme.emberRed : FolkTheme.brightGold, lineWidth: isCapture ? 3.2 : 2.2)
                .frame(width: size * 0.85, height: size * 0.85)
                .scaleEffect(expand ? (isCapture ? 1.85 : 1.45) : 0.72)
                .opacity(expand ? 0.0 : 0.92)

            if isCapture {
                Circle()
                    .stroke(FolkTheme.brightGold, lineWidth: 2.0)
                    .frame(width: size * 0.65, height: size * 0.65)
                    .scaleEffect(expand ? 2.2 : 0.6)
                    .opacity(expand ? 0.0 : 0.88)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: isCapture ? 0.52 : 0.36)) {
                expand = true
            }
        }
    }
}

private struct CTCaptureBurstFXView: View {
    let label: String
    let size: CGFloat
    @State private var animate = false

    var body: some View {
        ZStack {
            // 8 tia hoa lửa vàng son bắn ra từ tâm va chạm
            ForEach(0..<8, id: \.self) { idx in
                let angle = Double(idx) * (Double.pi / 4.0)
                let dist = animate ? size * 0.95 : size * 0.12
                Circle()
                    .fill(idx.isMultiple(of: 2) ? FolkTheme.brightGold : FolkTheme.emberRed)
                    .frame(width: animate ? 3 : 6.5, height: animate ? 3 : 6.5)
                    .offset(
                        x: CGFloat(cos(angle)) * dist,
                        y: CGFloat(sin(angle)) * dist
                    )
                    .opacity(animate ? 0.0 : 0.96)
            }

            // Nhãn bay lên "ĂN XE! / ĂN PHÁO! / ĂN MÃ!"
            Text(label)
                .font(.system(size: max(11, size * 0.36), weight: .black, design: .serif))
                .foregroundStyle(FolkTheme.brightGold)
                .padding(.horizontal, 10)
                .padding(.vertical, 3.5)
                .background(
                    Capsule()
                        .fill(FolkTheme.lacquerRed.opacity(0.96))
                        .overlay(Capsule().strokeBorder(FolkTheme.brightGold, lineWidth: 1.5))
                )
                .shadow(color: Color.black.opacity(0.65), radius: 6, y: 3)
                .offset(y: animate ? -size * 1.15 : -size * 0.42)
                .scaleEffect(animate ? 1.06 : 0.72)
                .opacity(animate ? 0.0 : 1.0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.82)) {
                animate = true
            }
        }
    }
}

private struct CTCheckSplashOverlay: View {
    let isCheckmate: Bool
    let innerWidth: CGFloat
    @State private var appeared = false

    var body: some View {
        ZStack {
            // Dải lụa son hoàng kim quét ngang giữa bàn cờ
            LinearGradient(
                colors: [
                    Color.clear,
                    FolkTheme.lacquerRed.opacity(0.92),
                    Color(red: 0.42, green: 0.06, blue: 0.05).opacity(0.96),
                    FolkTheme.lacquerRed.opacity(0.92),
                    Color.clear
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(width: innerWidth * 0.96, height: isCheckmate ? 78 : 66)
            .overlay(
                VStack(spacing: 0) {
                    Rectangle().fill(FolkTheme.brightGold.opacity(0.85)).frame(height: 1.8)
                    Spacer()
                    Rectangle().fill(FolkTheme.brightGold.opacity(0.85)).frame(height: 1.8)
                }
            )

            HStack(spacing: 12) {
                Text("將軍")
                    .font(CTCalligraphyFont.hanThu(size: isCheckmate ? 36 : 32))
                    .foregroundStyle(FolkTheme.brightGold)
                    .shadow(color: Color.black.opacity(0.75), radius: 4, y: 2)

                VStack(alignment: .leading, spacing: 1) {
                    Text(isCheckmate ? "CHIẾU BÍ!" : "CHIẾU TƯỚNG!")
                        .font(.system(size: isCheckmate ? 21 : 18, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                    Text(isCheckmate ? "Đại thắng kỳ cục!" : "Phải hóa giải ngay!")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.92))
                }
            }
        }
        .scaleEffect(appeared ? 1.0 : 0.72)
        .opacity(appeared ? 1.0 : 0.0)
        .onAppear {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.65)) {
                appeared = true
            }
        }
    }
}
