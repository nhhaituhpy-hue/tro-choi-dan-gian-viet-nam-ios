import SwiftUI

/// Cẩm nang luật chơi Cờ Tướng truyền thống Việt Nam.
struct CTRulesView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab = 0

    private let pages: [(title: String, icon: String, bullets: [String], tip: String)] = [
        (
            title: "1. Bàn Cờ & Quân Phòng Thủ",
            icon: "shield.fill",
            bullets: [
                "Bàn Cờ Tướng gồm 9 đường dọc × 10 đường ngang, ở giữa là dòng sông Sở Hà – Hán Giới. Quân Đỏ luôn đi nước đầu tiên.",
                "Tướng (帥 / 將): Đi từng bước ngang hoặc dọc trong phạm vi Cửu Cung 3×3.",
                "Sĩ (仕 / 士): Đi chéo 1 ô trong phạm vi Cửu Cung để bảo vệ Tướng.",
                "Tượng (相 / 象): Đi chéo đúng 2 ô (hình chữ Điền), KHÔNG được qua sông và bị chặn nếu có quân nằm ngay điểm giữa (cản mắt Tượng)."
            ],
            tip: "Cặp Sĩ – Tượng liên kết chắc chắn ở trung lộ giúp bảo vệ Tướng trước Pháo Đầu và Mã công sát!"
        ),
        (
            title: "2. Các Quân Tấn Công Chủ Lực",
            icon: "bolt.fill",
            bullets: [
                "Xe (俥 / 車): Quân mạnh nhất, đi thẳng ngang dọc không giới hạn ô trống và ăn quân địch đầu tiên gặp trên đường.",
                "Pháo (炮 / 砲): Đi thẳng như Xe trên ô trống, nhưng khi ĂN quân bắt buộc phải nhảy qua ĐÚNG 1 quân làm ngòi (quân mình hay địch đều được).",
                "Mã (傌 / 馬): Đi theo chữ Nhật (1 ô thẳng + 1 ô chéo), sẽ bị cản nếu có bất kỳ quân nào đứng ngay sát chân theo hướng xuất phát.",
                "Tốt (兵 / 卒): Trước khi qua sông chỉ đi thẳng 1 bước; sau khi qua sông có thể đi thẳng hoặc đi ngang (không bao giờ đi lùi)."
            ],
            tip: "Hai câu cửa miệng của người chơi Cờ Tướng Việt: 'Nhất Xe nhì Pháo tam Mã' và 'Tốt qua sông bằng nửa con Xe'!"
        ),
        (
            title: "3. Lộ Mặt Tướng, Chiếu Bí & Hòa Cờ",
            icon: "crown.fill",
            bullets: [
                "Luật Lộ Mặt Tướng: Hai quân Tướng Đỏ và Đen KHÔNG BAO GIỜ được đứng trên cùng một cột mà không có quân nào chắn ở giữa.",
                "Chiếu Tướng & Chiếu Bí: Khi Tướng bị đe dọa, bắt buộc phải hóa giải ngay. Nếu không có nước nào cứu Tướng sẽ bị Chiếu Bí và thua ván.",
                "Khốn Bí (Hết nước đi): Trong Cờ Tướng, nếu đến lượt bạn mà không còn bất kỳ nước đi hợp lệ nào (kể cả chưa bị chiếu), bạn vẫn xử THUA.",
                "Hòa cờ: Lặp lại cùng thế cờ 3 lần, 60 nước liên tiếp không ăn quân, hoặc cả hai bên đều hết quân công sát."
            ],
            tip: "Tướng ở đáy cung có thể dùng luật Lộ Mặt Tướng khóa cột dọc để phối hợp với Xe tạo thế Chiếu Bí kinh điển!"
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
                                CTSoundManager.shared.play(.uiTap, volume: 0.5)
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
                                Text("Đã hiểu, vào cờ!")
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
            .navigationTitle("Luật Chơi Cờ Tướng")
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
