import SwiftUI

/// Cẩm nang Luật Mậu Binh (Binh Xập Xám) 3 phần rõ ràng, dễ tra cứu ngay trong trận.
struct MBRulesGuideView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab = 0

    private let pages: [(title: String, icon: String, bullets: [String], tip: String)] = [
        (
            title: "1. Thứ tự 9 bộ bài & Quy tắc 3 chi",
            icon: "suit.heart.fill",
            bullets: [
                "Giá trị lá bài từ nhỏ đến lớn: 2 < 3 < 4 < 5 < 6 < 7 < 8 < 9 < 10 < J < Q < K < A (Át lớn nhất). Mậu Binh KHÔNG so chất — hai chi bằng giá trị sẽ Hòa (0 chi).",
                "Thứ tự độ mạnh 9 bộ từ yếu đến mạnh: Mậu Thầu < Đôi < Thú (2 đôi) < Sám Cô < Sảnh (10-J-Q-K-A lớn nhất, A-2-3-4-5 nhỏ nhất) < Thùng < Cù Lũ < Tứ Quý < Thùng Phá Sảnh.",
                "Mỗi người được chia 13 lá và xếp thành 3 chi: Chi Đầu (3 lá), Chi Giữa (5 lá), Chi Cuối (5 lá).",
                "Điều kiện hợp lệ bắt buộc: Chi Cuối ≥ Chi Giữa ≥ Chi Đầu. Nếu xếp ngược (VD Chi Giữa mạnh hơn Chi Cuối) sẽ bị BINH LỦNG — thua trắng cả 3 chi nhân đôi (×2) với từng nhà không lủng!"
            ],
            tip: "Trong lúc xếp bài, chỉ cần chạm vào 2 lá bất kỳ để đổi chỗ cho nhau, hoặc dùng nút 'Đổi Chi 2 ↔ 3' và 'Gợi ý xếp' để thử các thế bài mạnh nhất!"
        ),
        (
            title: "2. Hàng Đặc Biệt, Sập 3 Chi & Sập Làng",
            icon: "flame.fill",
            bullets: [
                "So bài từng cặp giữa 4 nhà theo thứ tự: Chi Đầu → Chi Giữa → Chi Cuối. Mỗi chi thắng thường ăn +1 chi (1 chi = 5k điểm vui).",
                "Hàng đặc biệt ăn thêm chi khi thắng chi đó: Sám Cô Chi Đầu (+3 chi), Cù Lũ Chi Giữa (+2 chi), Tứ Quý Chi Cuối (+4 chi), Tứ Quý Chi Giữa (+8 chi), Thùng Phá Sảnh Chi Cuối (+5 chi), Thùng Phá Sảnh Chi Giữa (+10 chi).",
                "Sập 3 Chi (Thắng sạch 3 chi trước 1 đối thủ): Tổng chi ăn được của cặp đó nhân đôi (×2)!",
                "Sập Làng (Thắng sạch 3 chi trước TẤT CẢ 3 đối thủ): Ngoài ×2 từng cặp, nhận thêm thưởng Sập Làng +6 chi từ mỗi nhà (+18 chi)!"
            ],
            tip: "Đừng chỉ dồn hết bài mạnh xuống Chi Cuối! Cân đối tốt để ăn 2 chi hoặc nuôi Sám Chi Đầu thường sinh lời ổn định nhất."
        ),
        (
            title: "3. Mậu Binh Tới Trắng (Ăn Trắng Ngay)",
            icon: "crown.fill",
            bullets: [
                "Sảnh Rồng Đồng Hoa (13 lá từ 2 → A cùng chất): +26 chi mỗi nhà!",
                "Sảnh Rồng (13 lá từ 2 → A khác chất): +12 chi mỗi nhà!",
                "Đồng Hoa 13 Lá (13 lá cùng màu Đỏ ♥♦ hoặc cùng màu Đen ♠♣): +10 chi mỗi nhà!",
                "Năm Đôi Một Sám (5 đôi + 1 sám cô): +6 chi mỗi nhà!",
                "Lục Phé Bôn (6 đôi + 1 lá lẻ), Ba Thùng (3 chi đều đồng chất), hoặc Ba Sảnh (3 chi đều liên tiếp): +3 chi mỗi nhà!"
            ],
            tip: "Khi bài của Bạn có thể tạo Mậu Binh Tới Trắng (kể cả Ba Thùng hay Ba Sảnh), bàn chơi sẽ tự phát sáng nút 'BÁO MẬU BINH' để Bạn ăn trắng ngay! Điểm (k) chỉ là điểm vui ngoại tuyến (mỗi nhà khởi đầu 500k)."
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
                                MBSoundManager.shared.play(.uiTap, volume: 0.5)
                                withAnimation { selectedTab = idx }
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: pages[idx].icon).font(.system(size: 11, weight: .bold))
                                    Text("Phần \(idx + 1)").font(.system(size: 12, weight: .bold))
                                }
                                .foregroundStyle(selectedTab == idx ? FolkTheme.brightGold : FolkTheme.inkBrown)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Capsule().fill(selectedTab == idx ? FolkTheme.lacquerRed : FolkTheme.parchmentDark.opacity(0.65)))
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
                                    .font(.system(size: 19, weight: .black, design: .serif))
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
                                Image(systemName: "lightbulb.fill").foregroundStyle(FolkTheme.warmGold)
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
                                Text("Đã hiểu, vào bàn!")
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
            .navigationTitle("Luật Mậu Binh (Binh Xập Xám)")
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
