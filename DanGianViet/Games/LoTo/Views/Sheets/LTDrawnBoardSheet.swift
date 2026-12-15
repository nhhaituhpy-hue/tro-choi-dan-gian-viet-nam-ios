import SwiftUI

/// Bảng tổng hợp toàn bộ 90 con số Lô Tô (1 → 90) để kiểm tra các số đã bốc ra.
struct LTDrawnBoardSheet: View {
    let drawnNumbers: [Int]
    let currentNumber: Int?
    @Environment(\.dismiss) private var dismiss

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 10)

    var body: some View {
        let drawnSet = Set(drawnNumbers)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    // Tóm tắt tiến độ
                    HStack(spacing: 12) {
                        statPill(title: "Đã bốc", value: "\(drawnNumbers.count) / 90", highlight: true)
                        statPill(title: "Còn trong túi", value: "\(90 - drawnNumbers.count)", highlight: false)
                        if let currentNumber {
                            statPill(title: "Vừa ra", value: "\(currentNumber)", highlight: true)
                        }
                    }

                    // Lịch sử các số gần nhất theo thứ tự bốc
                    if !drawnNumbers.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Thứ tự bốc gần nhất")
                                .font(.caption.bold())
                                .foregroundStyle(.secondary)

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    ForEach(Array(drawnNumbers.reversed().prefix(20).enumerated()), id: \.offset) { idx, num in
                                        Text("\(num)")
                                            .font(.system(size: 13, weight: .black, design: .rounded))
                                            .foregroundStyle(idx == 0 ? FolkTheme.brightGold : FolkTheme.inkBrown)
                                            .frame(width: 32, height: 32)
                                            .background(
                                                Circle()
                                                    .fill(idx == 0 ? FolkTheme.lacquerRed : FolkTheme.parchment)
                                                    .overlay(
                                                        Circle().strokeBorder(
                                                            idx == 0 ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.7),
                                                            lineWidth: idx == 0 ? 1.8 : 1
                                                        )
                                                    )
                                            )
                                    }
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }

                    // Bảng đầy đủ 1...90
                    LazyVGrid(columns: columns, spacing: 6) {
                        ForEach(1...90, id: \.self) { num in
                            let isCalled = drawnSet.contains(num)
                            let isLatest = (num == currentNumber)

                            Text("\(num)")
                                .font(.system(size: 14, weight: isCalled ? .black : .medium, design: .rounded))
                                .foregroundStyle(
                                    isLatest
                                        ? FolkTheme.darkWood
                                        : (isCalled ? FolkTheme.brightGold : Color.secondary.opacity(0.55))
                                )
                                .frame(maxWidth: .infinity)
                                .frame(height: 36)
                                .background(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(
                                            isLatest
                                                ? FolkTheme.brightGold
                                                : (isCalled ? FolkTheme.lacquerRed : Color.secondary.opacity(0.10))
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .strokeBorder(
                                                    isLatest ? FolkTheme.lacquerRed : (isCalled ? FolkTheme.warmGold : Color.clear),
                                                    lineWidth: isLatest ? 2 : 1
                                                )
                                        )
                                )
                        }
                    }
                }
                .padding(16)
            }
            .navigationTitle("Bảng 90 Con Số Lô Tô")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Đóng") { dismiss() }
                        .fontWeight(.bold)
                }
            }
        }
    }

    private func statPill(title: String, value: String, highlight: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2.bold())
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.bold())
                .foregroundStyle(highlight ? FolkTheme.lacquerRed : .primary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.secondary.opacity(0.10))
        )
    }
}
