import SwiftUI

/// Cẩm nang luật chơi Cờ Cá Ngựa cổ điển Việt Nam.
struct CNRulesView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab = 0

    private let pages: [(title: String, icon: String, bullets: [String], tip: String)] = [
        (
            title: "1. Xuất Chuồng & Thêm Lượt",
            icon: "dice.fill",
            bullets: [
                "Mỗi người chơi điều khiển 4 quân Cá Ngựa cùng màu (Đỏ, Vàng, Xanh Lá hoặc Xanh Dương).",
                "Sử dụng 1 viên xúc xắc chuẩn: đổ được mặt 1 hoặc mặt 6 sẽ được xuất 1 ngựa từ chuồng ra ô xuất quân (có ngôi sao ★) VÀ được thưởng thêm 1 lượt tung!",
                "Nếu ô xuất quân đang có ngựa địch đứng chắn, bạn xuất chuồng sẽ ĐÁ NGỰA địch đó về chuồng ngay lập tức!"
            ],
            tip: "Cố gắng xuất sớm 2–3 quân ngựa ra bàn để linh hoạt vừa chạy vừa chặn mặt đối thủ!"
        ),
        (
            title: "2. Di Chuyển, Cản Đường & Đá Ngựa",
            icon: "bolt.fill",
            bullets: [
                "Các quân ngựa chạy theo chiều kim đồng hồ quanh 56 ô đường vòng bên ngoài.",
                "Luật cản đường cổ điển: KHÔNG được nhảy qua đầu bất kỳ quân ngựa nào đang chắn trên đường đi (kể cả ngựa mình lẫn ngựa đối thủ).",
                "Luật Đá Ngựa: Nếu nước đi đáp ĐÚNG vào ô có quân địch đứng, quân địch bị đá bay về chuồng xuất phát phải chạy lại từ đầu!"
            ],
            tip: "Đừng quên để mắt các quân địch phía sau cách 1 đến 6 ô — đặc biệt là khi ngựa bạn sắp về tới cửa chuồng!"
        ),
        (
            title: "3. Về Cửa Chuồng & Leo Bậc 1→6",
            icon: "arrow.up.circle.fill",
            bullets: [
                "Sau khi chạy hết vòng, ngựa phải dừng ĐÚNG tại ô Cửa Chuồng (có mũi tên màu) trước khi leo lên chuồng (không được đi lố qua cửa chuồng).",
                "Từ Cửa Chuồng, đổ được số nút nào (1 đến 6) thì leo thẳng lên đúng bậc mang số đó nếu không có ngựa mình cản ở giữa!",
                "Khi đã ở trong chuồng, bạn vẫn tiếp tục đổ đúng số bậc cao hơn đang trống để đẩy ngựa lên tới đỉnh (bậc 6 → 5 → 4 → 3)."
            ],
            tip: "Đứng ở cửa chuồng mà tung được 6 sẽ nhảy thẳng lên bậc 6 — vừa an toàn tuyệt đối vừa nhường sẵn các bậc dưới!"
        ),
        (
            title: "4. Điều Kiện Chiến Thắng",
            icon: "crown.fill",
            bullets: [
                "Theo chuẩn cổ điển Việt Nam, người đầu tiên đưa cả 4 quân ngựa chiếm trọn 4 bậc cao nhất 3 – 4 – 5 – 6 trong chuồng của mình sẽ giành chiến thắng chung cuộc!",
                "Bạn cũng có thể tùy chỉnh chế độ thắng nhanh (cả 4 ngựa vào chuồng ở bất kỳ bậc nào 1–6) trong phần Cài đặt.",
                "Hỗ trợ đủ cả Đấu Máy (2–4 người, 3 cấp độ AI) và Chơi Chung 2–4 người ngay trên cùng một chiếc iPad hoặc iPhone!"
            ],
            tip: "Vào cuối ván, nhớ đẩy các ngựa ở bậc 1, 2 tiến lên bậc 3, 4, 5, 6 thật sớm để không bị tắc đường."
        )
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                FolkTheme.parchmentGradient.ignoresSafeArea()

                VStack(spacing: 14) {
                    HStack(spacing: 8) {
                        ForEach(0..<pages.count, id: \.self) { idx in
                            Button {
                                CNSoundManager.shared.play(.uiTap, volume: 0.5)
                                withAnimation(.easeInOut(duration: 0.2)) { selectedTab = idx }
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
                                            .font(.system(size: 14))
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
                                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(FolkTheme.warmGold.opacity(0.7), lineWidth: 1))
                            )
                        }
                        .padding(18)
                        .background(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .fill(Color.white.opacity(0.55))
                                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(FolkTheme.warmGold.opacity(0.55), lineWidth: 1.2))
                        )
                        .padding(.horizontal, 20)
                    }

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
                                Text("Đã hiểu, vào chơi!")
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
            .navigationTitle("Luật Chơi Cờ Cá Ngựa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Đóng") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundStyle(FolkTheme.lacquerRed)
                }
            }
        }
        .preferredColorScheme(.light)
    }
}
