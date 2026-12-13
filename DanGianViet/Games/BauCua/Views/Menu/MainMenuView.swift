import SwiftUI

/// Màn hình chính trên nền sân đình mái ngói cong, gạch đỏ, chiếu cói & bóng cây đa mát mẻ,
/// thiết kế đồng bộ hoàn toàn với Ô Ăn Quan trong chuỗi Trò Chơi Dân Gian Việt Nam.
struct BCMainMenuView: View {
    @ObservedObject var settings: BCSettingsStore
    let onEnterCourtyard: () -> Void
    let onReturnToHub: () -> Void

    @State private var showRules = false
    @State private var showSettings = false

    var body: some View {
        GeometryReader { geo in
            let isCompactHeight = geo.size.height < 460

            HStack(spacing: 24) {
                // Cột trái: Huy hiệu chuỗi game dân gian + Tiêu đề thư pháp "Bầu Cua" + Dải 6 linh vật Đông Hồ
                VStack(alignment: .leading, spacing: isCompactHeight ? 10 : 16) {
                    Button {
                        BCSoundManager.shared.play(.uiTap, volume: 0.65)
                        BCHapticManager.shared.tap()
                        onReturnToHub()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 12, weight: .bold))
                            Text("Sảnh Chính")
                                .font(.system(size: 12.5, weight: .bold))
                        }
                        .foregroundStyle(FolkTheme.parchment)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 7)
                    }
                    .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

                    Spacer()

                    HStack(spacing: 8) {
                        Text("TRÒ CHƠI DÂN GIAN VIỆT NAM")
                            .font(.system(size: isCompactHeight ? 11 : 12, weight: .bold, design: .serif))
                            .tracking(2.0)
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(
                                Capsule()
                                    .fill(FolkTheme.darkWood.opacity(0.82))
                                    .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.7), lineWidth: 1))
                            )
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Bầu Cua")
                            .font(.system(size: isCompactHeight ? 48 : 64, weight: .black, design: .serif))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [FolkTheme.brightGold, FolkTheme.parchment, FolkTheme.warmGold],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: FolkTheme.darkWood.opacity(0.92), radius: 2, x: 0, y: 3)
                            .shadow(color: Color.black.opacity(0.65), radius: 14, x: 0, y: 8)

                        Text("Đậy nắp • Xáo ngẫu nhiên • Mở bát rộn ràng dưới bóng cây đa")
                            .font(.system(size: isCompactHeight ? 13 : 15, weight: .medium, design: .serif))
                            .foregroundStyle(FolkTheme.parchment.opacity(0.94))
                            .shadow(color: Color.black.opacity(0.75), radius: 6, y: 2)
                    }

                    // Dải minh họa 6 linh vật tranh Đông Hồ thu nhỏ
                    HStack(spacing: isCompactHeight ? 6 : 8) {
                        ForEach(Mascot.allCases) { mascot in
                            Image(mascot.assetName)
                                .resizable()
                                .scaledToFill()
                                .frame(width: isCompactHeight ? 36 : 46, height: isCompactHeight ? 36 : 46)
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 1.5)
                                )
                                .shadow(color: Color.black.opacity(0.45), radius: 4, y: 2)
                                .accessibilityLabel(mascot.displayName)
                        }
                    }
                    .padding(.top, 4)

                    Spacer()
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Cột phải: Bảng gỗ sơn mài viền vàng đồng (cùng tỷ lệ & phong cách với Ô Ăn Quan)
                VStack(spacing: isCompactHeight ? 10 : 14) {
                    VStack(spacing: isCompactHeight ? 9 : 12) {
                        Button {
                            BCSoundManager.shared.play(.uiTap, volume: 0.72)
                            BCHapticManager.shared.tap()
                            onEnterCourtyard()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "sparkles")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(FolkTheme.brightGold)
                                    .frame(width: 26)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Vào Sân Đình Xóc Bát")
                                        .font(.system(size: isCompactHeight ? 15.5 : 18, weight: .bold, design: .serif))
                                        .foregroundStyle(FolkTheme.brightGold)
                                    Text("Đậy nắp • Xáo bát • Mở nắp nghe tiếng hò reo")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(FolkTheme.parchment.opacity(0.86))
                                }
                                Spacer()
                                Image(systemName: "play.fill")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(FolkTheme.brightGold.opacity(0.88))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, isCompactHeight ? 13 : 16)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))

                        HStack(spacing: 8) {
                            Button {
                                BCSoundManager.shared.play(.uiTap, volume: 0.65)
                                showRules = true
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "book.closed.fill")
                                    Text("Giới thiệu")
                                }
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(FolkTheme.parchment)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactHeight ? 10 : 12)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                            Button {
                                BCSoundManager.shared.play(.uiTap, volume: 0.65)
                                showSettings = true
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "gearshape.fill")
                                    Text("Cài đặt")
                                }
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(FolkTheme.parchment)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, isCompactHeight ? 10 : 12)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))

                            Button {
                                settings.musicEnabled.toggle()
                                BCSoundManager.shared.play(.uiTap, volume: 0.6)
                                BCHapticManager.shared.tap()
                            } label: {
                                Image(systemName: settings.musicEnabled ? "music.note" : "speaker.slash.fill")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(settings.musicEnabled ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.5))
                                    .frame(width: 44)
                                    .padding(.vertical, isCompactHeight ? 10 : 12)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .secondaryWood))
                            .accessibilityLabel(settings.musicEnabled ? "Tắt nhạc sáo trúc" : "Bật nhạc sáo trúc")
                        }

                        // Ghi chú văn hóa dân gian thuần giải trí (an toàn gia đình 4+)
                        HStack(spacing: 7) {
                            Image(systemName: "leaf.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(FolkTheme.warmGold)
                            Text("Sáo trúc không lời dịu êm • Thuần dân gian • Không đặt cược")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundStyle(FolkTheme.parchment.opacity(0.84))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .frame(maxWidth: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.black.opacity(0.28))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .strokeBorder(FolkTheme.warmGold.opacity(0.28), lineWidth: 0.8)
                                )
                        )
                    }
                    .padding(isCompactHeight ? 15 : 20)
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(FolkTheme.darkWood.opacity(0.86))
                            .overlay(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2)
                            )
                            .shadow(color: Color.black.opacity(0.55), radius: 20, y: 10)
                    )
                }
                .frame(width: min(360, geo.size.width * 0.44))
            }
            .padding(.horizontal, max(24, geo.size.width * 0.055))
            .padding(.vertical, isCompactHeight ? 16 : 28)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        // Ảnh nền sân đình đặt trong .background để scaledToFill() không bao giờ kéo giãn layout iPad!
        .background {
            ZStack {
                Image("bc_bg_menu")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.32),
                        Color.black.opacity(0.18),
                        Color.black.opacity(0.54)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
            .ignoresSafeArea()
        }
        .sheet(isPresented: $showRules) {
            BCRulesGuideView()
        }
        .sheet(isPresented: $showSettings) {
            BCSettingsView(settings: settings)
        }
        .statusBarHidden(true)
    }
}
