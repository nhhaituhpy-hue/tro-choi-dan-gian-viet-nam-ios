import SwiftUI

/// Bảng hướng dẫn luật chơi Lô Tô cổ truyền Việt Nam (thuần giải trí gia đình, không đặt cược).
struct LTRulesGuideView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    sectionCard(
                        icon: "ticket.fill",
                        title: "1. Tờ Giấy Dò Lô Tô Chuẩn Việt Nam",
                        points: [
                            "Vào mỗi ván, từng người chơi được phát ngẫu nhiên 1 tờ giấy dò sắc màu riêng biệt gồm 9 hàng × 9 cột (chia thành 3 cụm 3 hàng).",
                            "Mỗi hàng ngang có đúng 5 con số và 4 ô màu trống; các cột tương ứng hàng chục 1–9, 10–19, ..., 80–90.",
                            "Tổng cộng mỗi tờ có 45 con số không trùng nhau trong bộ 90 con cờ gỗ (từ 1 đến 90)."
                        ]
                    )

                    sectionCard(
                        icon: "hand.tap.fill",
                        title: "2. Bốc Số & Dò Tờ Giấy",
                        points: [
                            "Bấm BỐC SỐ để lắc túi lấy từng con cờ gỗ từ 1 đến 90, hoặc bật Tự Bốc để máy tự gọi số đều nhịp (Chậm / Vừa / Nhanh).",
                            "Mỗi con số đi kèm câu rao Lô Tô dân gian vui tươi và giọng đọc tiếng Việt.",
                            "Bạn có thể để chế độ Tự Dò (đánh dấu tự động ngay khi ra số) hoặc chuyển sang Tự Tay Dò (chạm vào ô số trên tờ của bạn để đặt hạt dò khi chơi với Máy)."
                        ]
                    )

                    sectionCard(
                        icon: "crown.fill",
                        title: "3. Chờ Kinh & Hô KINH! Thắng Ván",
                        points: [
                            "Khi một hàng ngang có đủ 4/5 số đã ra, người chơi đó vào trạng thái Chờ Kinh! đầy hồi hộp.",
                            "Người đầu tiên có đủ cả 5 con số trên cùng 1 hàng ngang sẽ hô KINH! và giành chiến thắng ván đó.",
                            "Nếu nhiều người cùng đủ 5 số ở cùng một con số vừa bốc, tất cả cùng Đồng Kinh vui vẻ!",
                            "Mọi ván chơi đều thuần giải trí gia đình dịp Tết, 100% ngoại tuyến và hoàn toàn không có đặt cược."
                        ]
                    )
                }
                .padding(16)
            }
            .navigationTitle("Luật Chơi Lô Tô")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Đã hiểu") { dismiss() }
                        .fontWeight(.bold)
                }
            }
        }
    }

    private func sectionCard(icon: String, title: String, points: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundStyle(FolkTheme.lacquerRed)
                    .font(.headline)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(FolkTheme.lacquerRed)
            }

            ForEach(points, id: \.self) { point in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                        .fontWeight(.bold)
                        .foregroundStyle(FolkTheme.warmGold)
                    Text(point)
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.secondary.opacity(0.09))
        )
    }
}
