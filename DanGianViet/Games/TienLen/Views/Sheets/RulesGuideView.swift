import SwiftUI

/// Cẩm nang Luật Tiến Lên Miền Nam trình bày rõ ràng toàn bộ quy tắc bàn chơi.
struct TLRulesGuideView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab = 0

    private let pages: [(title: String, icon: String, bullets: [String], tip: String)] = [
        (
            title: "1. Thứ tự bài & Luật Sảnh tối thiểu 4 lá",
            icon: "suit.spade.fill",
            bullets: [
                "Thứ tự giá trị từ nhỏ đến lớn: 3 < 4 < 5 < 6 < 7 < 8 < 9 < 10 < J < Q < K < A < 2 (Heo). Thứ tự chất: Bích (♠) < Chuồn (♣) < Rô (♦) < Cơ (♥).",
                "Ván 1: Ai cầm lá 3♠ đi trước và lượt mở màn bắt buộc phải có 3♠. Từ Ván 2 trở đi: Người về Nhất ván trước được đi trước tự do.",
                "CẤM sảnh 3 lá: Sảnh bắt buộc phải từ 4 lá liên tiếp trở lên (VD: 3-4-5-6, 7-8-9-10-J), không chứa Heo (2). Bộ ba (Sám cô như 7-7-7) vẫn đánh bình thường."
            ],
            tip: "Nếu bạn chọn 3 lá liên tiếp như 3-4-5, bàn chơi sẽ nhắc ngay vì sảnh phải từ 4 lá trở lên!"
        ),
        (
            title: "2. Chặt Heo, Tứ Quý, Đôi Thông & Chống Ép Phe",
            icon: "bolt.fill",
            bullets: [
                "Tiền chặt: Chặt Heo đen (2♠, 2♣) = 10k; Chặt Heo đỏ (2♦, 2♥) = 20k; Đôi Heo = tổng 2 lá (20k / 30k / 40k).",
                "3 Đôi Thông: Chặt được 1 Heo (phải theo lượt) và 3 Đôi Thông nhỏ hơn.",
                "Tứ Quý: Chặt được 1 Heo (phải theo lượt) và Tứ Quý nhỏ hơn. KHÔNG chặt Đôi Heo và KHÔNG chặt ngược 3 Đôi Thông!",
                "4 Đôi Thông: Ngồi không (kể cả đã bỏ lượt) vẫn chặt được Đôi Heo và 4 Đôi Thông nhỏ hơn! Riêng chặt 1 Heo lẻ thì phải theo lượt.",
                "Luật Chống Ép Phe: Nếu trong vòng đã có Heo mà bạn cầm hàng nhưng Bỏ không chặt (VD bỏ heo đen 10k), thì trong vòng đó bạn chỉ được chặt heo sau có giá tiền LỚN HƠN (VD heo đỏ 20k) — không được chặt heo ngang hoặc ít tiền hơn!"
            ],
            tip: "Cầm 4 Đôi Thông và đã lỡ Bỏ lượt? Khi đối thủ đánh Đôi Heo, nút 'CHẶT NGỒI KHÔNG' sẽ tự hiện lên để bạn ra tay ngay!"
        ),
        (
            title: "3. Nhất – Nhì – Ba – Bét, Úng, Cóng & Tới Trắng",
            icon: "trophy.fill",
            bullets: [
                "Mỗi ván đánh hết tìm Nhất – Nhì – Ba – Bét: Nhất ăn Bét 20k, Nhì ăn Ba 10k. Nếu người hết bài không ai chặn được, người kế tiếp được Hưởng sái mở vòng mới.",
                "Phạt Úng (Thối) cho người về Bét: Úng Heo đen -10k, Úng Heo đỏ -20k, Úng Hàng (3–4 Đôi Thông / Tứ Quý) -20k mỗi bộ.",
                "Phạt Cóng (chưa đánh được lá nào khi ván kết thúc): Phạt thêm 20k (gấp đôi tiền bét) trả cho người về Nhất.",
                "Tới Trắng ngay khi chia bài: Sảnh rồng (3 → A), Tứ quý Heo (4 lá 2), hoặc 6 Đôi — thắng ngay +20k từ mỗi nhà!"
            ],
            tip: "Điểm (k) chỉ là điểm vui ngoại tuyến (mỗi nhà khởi đầu 500k), hoàn toàn không dùng tiền thật."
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
                                TLSoundManager.shared.play(.uiTap, volume: 0.5)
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
            .navigationTitle("Luật Tiến Lên Miền Nam")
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
