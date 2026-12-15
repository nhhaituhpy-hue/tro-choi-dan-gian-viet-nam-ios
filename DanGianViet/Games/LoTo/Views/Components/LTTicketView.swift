import SwiftUI

/// Tờ giấy dò Lô Tô truyền thống Việt Nam (9 hàng × 9 cột, chia 3 cụm 3 hàng).
/// Hiển thị sắc nét trên cả iPhone màn hình ngang nhỏ gọn và iPad rộng rãi.
struct LTTicketView: View {
    let player: LTPlayer
    let lastDrawnNumber: Int?
    let unmarkedCalledNumbers: Set<Int>
    let winningRowIndex: Int?
    let isInteractiveManualMode: Bool
    let onTapNumber: (Int) -> Void

    var body: some View {
        let color = player.ticket.color
        let progresses = player.rowProgresses()
        let waitingRows = Set(progresses.filter { $0.isWaitingKinh }.map(\.rowIndex))
        let kinhRows = Set(progresses.filter { $0.isKinh }.map(\.rowIndex))

        GeometryReader { geo in
            let isCompact = geo.size.height < 310
            let headerH: CGFloat = isCompact ? 30 : 38
            let outerPad: CGFloat = isCompact ? 6 : 10
            let blockSpacing: CGFloat = isCompact ? 4 : 7
            let cellSpacing: CGFloat = isCompact ? 1.5 : 2.5

            VStack(spacing: isCompact ? 4 : 6) {
                // Dải tiêu đề đầu tờ vé Lô Tô (Tên người chơi • Số tờ • Sắc giấy • Trạng thái)
                HStack(spacing: 8) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(color.badgeColor)
                            .frame(width: isCompact ? 9 : 11, height: isCompact ? 9 : 11)
                            .overlay(Circle().strokeBorder(FolkTheme.brightGold, lineWidth: 1))

                        Text(player.name)
                            .font(.system(size: isCompact ? 12.5 : 15, weight: .black, design: .serif))
                            .foregroundStyle(FolkTheme.brightGold)
                            .lineLimit(1)

                        if player.isAI {
                            Text("MÁY")
                                .font(.system(size: 8.5, weight: .black))
                                .foregroundStyle(FolkTheme.darkWood)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(Capsule().fill(FolkTheme.warmGold.opacity(0.92)))
                        }
                    }

                    Text("Tờ #\(String(format: "%02d", player.ticket.serialNumber)) • \(color.displayName)")
                        .font(.system(size: isCompact ? 9.5 : 11.5, weight: .semibold))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.86))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)

                    Spacer(minLength: 4)

                    // Huy hiệu trạng thái hàng tốt nhất
                    if !kinhRows.isEmpty || winningRowIndex != nil {
                        HStack(spacing: 4) {
                            Image(systemName: "crown.fill")
                            Text("KINH!")
                        }
                        .font(.system(size: isCompact ? 10 : 12, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.darkWood)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(FolkTheme.brightGold))
                    } else if !waitingRows.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "flame.fill")
                            Text("CHỜ KINH (4/5)")
                        }
                        .font(.system(size: isCompact ? 9.5 : 11, weight: .black))
                        .foregroundStyle(FolkTheme.brightGold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(FolkTheme.lacquerRed)
                                .overlay(Capsule().strokeBorder(FolkTheme.brightGold, lineWidth: 1))
                        )
                    } else {
                        Text("Đã dò \(player.totalMarkedCount)/45 • Cao nhất \(player.bestRowCount)/5")
                            .font(.system(size: isCompact ? 9.5 : 11, weight: .bold))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.9))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
                .padding(.horizontal, isCompact ? 10 : 14)
                .frame(height: headerH)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(color.headerColor)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(FolkTheme.brightGold.opacity(0.55), lineWidth: 1)
                        )
                )

                // Lưới 9 hàng × 9 cột chia 3 cụm (mỗi cụm 3 hàng giống hệt tờ Lô Tô Tết truyền thống)
                VStack(spacing: blockSpacing) {
                    ForEach(0..<3, id: \.self) { blockIndex in
                        VStack(spacing: cellSpacing) {
                            ForEach(0..<3, id: \.self) { rowInBlock in
                                let row = blockIndex * 3 + rowInBlock
                                let isWinningRow = (winningRowIndex == row) || kinhRows.contains(row)
                                let isWaitingRow = !isWinningRow && waitingRows.contains(row)

                                HStack(spacing: cellSpacing) {
                                    ForEach(0..<LTTicket.colCount, id: \.self) { col in
                                        let cellValue = player.ticket.grid[row][col]
                                        ticketCell(
                                            value: cellValue,
                                            color: color,
                                            isMarked: cellValue.map { player.markedNumbers.contains($0) } ?? false,
                                            isJustDrawn: cellValue != nil && cellValue == lastDrawnNumber,
                                            isHintedManual: cellValue.map { unmarkedCalledNumbers.contains($0) } ?? false,
                                            isWinningRow: isWinningRow,
                                            isCompact: isCompact
                                        )
                                    }
                                }
                                .padding(isWinningRow || isWaitingRow ? 1.5 : 0)
                                .background(
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .fill(
                                            isWinningRow
                                                ? FolkTheme.brightGold.opacity(0.42)
                                                : (isWaitingRow ? FolkTheme.warmGold.opacity(0.24) : Color.clear)
                                        )
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .strokeBorder(
                                            isWinningRow
                                                ? FolkTheme.brightGold
                                                : (isWaitingRow ? FolkTheme.brightGold.opacity(0.85) : Color.clear),
                                            lineWidth: isWinningRow ? 2.2 : (isWaitingRow ? 1.4 : 0)
                                        )
                                )
                            }
                        }
                        .padding(isCompact ? 2.5 : 4)
                        .background(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(color.headerColor.opacity(0.35))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                                        .strokeBorder(color.headerColor.opacity(0.75), lineWidth: 1)
                                )
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(outerPad)
            .frame(width: geo.size.width, height: geo.size.height)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(color.paperTint)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(color.headerColor, lineWidth: 2.5)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(FolkTheme.brightGold.opacity(0.55), lineWidth: 1)
                            .padding(3)
                    )
                    .shadow(color: Color.black.opacity(0.45), radius: 12, y: 6)
            )
        }
    }

    @ViewBuilder
    private func ticketCell(
        value: Int?,
        color: LTTicketColor,
        isMarked: Bool,
        isJustDrawn: Bool,
        isHintedManual: Bool,
        isWinningRow: Bool,
        isCompact: Bool
    ) -> some View {
        if let number = value {
            Button {
                onTapNumber(number)
            } label: {
                ZStack {
                    RoundedRectangle(cornerRadius: isCompact ? 4 : 6, style: .continuous)
                        .fill(
                            isWinningRow
                                ? Color(red: 1.0, green: 0.96, blue: 0.78)
                                : (isJustDrawn ? Color(red: 1.0, green: 0.95, blue: 0.80) : Color.white.opacity(0.95))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: isCompact ? 4 : 6, style: .continuous)
                                .strokeBorder(
                                    isJustDrawn
                                        ? FolkTheme.lacquerRed
                                        : (isHintedManual ? FolkTheme.emberRed : color.headerColor.opacity(0.28)),
                                    lineWidth: (isJustDrawn || isHintedManual) ? 2.0 : 0.8
                                )
                        )

                    // Con dấu / hạt dò tròn khi số đã được đánh dấu
                    if isMarked {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: isWinningRow
                                        ? [FolkTheme.brightGold, FolkTheme.warmGold, Color(red: 0.78, green: 0.48, blue: 0.08)]
                                        : [FolkTheme.emberRed.opacity(0.90), FolkTheme.lacquerRed.opacity(0.95)],
                                    center: .topLeading,
                                    startRadius: 1,
                                    endRadius: 24
                                )
                            )
                            .padding(isCompact ? 2 : 3.5)
                            .overlay(
                                Circle()
                                    .strokeBorder(
                                        isWinningRow ? FolkTheme.lacquerRed : FolkTheme.brightGold.opacity(0.88),
                                        lineWidth: isCompact ? 1.2 : 1.7
                                    )
                                    .padding(isCompact ? 2 : 3.5)
                            )
                            .shadow(color: Color.black.opacity(0.25), radius: 1.5, y: 1)
                    } else if isHintedManual && isInteractiveManualMode {
                        // Gợi ý nhẹ viền đứt nét khi ở chế độ tự tay dò và số này đã được gọi
                        Circle()
                            .strokeBorder(FolkTheme.emberRed.opacity(0.75), style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
                            .padding(isCompact ? 2.5 : 4)
                    }

                    Text("\(number)")
                        .font(.system(size: isCompact ? 13 : 18, weight: .black, design: .rounded))
                        .foregroundStyle(
                            isMarked
                                ? (isWinningRow ? FolkTheme.darkWood : FolkTheme.brightGold)
                                : FolkTheme.inkBrown
                        )
                        .minimumScaleFactor(0.65)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Số \(number)\(isMarked ? ", đã đánh dấu" : "")")
        } else {
            // Ô màu trống đặc trưng của giấy dò Lô Tô Việt Nam
            RoundedRectangle(cornerRadius: isCompact ? 4 : 6, style: .continuous)
                .fill(color.blankCellColor.opacity(0.88))
                .overlay(
                    RoundedRectangle(cornerRadius: isCompact ? 4 : 6, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.16), lineWidth: 0.6)
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
