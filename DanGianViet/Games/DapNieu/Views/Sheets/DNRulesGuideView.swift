import SwiftUI

/// Luật chơi Đập Niêu Đất Hội Làng (niêu bí ẩn đồng nhất + 2 hình thức: 3 Mạng & 1 Phút).
struct DNRulesGuideView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    card(
                        icon: "questionmark.circle.fill",
                        title: "1. Niêu Đất Bí Ẩn Hồi Hộp",
                        items: [
                            "Tất cả các niêu đất treo trên dây đều chung một màu đất nung và kiểu dáng giống hệt nhau — không có số hay ký hiệu bên ngoài!",
                            "Chỉ khi cây gậy tre vung trúng kêu 'BỐP!' làm niêu vỡ vụn rơi xuống đất loảng xoảng, bạn mới biết bên trong là Quà Tuổi Thơ (+10 điểm), Kho Báu Vàng bí mật (+25 điểm) hay Niêu Rơm vui nhộn (0 điểm, không mất mạng)."
                        ]
                    )

                    card(
                        icon: "heart.fill",
                        title: "2. Chế Độ Theo Mạng (3 Mạng)",
                        items: [
                            "Mỗi người chơi có 3 mạng (3 trái tim ❤️❤️❤️), tương ứng 3 lần được phép đánh hụt.",
                            "Mỗi lần vung gậy hụt niêu sẽ mất 1 mạng.",
                            "Đặc biệt: Đập trúng liên tiếp 10 niêu sẽ TỰ ĐỘNG HỒI LẠI 1 MẠNG (nếu đang đầy 3 mạng thì thưởng nóng +20 điểm)!",
                            "Hết cả 3 mạng sẽ tổng kết điểm số và lưu kỷ lục."
                        ]
                    )

                    card(
                        icon: "timer",
                        title: "3. Chế Độ Theo Thời Gian (1 Phút)",
                        items: [
                            "Đập niêu liên tục trong 60 giây — đánh hụt thoải mái, KHÔNG mất mạng!",
                            "Đặc biệt: Mỗi lần đập vỡ liên tiếp 10 niêu (10, 20, 30...) sẽ được CỘNG DỒN THÊM +10 GIÂY vào đồng hồ!",
                            "Vỡ hết đợt niêu cũ là đợt niêu mới lập tức lên dây để bạn ghi điểm nhanh nhất có thể.",
                            "Hết giờ sẽ tổng kết điểm (trong chế độ 2 người, từng người chơi trọn lượt rồi so điểm tìm Quán Quân!)."
                        ]
                    )
                }
                .padding(16)
            }
            .navigationTitle("Luật Chơi Đập Niêu Đất")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Đã hiểu") { dismiss() }
                        .fontWeight(.bold)
                }
            }
        }
    }

    private func card(icon: String, title: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundStyle(FolkTheme.lacquerRed)
                    .font(.headline)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(FolkTheme.lacquerRed)
            }
            ForEach(items, id: \.self) { text in
                HStack(alignment: .top, spacing: 8) {
                    Text("•")
                        .fontWeight(.bold)
                        .foregroundStyle(FolkTheme.warmGold)
                    Text(text)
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
