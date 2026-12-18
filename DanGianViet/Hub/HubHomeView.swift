import SwiftUI
#if os(iOS)
import UIKit
#endif

/// Định danh các trò chơi & tiện ích văn hóa trong tuyển tập Dân Gian Việt.
enum FolkGameDestination: String, CaseIterable, Identifiable {
    case lichAm
    case oAnQuan
    case bauCua
    case tienLen
    case mauBinh
    case coCaNgua
    case coTuong
    case loTo
    case dapNieu

    var id: String { rawValue }
}

/// Hiệu ứng nhấn chân thực cho từng thẻ game tại Sảnh Chính (cắt vùng chạm chuẩn theo khung thẻ).
private struct HubGameCardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.965 : 1.0)
            .brightness(configuration.isPressed ? -0.04 : 0.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

/// Sảnh Sân Đình — Màn hình chọn 1 trong 8 trò chơi dân gian Việt Nam (Ô Ăn Quan, Bầu Cua, Tiến Lên Miền Nam, Mậu Binh, Cờ Cá Ngựa, Cờ Tướng, Lô Tô, Đập Niêu Đất).
/// Mọi thẻ game được đo chính xác trong Safe Area, ảnh nền đặt trong `.background` có `.clipped()`
/// để KHÔNG BAO GIỜ tràn khung hay chồng vùng chạm giữa các thẻ trên iPhone & iPad!
struct HubHomeView: View {
    let onSelectGame: (FolkGameDestination) -> Void

    @Environment(\.scenePhase) private var scenePhase
    @State private var todaySolar: SolarDate = SolarDate.from(date: Date())
    @State private var isMusicOn = HubFluteBGMPlayer.shared.isEnabled
    @State private var showAboutSheet = false
    @State private var activeAnchorIndex: Int = 0

    var body: some View {
        GeometryReader { geo in
            let isCompactH = geo.size.height < 460
            let hPad = max(16, min(36, geo.size.width * 0.034))
            let cardSpacing: CGFloat = isCompactH ? 12 : 18
            let totalUsableW = max(320, geo.size.width - hPad * 2)
            // Giữ kích thước thẻ game CỐ ĐỊNH to đẹp chuẩn 3 thẻ + hé mép thẻ thứ 4 (không bị thu nhỏ khi thêm nhiều game mới!)
            let cardWidth: CGFloat = isCompactH
                ? max(190, min(232, floor((totalUsableW - cardSpacing * 1.6) / 2.55)))
                : max(240, min(304, floor((totalUsableW - cardSpacing * 2.0) / 3.25)))
            let cardHeight = max(180, min(geo.size.height * (isCompactH ? 0.62 : 0.65), isCompactH ? 245 : 445))
            let totalGames = FolkGameDestination.allCases.count

            VStack(spacing: isCompactH ? 8 : 14) {
                // Header: Huy hiệu + Tiêu đề Sân Đình + Nhạc sáo trúc + Thông tin
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("TUYỂN TẬP TRÒ CHƠI DÂN GIAN VIỆT NAM")
                            .font(.system(size: isCompactH ? 9.5 : 11.5, weight: .bold, design: .serif))
                            .tracking(1.8)
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3.5)
                            .background(
                                Capsule()
                                    .fill(FolkTheme.darkWood.opacity(0.84))
                                    .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.7), lineWidth: 1))
                            )

                        Text("Sân Đình Quê Việt")
                            .font(.system(size: isCompactH ? 26 : 40, weight: .black, design: .serif))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [FolkTheme.brightGold, FolkTheme.parchment, FolkTheme.warmGold],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: FolkTheme.darkWood.opacity(0.95), radius: 2, y: 3)
                            .shadow(color: Color.black.opacity(0.6), radius: 10, y: 5)
                    }

                    Spacer(minLength: 8)

                    HStack(spacing: 7) {
                        // Nút xem nhanh Lịch Âm hôm nay ngay tại thanh tiêu đề Sảnh Chính
                        let todayLunar = VietnameseLunarCalendar.dayInfo(for: todaySolar)
                        Button {
                            HubFluteBGMPlayer.shared.playUITap()
                            onSelectGame(.lichAm)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "calendar")
                                Text(isCompactH ? todayLunar.lunar.shortBadgeText : "\(todayLunar.lunar.shortBadgeText) • \(todayLunar.yearCanChi)")
                            }
                            .font(.system(size: isCompactH ? 11 : 12, weight: .bold))
                            .foregroundStyle(FolkTheme.brightGold)
                            .padding(.horizontal, isCompactH ? 10 : 12)
                            .frame(minHeight: 36)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .primaryRed))
                        .accessibilityLabel("Mở Lịch Âm Việt Nam")

                        if isMusicOn {
                            Button {
                                HubFluteBGMPlayer.shared.playUITap()
                                HubFluteBGMPlayer.shared.playNextRandomMelody()
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "shuffle")
                                    if !isCompactH { Text("Đổi sáo") }
                                }
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(FolkTheme.parchment)
                                .padding(.horizontal, 11)
                                .frame(minHeight: 36)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
                            .accessibilityLabel("Đổi giai điệu sáo trúc")
                        }

                        Button {
                            isMusicOn.toggle()
                            HubFluteBGMPlayer.shared.isEnabled = isMusicOn
                            HubFluteBGMPlayer.shared.playUITap()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: isMusicOn ? "music.note" : "speaker.slash.fill")
                                Text(isMusicOn ? "Sáo trúc" : "Tắt nhạc")
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(isMusicOn ? FolkTheme.brightGold : FolkTheme.parchment.opacity(0.55))
                            .padding(.horizontal, 12)
                            .frame(minHeight: 36)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))

                        Button {
                            HubFluteBGMPlayer.shared.playUITap()
                            showAboutSheet = true
                        } label: {
                            Image(systemName: "info.circle.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(FolkTheme.parchment)
                                .frame(width: 36, height: 36)
                        }
                        .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
                        .accessibilityLabel("Thông tin & Quyền riêng tư")
                    }
                }
                .padding(.horizontal, hPad)

                Spacer(minLength: 0)

                // Dải thẻ game cuộn ngang mượt mà kiểu Casual Carousel (giữ nguyên kích thước to đẹp kể cả khi mở rộng thêm nhiều game!)
                ScrollViewReader { scrollProxy in
                    ZStack {
                        ScrollView(.horizontal, showsIndicators: false) {
                            gameCardsRow(cardWidth: cardWidth, cardHeight: cardHeight, cardSpacing: cardSpacing, compact: isCompactH)
                                .padding(.horizontal, hPad)
                                .padding(.vertical, 10)
                        }
                        .frame(width: geo.size.width, height: cardHeight + 20, alignment: .center)

                        // Hai nút lướt nhanh Trái / Phải tinh tế ở mép màn hình (hỗ trợ cả vuốt tay lẫn bấm mũi tên)
                        HStack {
                            Button {
                                HubFluteBGMPlayer.shared.playUITap()
                                let targetIdx = max(0, activeAnchorIndex - 2)
                                activeAnchorIndex = targetIdx
                                withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
                                    scrollProxy.scrollTo(FolkGameDestination.allCases[targetIdx], anchor: .leading)
                                }
                            } label: {
                                Image(systemName: "chevron.left")
                                    .font(.system(size: isCompactH ? 13 : 16, weight: .black))
                                    .foregroundStyle(FolkTheme.brightGold)
                                    .frame(width: isCompactH ? 30 : 38, height: isCompactH ? 30 : 38)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
                            .opacity(0.86)
                            .accessibilityLabel("Cuộn sang trái")

                            Spacer()

                            Button {
                                HubFluteBGMPlayer.shared.playUITap()
                                let nextIdx = activeAnchorIndex == 0 ? min(3, totalGames - 1) : min(totalGames - 1, activeAnchorIndex + 2)
                                activeAnchorIndex = nextIdx
                                withAnimation(.spring(response: 0.36, dampingFraction: 0.82)) {
                                    scrollProxy.scrollTo(FolkGameDestination.allCases[nextIdx], anchor: .trailing)
                                }
                            } label: {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: isCompactH ? 13 : 16, weight: .black))
                                    .foregroundStyle(FolkTheme.brightGold)
                                    .frame(width: isCompactH ? 30 : 38, height: isCompactH ? 30 : 38)
                            }
                            .buttonStyle(FolkActionButtonStyle(variant: .subtlePill))
                            .opacity(0.86)
                            .accessibilityLabel("Cuộn sang phải xem thêm game")
                        }
                        .padding(.horizontal, max(6, hPad * 0.35))
                    }
                }

                Spacer(minLength: 0)

                // Footer gọn gàng
                HStack(spacing: 7) {
                    Image(systemName: "hand.draw.fill").foregroundStyle(FolkTheme.warmGold).font(.system(size: 11))
                    Text("Vuốt ngang để khám phá Lịch Âm Việt Nam & \(max(1, totalGames - 1)) trò chơi dân gian • 100% Ngoại tuyến")
                        .font(.system(size: isCompactH ? 10 : 12, weight: .semibold))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.88))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(FolkTheme.darkWood.opacity(0.78))
                        .overlay(Capsule().strokeBorder(FolkTheme.warmGold.opacity(0.35), lineWidth: 0.9))
                )
                .padding(.horizontal, hPad)
            }
            .padding(.vertical, isCompactH ? 10 : 18)
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .background {
            ZStack {
                Image("oaq_bg_menu")
                    .resizable()
                    .scaledToFill()
                LinearGradient(
                    colors: [Color.black.opacity(0.42), Color.black.opacity(0.28), Color.black.opacity(0.55)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .clipped()
            .ignoresSafeArea()
        }
        .onAppear {
            isMusicOn = HubFluteBGMPlayer.shared.isEnabled
            refreshTodayIfNeeded()
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                refreshTodayIfNeeded()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            refreshTodayIfNeeded()
        }
        #if os(iOS)
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            refreshTodayIfNeeded()
        }
        #endif
        .sheet(isPresented: $showAboutSheet) {
            HubAboutSheetView()
        }
        .statusBarHidden(true)
    }

    private func refreshTodayIfNeeded() {
        let freshToday = SolarDate.from(date: Date())
        if freshToday != todaySolar {
            todaySolar = freshToday
        }
    }

    private func gameCardsRow(
        cardWidth: CGFloat,
        cardHeight: CGFloat,
        cardSpacing: CGFloat,
        compact: Bool
    ) -> some View {
        HStack(spacing: cardSpacing) {
            let todayInfo = VietnameseLunarCalendar.dayInfo(for: todaySolar)
            gameCard(
                title: "Lịch Âm Việt",
                subtitle: "Lịch Bloc lật tờ • Giờ tốt • Gadget màn hình",
                tag: "Lịch Vạn Niên & Widget",
                bgAsset: "oaq_bg_menu",
                ctaTitle: "Mở Lịch",
                ctaIcon: "calendar",
                width: cardWidth,
                height: cardHeight,
                compact: compact,
                preview: {
                    LunarMiniBlocPreview(dayInfo: todayInfo, compact: compact)
                }
            ) {
                HubFluteBGMPlayer.shared.playUITap()
                onSelectGame(.lichAm)
            }
            .id(FolkGameDestination.lichAm)

            gameCard(
                title: "Ô Ăn Quan",
                subtitle: "Bốc rải sỏi • Ăn Quan • Bán ruộng",
                tag: "Máy & 2 Người",
                bgAsset: "oaq_bg_menu",
                width: cardWidth,
                height: cardHeight,
                compact: compact,
                preview: {
                    HStack(spacing: 5) {
                        QuanStoneView(size: compact ? 24 : 32, isGlowing: true)
                        HStack(spacing: -4) {
                            DanPebbleView(seed: 1, size: compact ? 11 : 15)
                            DanPebbleView(seed: 2, size: compact ? 12 : 16)
                            DanPebbleView(seed: 3, size: compact ? 10 : 14)
                        }
                    }
                }
            ) {
                HubFluteBGMPlayer.shared.playUITap()
                onSelectGame(.oAnQuan)
            }
            .id(FolkGameDestination.oAnQuan)

            gameCard(
                title: "Bầu Cua",
                subtitle: "Đậy nắp • Xóc bát • Nặn bát",
                tag: "Thuần Dân Gian",
                bgAsset: "bc_bg_menu",
                width: cardWidth,
                height: cardHeight,
                compact: compact,
                preview: {
                    HStack(spacing: 4) {
                        ForEach([Mascot.bau, Mascot.cua, Mascot.ca]) { m in
                            Image(m.assetName)
                                .resizable()
                                .scaledToFill()
                                .frame(width: compact ? 24 : 32, height: compact ? 24 : 32)
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(FolkTheme.brightGold, lineWidth: 1.2))
                        }
                    }
                }
            ) {
                HubFluteBGMPlayer.shared.playUITap()
                onSelectGame(.bauCua)
            }
            .id(FolkGameDestination.bauCua)

            gameCard(
                title: "Tiến Lên",
                subtitle: "3♠ đi trước • Sảnh 4 lá • Chặt heo",
                tag: "Bàn 4 Người AI",
                bgAsset: "tl_bg_menu",
                width: cardWidth,
                height: cardHeight,
                compact: compact,
                preview: {
                    HStack(spacing: -10) {
                        PlayingCardView(card: Card(rank: .three, suit: .spades), width: compact ? 24 : 32)
                            .rotationEffect(.degrees(-10))
                        PlayingCardView(card: Card(rank: .two, suit: .hearts), width: compact ? 24 : 32)
                            .rotationEffect(.degrees(10))
                    }
                }
            ) {
                HubFluteBGMPlayer.shared.playUITap()
                onSelectGame(.tienLen)
            }
            .id(FolkGameDestination.tienLen)

            gameCard(
                title: "Mậu Binh",
                subtitle: "Xếp 3 chi 3–5–5 • So từng chi • Sập làng",
                tag: "Bàn 4 Người AI",
                bgAsset: "mb_bg_menu",
                width: cardWidth,
                height: cardHeight,
                compact: compact,
                preview: {
                    HStack(spacing: -10) {
                        MBPlayingCardView(card: MBCard(rank: .queen, suit: .hearts), width: compact ? 23 : 30)
                            .rotationEffect(.degrees(-12))
                        MBPlayingCardView(card: MBCard(rank: .king, suit: .hearts), width: compact ? 23 : 30)
                            .offset(y: -3)
                        MBPlayingCardView(card: MBCard(rank: .ace, suit: .hearts), width: compact ? 23 : 30, isHighlighted: true)
                            .rotationEffect(.degrees(12))
                    }
                }
            ) {
                HubFluteBGMPlayer.shared.playUITap()
                onSelectGame(.mauBinh)
            }
            .id(FolkGameDestination.mauBinh)

            gameCard(
                title: "Cờ Cá Ngựa",
                subtitle: "Đổ 1 & 6 • Đá ngựa • Bậc 1→6",
                tag: "Máy & 2–4 Người",
                bgAsset: "cn_bg_menu",
                width: cardWidth,
                height: cardHeight,
                compact: compact,
                preview: {
                    HStack(spacing: 4) {
                        CNMiniHorseIcon(color: .red, size: compact ? 22 : 28)
                        CNMiniHorseIcon(color: .yellow, size: compact ? 22 : 28)
                        CNMiniHorseIcon(color: .green, size: compact ? 22 : 28)
                        CNDiceView(value: 6, size: compact ? 21 : 27, spinCount: 0, isRolling: false, isHighlightedForTap: false)
                    }
                }
            ) {
                HubFluteBGMPlayer.shared.playUITap()
                onSelectGame(.coCaNgua)
            }
            .id(FolkGameDestination.coCaNgua)

            gameCard(
                title: "Cờ Tướng",
                subtitle: "Gỗ chạm Hán/Việt • Gợi ý • Kỳ phổ",
                tag: "AI 3 Cấp & 2 Người",
                bgAsset: "ct_bg_menu",
                width: cardWidth,
                height: cardHeight,
                compact: compact,
                preview: {
                    HStack(spacing: 4) {
                        CTMiniPieceView(side: .red, type: .general, size: compact ? 24 : 32)
                        CTMiniPieceView(side: .black, type: .general, size: compact ? 24 : 32)
                        CTMiniPieceView(side: .red, type: .chariot, size: compact ? 22 : 29)
                    }
                }
            ) {
                HubFluteBGMPlayer.shared.playUITap()
                onSelectGame(.coTuong)
            }
            .id(FolkGameDestination.coTuong)

            gameCard(
                title: "Lô Tô",
                subtitle: "Giấy dò 9×9 • Bốc số 1–90 • Hô KINH!",
                tag: "2–8 Người • Gia Đình",
                bgAsset: "lt_bg_menu",
                width: cardWidth,
                height: cardHeight,
                compact: compact,
                preview: {
                    LTMiniTokensPreview(tokenSize: compact ? 25 : 33)
                }
            ) {
                HubFluteBGMPlayer.shared.playUITap()
                onSelectGame(.loTo)
            }
            .id(FolkGameDestination.loTo)

            gameCard(
                title: "Đập Niêu Đất",
                subtitle: "Vung gậy tre • Săn Niêu Vàng • Quà tuổi thơ",
                tag: "Cho Bé & Gia Đình",
                bgAsset: "dn_bg_menu",
                width: cardWidth,
                height: cardHeight,
                compact: compact,
                preview: {
                    DNMiniPotPreview(potSize: compact ? 25 : 33)
                }
            ) {
                HubFluteBGMPlayer.shared.playUITap()
                onSelectGame(.dapNieu)
            }
            .id(FolkGameDestination.dapNieu)
        }
    }

    private func gameCard<Preview: View>(
        title: String,
        subtitle: String,
        tag: String,
        bgAsset: String,
        ctaTitle: String = "Vào Chơi",
        ctaIcon: String = "play.fill",
        width: CGFloat,
        height: CGFloat,
        compact: Bool,
        @ViewBuilder preview: () -> Preview,
        action: @escaping () -> Void
    ) -> some View {
        let footerH: CGFloat = compact ? 86 : 118
        let coverH = max(80, height - footerH)

        return Button(action: action) {
            VStack(spacing: 0) {
                // Phần ảnh bìa đặt trong .background có khung cố định + .clipped() -> KHÔNG BAO GIỜ tràn khung hay chiếm chạm!
                VStack(spacing: compact ? 6 : 10) {
                    Text(tag)
                        .font(.system(size: compact ? 9.5 : 11, weight: .bold))
                        .foregroundStyle(FolkTheme.brightGold)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(FolkTheme.lacquerRed.opacity(0.92))
                                .overlay(Capsule().strokeBorder(FolkTheme.brightGold.opacity(0.8), lineWidth: 0.9))
                        )

                    Spacer(minLength: 2)

                    preview()
                        .shadow(color: Color.black.opacity(0.5), radius: 6, y: 3)

                    Spacer(minLength: 2)
                }
                .padding(compact ? 8 : 12)
                .frame(width: width, height: coverH)
                .background {
                    ZStack {
                        Image(bgAsset)
                            .resizable()
                            .scaledToFill()
                            .frame(width: width, height: coverH)
                            .clipped()
                        LinearGradient(
                            colors: [Color.black.opacity(0.18), Color.black.opacity(0.58)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .allowsHitTesting(false)
                }
                .clipped()

                // Phần chân thẻ gỗ sơn mài
                VStack(spacing: compact ? 4 : 7) {
                    Text(title)
                        .font(.system(size: compact ? 17 : 23, weight: .black, design: .serif))
                        .foregroundStyle(FolkTheme.brightGold)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text(subtitle)
                        .font(.system(size: compact ? 9.5 : 11.5, weight: .medium))
                        .foregroundStyle(FolkTheme.parchment.opacity(0.88))
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)

                    HStack(spacing: 5) {
                        Image(systemName: ctaIcon).font(.system(size: 10, weight: .bold))
                        Text(ctaTitle)
                            .font(.system(size: compact ? 11.5 : 13.5, weight: .bold, design: .serif))
                    }
                    .foregroundStyle(FolkTheme.brightGold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, compact ? 6 : 8)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(FolkTheme.lacquerButtonGradient)
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 1.2))
                    )
                }
                .padding(.horizontal, compact ? 9 : 13)
                .padding(.vertical, compact ? 8 : 11)
                .frame(width: width, height: footerH)
                .background(FolkTheme.darkWood.opacity(0.96))
            }
            .frame(width: width, height: height)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(FolkTheme.goldBorderGradient, lineWidth: 2.2)
            )
            .shadow(color: Color.black.opacity(0.55), radius: 12, y: 6)
        }
        .buttonStyle(HubGameCardButtonStyle())
        .accessibilityLabel("Mở trò chơi \(title)")
    }
}

/// Trang thông tin tuyển tập & quyền riêng tư ngay tại Sảnh Chính (hỗ trợ kiểm duyệt Apple App Store).
private struct HubAboutSheetView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Tuyển Tập Văn Hóa & Trò Chơi Dân Gian Việt Nam") {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Dân Gian Việt — Lịch Âm & 8 Trò Chơi Dân Gian")
                            .font(.headline)
                        Text("Gìn giữ nét đẹp sân đình xưa với Lịch Âm Việt Nam (hỗ trợ Gadget lật tờ lịch ngoài màn hình chính), Ô Ăn Quan, Bầu Cua, Tiến Lên Miền Nam, Mậu Binh, Cờ Cá Ngựa, Cờ Tướng, Lô Tô và Đập Niêu Đất trong một không gian chiếu cói, gạch đỏ, gỗ sơn mài và tiếng sáo trúc êm dịu.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section("Quyền Riêng Tư & An Toàn") {
                    Label("Hoạt động 100% ngoại tuyến (Offline)", systemImage: "wifi.slash")
                    Label("Không quảng cáo, không theo dõi người dùng", systemImage: "hand.raised.fill")
                    Label("Không nạp tiền thật, không mua hàng trong app", systemImage: "checkmark.shield.fill")
                    Text("Mọi tùy chọn cài đặt chỉ lưu cục bộ qua UserDefaults ngay trên thiết bị và bị xóa hoàn toàn khi gỡ ứng dụng.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Phiên Bản") {
                    HStack {
                        Text("Phiên bản ứng dụng")
                        Spacer()
                        Text(versionString)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .tint(FolkTheme.lacquerRed)
            .navigationTitle("Giới Thiệu & Quyền Riêng Tư")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") { dismiss() }
                        .fontWeight(.bold)
                }
            }
        }
    }

    private var versionString: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }
}
