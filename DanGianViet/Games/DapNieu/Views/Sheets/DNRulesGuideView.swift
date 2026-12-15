import SwiftUI

/// Luật chơi Đập Niêu Đất Hội Làng trình bày ngắn gọn, sinh động, dễ hiểu cho bé lớp 2.
struct DNRulesGuideView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    card(
                        icon: "hand.tap.fill",
                        title: "1. Cách Đập Niêu Đất Siêu Dễ",
                        items: [
                            "Những chiếc niêu đất treo đung đưa trên dây tre giữa sân đình hội làng.",
                            "Cây gậy tre có nơ đỏ sẽ tự di chuyển qua lại phía dưới dây treo niêu.",
                            "Khi thấy đầu gậy và vòng sáng khớp đúng chiếc niêu muốn đập, bé chỉ cần CHẠM MÀN HÌNH (hoặc bấm nút ĐẬP NIÊU!) để vung gậy!"
                        ]
                    )

                    card(
                        icon: "sparkles",
                        title: "2. Các Loại Niêu & Điểm Thưởng",
                        items: [
                            "Niêu Đất Đỏ: +10 điểm kèm 1 món quà tuổi thơ (Bánh Chưng, Đèn Ông Sao, Tò He, Diều Giấy, Chóng Chóng...).",
                            "Niêu Sơn Vàng (Kho Báu): +25 điểm và quà đặc biệt (Đèn Lồng Đỏ, Đầu Lân Xuân)!",
                            "Đập trúng chính giữa niêu được thưởng thêm +5 điểm ĐẬP CHUẨN; đập trúng liên tiếp 2–3 phát được thưởng thêm Combo!",
                            "Niêu Rơm (ở cấp Hội Xuân & Trạng Nguyên): chỉ văng rơm vui nhộn (0 điểm, không bị trừ điểm)."
                        ]
                    )

                    card(
                        icon: "person.2.fill",
                        title: "3. Chơi 1 Mình Hoặc Thi Cùng Ba/Mẹ",
                        items: [
                            "Chế độ 1 Người: chọn Bé Tập Chơi (chậm rãi, dễ trúng), Hội Xuân hoặc Trạng Nguyên để săn 3 Ngôi Sao Vàng và phá kỷ lục điểm cao!",
                            "Chế độ 2 Người (Bé & Ba/Mẹ): luân phiên mỗi người 6 lượt đập trên cùng chiếc iPad, ai nhiều điểm hơn sẽ nhận vương miện Quán Quân Hội Làng!"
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
