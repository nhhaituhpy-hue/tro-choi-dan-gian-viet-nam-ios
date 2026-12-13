import SwiftUI

/// Màn hình chiếu cói xóc bát Bầu Cua cổ điển (Landscape):
/// - Đĩa sứ Bát Tràng & Nắp bát sứ (gắn trực tiếp nút Đậy nắp / Xóc bát / Mở nắp + kéo nặn bát) nằm cân đối chính giữa chiếu cói.
/// - Thanh Lịch sử kết quả gọn gàng, thanh thoát nằm ngang phía dưới chiếu.
struct BCGameView: View {
    @ObservedObject var settings: BCSettingsStore
    @StateObject private var viewModel: BauCuaViewModel
    let onExitToMenu: () -> Void

    @State private var showRulesSheet = false
    @State private var showSettingsSheet = false
    @State private var showResetConfirm = false
    @State private var showExitConfirm = false

    init(settings: BCSettingsStore, onExitToMenu: @escaping () -> Void) {
        self.settings = settings
        self.onExitToMenu = onExitToMenu
        _viewModel = StateObject(wrappedValue: BauCuaViewModel(settings: settings))
    }

    var body: some View {
        ZStack {
            // Bắt thao tác lắc vật lý trên iPhone/iPad
            ShakeDetectorView {
                viewModel.handleDeviceShake()
            }
            .frame(width: 0, height: 0)

            // Lớp bóng tán lá cây đa khẽ đung đưa trên chiếu cói
            BanyanShadowOverlay()

            // Bố cục tối giản, chuyên nghiệp: Đĩa & Bát ở chính giữa chiếu, Lịch sử hàng ngang phía dưới
            GeometryReader { geo in
                let isCompactHeight = geo.size.height < 460
                let isCompactWidth = geo.size.width < 760
                let horizontalPad = max(12, min(28, geo.size.width * 0.028))
                let topBarReserve: CGFloat = isCompactHeight ? 42 : 52
                let bottomBarReserve: CGFloat = isCompactHeight ? 54 : 68
                let availableStageH = max(195, geo.size.height - topBarReserve - bottomBarReserve - (isCompactHeight ? 16 : 28))
                let availableStageW = geo.size.width - horizontalPad * 2
                let stageSize = min(availableStageH, availableStageW * 0.64, isCompactHeight ? 295 : 540)

                VStack(spacing: isCompactHeight ? 4 : 8) {
                    // 1. Thanh công cụ trên cùng đồng bộ phong cách Ô Ăn Quan
                    topToolbar(isCompactHeight: isCompactHeight, isCompactWidth: isCompactWidth)
                        .padding(.horizontal, horizontalPad)
                        .zIndex(20)

                    // 2. Đĩa sứ & Nắp bát sứ (gắn trực tiếp nút thao tác) nằm cân đối chính giữa chiếu cói
                    Spacer(minLength: 0)

                    PorcelainStageView(viewModel: viewModel, stageSize: stageSize)
                        .frame(maxWidth: .infinity, alignment: .center)

                    Spacer(minLength: 0)

                    // 3. Thanh Lịch sử kết quả gọn gàng nằm ngang ở cạnh dưới chiếu
                    bottomHistoryBar(isCompactHeight: isCompactHeight, isCompactWidth: isCompactWidth)
                        .padding(.horizontal, horizontalPad)
                        .zIndex(20)
                }
                .padding(.top, isCompactHeight ? 6 : 12)
                .padding(.bottom, isCompactHeight ? 8 : 16)
                .frame(width: geo.size.width, height: geo.size.height)
            }

            // Lớp hiệu ứng trẻ con hò reo & pháo sáng căn giữa đĩa khi xuất hiện 2 mặt / 3 mặt giống nhau
            if viewModel.isShowingCelebration,
               let tier = viewModel.activeCelebrationTier,
               let token = viewModel.celebrationToken {
                CelebrationOverlayView(roll: viewModel.currentRoll, tier: tier, token: token)
                    .transition(.opacity)
                    .zIndex(30)
            }
        }
        // Ảnh nền sân gạch đỏ & chiếu cói đặt trong .background để giữ đúng khung layout trên iPad
        .background {
            ZStack {
                Image("bc_bg_courtyard")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [
                        Color.black.opacity(0.24),
                        Color.clear,
                        Color.black.opacity(0.24)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .ignoresSafeArea()
        }
        .overlay {
            if showExitConfirm {
                FolkConfirmDialog(
                    icon: "rectangle.portrait.and.arrow.right",
                    title: "Quay lại màn hình chính?",
                    message: "Bạn muốn quay lại màn hình chính và thoát phiên xóc bát hiện tại nhé? Lịch sử các lượt vừa mở sẽ không được lưu.",
                    cancelTitle: "Ở lại chơi tiếp",
                    confirmTitle: "Thoát ván",
                    onCancel: {
                        withAnimation(.easeOut(duration: 0.16)) { showExitConfirm = false }
                    },
                    onConfirm: {
                        showExitConfirm = false
                        onExitToMenu()
                    }
                )
                .transition(.opacity)
            }
        }
        .overlay {
            if showResetConfirm {
                FolkConfirmDialog(
                    icon: "arrow.counterclockwise.circle.fill",
                    title: "Làm mới phiên xóc bát?",
                    message: "Xóa lịch sử các lượt mở bát và đưa bát đĩa về trạng thái ban đầu nhé?",
                    cancelTitle: "Giữ lại",
                    confirmTitle: "Làm mới",
                    onCancel: {
                        withAnimation(.easeOut(duration: 0.16)) { showResetConfirm = false }
                    },
                    onConfirm: {
                        showResetConfirm = false
                        viewModel.resetSession()
                    }
                )
                .transition(.opacity)
            }
        }
        .sheet(isPresented: $showRulesSheet) {
            BCRulesGuideView()
        }
        .sheet(isPresented: $showSettingsSheet) {
            BCSettingsView(settings: settings)
        }
        .statusBarHidden(true)
    }

    // MARK: - Top Toolbar (Đồng bộ 100% với Ô Ăn Quan)

    private func topToolbar(isCompactHeight: Bool, isCompactWidth: Bool) -> some View {
        HStack(spacing: isCompactWidth ? 5 : 8) {
            Button {
                BCSoundManager.shared.play(.uiTap, volume: 0.65)
                BCHapticManager.shared.tap()
                withAnimation(.easeOut(duration: 0.18)) {
                    showExitConfirm = true
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 12, weight: .bold))
                    Text("Menu")
                        .font(.system(size: 12.5, weight: .bold))
                }
                .foregroundStyle(FolkTheme.parchment)
                .padding(.horizontal, isCompactWidth ? 10 : 14)
                .frame(minHeight: 34)
            }
            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

            Text(viewModel.roundNumber == 0 ? "Sân Đình Bầu Cua" : "Lượt \(viewModel.roundNumber)")
                .font(.system(size: 11.5, weight: .semibold, design: .serif))
                .foregroundStyle(FolkTheme.brightGold)
                .padding(.horizontal, 11)
                .frame(minHeight: 32)
                .background(
                    Capsule()
                        .fill(FolkTheme.darkWood.opacity(0.80))
                        .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.45), lineWidth: 0.9))
                )
                .lineLimit(1)

            Spacer(minLength: 4)

            if !isCompactWidth {
                Text(viewModel.statusBannerText)
                    .font(.system(size: isCompactHeight ? 11.5 : 12.5, weight: .semibold))
                    .foregroundStyle(FolkTheme.parchment)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, 13)
                    .frame(minHeight: 32)
                    .background(
                        Capsule()
                            .fill(Color.black.opacity(0.48))
                            .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.32), lineWidth: 0.8))
                    )

                Spacer(minLength: 4)
            }

            HStack(spacing: isCompactWidth ? 5 : 7) {
                toolbarIconButton(
                    systemImage: settings.musicEnabled ? "music.note" : "speaker.slash.fill",
                    enabled: true,
                    compact: isCompactWidth
                ) {
                    settings.musicEnabled.toggle()
                    BCSoundManager.shared.play(.uiTap, volume: 0.55)
                    BCHapticManager.shared.tap()
                }
                .accessibilityLabel(settings.musicEnabled ? "Tắt nhạc sáo trúc" : "Bật nhạc sáo trúc")

                toolbarIconButton(
                    systemImage: "arrow.counterclockwise",
                    enabled: viewModel.roundNumber > 0 || viewModel.phase != .openInitial,
                    compact: isCompactWidth
                ) {
                    BCSoundManager.shared.play(.uiTap, volume: 0.6)
                    if viewModel.roundNumber > 0 {
                        withAnimation(.easeOut(duration: 0.18)) {
                            showResetConfirm = true
                        }
                    } else {
                        viewModel.resetSession()
                    }
                }
                .accessibilityLabel("Làm mới phiên xóc bát")

                toolbarIconButton(systemImage: "book.closed.fill", enabled: true, compact: isCompactWidth) {
                    BCSoundManager.shared.play(.uiTap, volume: 0.6)
                    showRulesSheet = true
                }
                .accessibilityLabel("Giới thiệu & cách chơi")

                toolbarIconButton(systemImage: "gearshape.fill", enabled: true, compact: isCompactWidth) {
                    BCSoundManager.shared.play(.uiTap, volume: 0.6)
                    showSettingsSheet = true
                }
                .accessibilityLabel("Cài đặt")
            }
        }
    }

    private func toolbarIconButton(
        systemImage: String,
        enabled: Bool,
        compact: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: compact ? 13 : 14, weight: .bold))
                .foregroundStyle(enabled ? FolkTheme.parchment : FolkTheme.parchment.opacity(0.32))
                .frame(minWidth: compact ? 34 : 38, minHeight: 34)
        }
        .disabled(!enabled)
        .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
    }

    // MARK: - Bottom Horizontal History Strip (Thanh lịch sử kết quả cân đối phía dưới chiếu)

    private func bottomHistoryBar(isCompactHeight: Bool, isCompactWidth: Bool) -> some View {
        let maxVisible = isCompactWidth ? 4 : 6
        let iconSide: CGFloat = isCompactHeight ? 24 : 30

        return HStack(spacing: isCompactWidth ? 8 : 12) {
            HStack(spacing: 5) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(FolkTheme.warmGold)
                Text("Lịch sử")
                    .font(.system(size: isCompactHeight ? 11 : 12.5, weight: .bold, design: .serif))
                    .foregroundStyle(FolkTheme.brightGold)
            }

            Rectangle()
                .fill(FolkTheme.warmGold.opacity(0.32))
                .frame(width: 1, height: iconSide)

            if viewModel.history.isEmpty {
                Text("Chạm nút trên bát để Đậy Nắp → Xóc Bát → Mở Nắp (hoặc kéo bát để nặn)")
                    .font(.system(size: isCompactHeight ? 11 : 12.5, weight: .medium))
                    .foregroundStyle(FolkTheme.parchment.opacity(0.75))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 7) {
                        ForEach(viewModel.history.prefix(maxVisible)) { item in
                            HStack(spacing: 3.5) {
                                ForEach(0..<3, id: \.self) { idx in
                                    Image(item.faces[idx].assetName)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: iconSide, height: iconSide)
                                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                                .strokeBorder(FolkTheme.warmGold.opacity(0.55), lineWidth: 0.7)
                                        )
                                }
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 4)
                            .background(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(item.tier.isCelebratory ? FolkTheme.lacquerRed.opacity(0.78) : Color.black.opacity(0.34))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .strokeBorder(
                                                item.tier.isCelebratory ? FolkTheme.brightGold : FolkTheme.warmGold.opacity(0.28),
                                                lineWidth: item.tier.isCelebratory ? 1.4 : 0.8
                                            )
                                    )
                            )
                        }
                    }
                }
            }
        }
        .padding(.horizontal, isCompactWidth ? 12 : 18)
        .padding(.vertical, isCompactHeight ? 7 : 9)
        .frame(maxWidth: 780)
        .background(
            Capsule()
                .fill(FolkTheme.darkWood.opacity(0.86))
                .overlay(
                    Capsule()
                        .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 1.5)
                )
                .shadow(color: Color.black.opacity(0.45), radius: 12, y: 5)
        )
    }
}
