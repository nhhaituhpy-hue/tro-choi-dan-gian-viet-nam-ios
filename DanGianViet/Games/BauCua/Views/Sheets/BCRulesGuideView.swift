import SwiftUI

/// Cẩm nang giới thiệu nét đẹp dân gian & cách chơi Bầu Cua cổ điển (đồng bộ 100% với Ô Ăn Quan).
struct BCRulesGuideView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab = 0

    private let pages: [(title: String, icon: String, bullets: [String], tip: String)] = [
        (
            title: "1. Không gian Sân Đình & 6 Linh Vật",
            icon: "leaf.fill",
            bullets: [
                "Bầu Cua Tôm Cá là trò chơi dân gian quen thuộc mỗi dịp sum vầy dưới bóng cây đa, trên tấm chiếu cói và sân gạch đỏ làng quê Việt Nam.",
                "Bộ xúc xắc gồm 3 viên gỗ khắc 6 linh vật tranh Đông Hồ: Bầu, Cua, Tôm, Cá, Gà và Nai — mỗi mặt đều có xác suất xuất hiện công bằng như nhau (1/6).",
                "Phiên bản này giữ trọn nét thuần khiết gia đình: KHÔNG đặt cược, KHÔNG tiền ảo, an toàn cho trẻ em và cả nhà cùng chơi (4+)."
            ],
            tip: "Hãy bật nhạc nền để thư giãn cùng tiếng sáo trúc không lời đổi giai điệu ngẫu nhiên dưới tán cây đa nhé!"
        ),
        (
            title: "2. Ba Bước Xóc Bát Cổ Điển",
            icon: "sparkles",
            bullets: [
                "Bước 1 — Đậy Nắp: Chạm trực tiếp nút ĐẬY NẮP ngay trên nắp bát sứ để úp bát kín lên đĩa Bát Tràng.",
                "Bước 2 — Xóc Bát: Chạm nút XÓC BÁT trên nắp bát hoặc lắc nhẹ iPhone/iPad để 3 viên xúc xắc lăn rộn ràng trong bát sứ.",
                "Bước 3 — Mở Nắp: Chạm nút MỞ NẮP ngay trên bát hoặc kéo tay trực tiếp nắp bát trượt sang bên để \"nặn bát\" hồi hộp như ngoài đời thật!"
            ],
            tip: "Kéo nắp bát nhè nhẹ sang bên cạnh cho cảm giác nặn bát truyền thống cực kỳ thú vị!"
        ),
        (
            title: "3. Tiếng Trẻ Con Hò Reo & Kết Quả",
            icon: "party.popper.fill",
            bullets: [
                "Kết quả bình thường (3 mặt khác nhau): Chỉ phát tiếng chuông gỗ nhẹ nhàng thanh thoát, không lồng tiếng lặp lại gây rối tai.",
                "Xuất hiện 2 mặt giống nhau (Song Hỷ): Pháo hoa vàng bung nở cùng tiếng vỗ tay và lời hò reo rộn ràng, rõ ràng!",
                "Xuất hiện 3 mặt giống nhau (Tam Bảo): Trống hội làng, hoa vàng rực rỡ và tiếng hò reo chúc mừng vang dậy sân đình!"
            ],
            tip: "Bạn có thể nghe thử giọng lồng tiếng & tiếng trẻ con hò reo ngay trong mục Cài Đặt."
        )
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                FolkTheme.parchmentGradient.ignoresSafeArea()

                VStack(spacing: 14) {
                    // Thanh chọn mục
                    HStack(spacing: 8) {
                        ForEach(0..<pages.count, id: \.self) { idx in
                            Button {
                                BCSoundManager.shared.play(.uiTap, volume: 0.5)
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    selectedTab = idx
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: pages[idx].icon)
                                        .font(.system(size: 11, weight: .bold))
                                    Text("Phần \(idx + 1)")
                                        .font(.system(size: 12, weight: .bold))
                                }
                                .foregroundStyle(selectedTab == idx ? FolkTheme.brightGold : FolkTheme.inkBrown)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    Capsule()
                                        .fill(selectedTab == idx ? FolkTheme.lacquerRed : FolkTheme.parchmentDark.opacity(0.65))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 4)

                    // Nội dung phần đang chọn
                    let page = pages[selectedTab]
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                Image(systemName: page.icon)
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundStyle(FolkTheme.lacquerRed)
                                Text(page.title)
                                    .font(.system(size: 20, weight: .black, design: .serif))
                                    .foregroundStyle(FolkTheme.inkBrown)
                            }

                            VStack(alignment: .leading, spacing: 10) {
                                ForEach(Array(page.bullets.enumerated()), id: \.offset) { _, line in
                                    HStack(alignment: .top, spacing: 8) {
                                        Circle()
                                            .fill(FolkTheme.lacquerRed)
                                            .frame(width: 6, height: 6)
                                            .padding(.top, 6)
                                        Text(line)
                                            .font(.system(size: 14, weight: .regular))
                                            .foregroundStyle(FolkTheme.inkBrown)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                            }

                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "lightbulb.fill")
                                    .foregroundStyle(FolkTheme.warmGold)
                                Text(page.tip)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(FolkTheme.parchment)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(FolkTheme.darkWood.opacity(0.9))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(FolkTheme.warmGold.opacity(0.7), lineWidth: 1)
                                    )
                            )
                        }
                        .padding(18)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.55))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                                        .strokeBorder(FolkTheme.warmGold.opacity(0.55), lineWidth: 1.2)
                                )
                        )
                        .padding(.horizontal, 20)
                    }

                    // Nút điều hướng Trước / Sau
                    HStack {
                        Button {
                            withAnimation { selectedTab = max(0, selectedTab - 1) }
                        } label: {
                            Label("Trước", systemImage: "chevron.left")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(selectedTab > 0 ? FolkTheme.parchment : FolkTheme.parchment.opacity(0.4))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                        }
                        .disabled(selectedTab == 0)
                        .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                        Spacer()

                        if selectedTab < pages.count - 1 {
                            Button {
                                withAnimation { selectedTab += 1 }
                            } label: {
                                HStack(spacing: 4) {
                                    Text("Tiếp theo")
                                    Image(systemName: "chevron.right")
                                }
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(FolkTheme.brightGold)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 8)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                        } else {
                            Button {
                                dismiss()
                            } label: {
                                Text("Đã hiểu, vào xóc bát!")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(FolkTheme.brightGold)
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 8)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 10)
                }
            }
            .navigationTitle("Giới Thiệu Bầu Cua")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Đóng") {
                        dismiss()
                    }
                    .fontWeight(.bold)
                    .foregroundStyle(FolkTheme.lacquerRed)
                }
            }
        }
        .preferredColorScheme(.light)
    }
}
