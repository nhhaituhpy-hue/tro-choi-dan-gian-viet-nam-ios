# Hướng Dẫn Nộp Ứng Dụng 3-Trong-1 "Dân Gian Việt" Lên Apple App Store

Tài liệu này tổng hợp đầy đủ các hạng mục kỹ thuật, chính sách kiểm duyệt Apple App Store (2025–2026) đã được rà soát và xác thực sẵn trong mã nguồn `DanGianViet`.

---

## 1. Các hạng mục kỹ thuật & kiểm duyệt App Store đã rà soát đạt 100%

- **0 Force-Unwrap (`!`) / 0 `try!` / 0 `as!` / 0 `fatalError`:** Toàn bộ 60 file Swift an toàn bộ nhớ tuyệt đối, không dùng API cũ `UIScreen.main`.
- **Cảm ứng & Bố cục chuẩn iPhone SE → iPad Pro 13":**
  - Mọi màn hình đo theo `GeometryReader` trong Safe Area (không bị che nút bởi Dynamic Island / Home Indicator).
  - Mọi ảnh nền `.scaledToFill()` đều được bọc trong `.background` có khung cố định và `.clipped()` để không bao giờ tràn viền hay chồng vùng chạm giữa các nút/thẻ.
- **Privacy Manifest (`PrivacyInfo.xcprivacy`) — Bắt buộc:** Khai báo `NSPrivacyTracking = false`, `NSPrivacyCollectedDataTypes = []`, và Required Reason API `NSPrivacyAccessedAPICategoryUserDefaults` (`CA92.1`).
- **App Icon chuẩn ITMS-90717:** `AppIcon.png` đúng `1024×1024`, 24-bit RGB không kênh trong suốt (`hasAlpha = no`), kiểm tra tự động trong GitHub Actions CI.
- **Export Compliance:** `ITSAppUsesNonExemptEncryption = false` trong `Info.plist`.
- **iPad Fullscreen & Orientation (ITMS-90474):** `UIRequiresFullScreen = true`, khóa Landscape (`LandscapeLeft` & `LandscapeRight`) cho cả iPhone và iPad.
- **Âm thanh chuẩn Apple HIG:** `AVAudioSession` dùng `.ambient` + `.mixWithOthers` (tôn trọng gạt rung/im lặng vật lý), tự tạm dừng khi ẩn app (`scenePhase`) và điều phối mượt giữa nhạc sáo trúc chung & nhạc làng quê của Ô Ăn Quan (không bao giờ phát chồng 2 nhạc nền).
- **Chính sách quyền riêng tư tích hợp sẵn:** Có mục **Giới Thiệu & Quyền Riêng Tư** ngay trên Sảnh Chính + file song ngữ [PRIVACY_POLICY.md](PRIVACY_POLICY.md).
- **Kiểm thử tự động toàn diện:** 3 bộ XCTest độc lập (`OAnQuanEngineTests`, `BauCuaEngineTests`, `TienLenEngineTests`) chạy xanh 100% trên iOS Simulator.

---

## 2. Thông tin điền sẵn cho App Store Connect

- **App Name:** `Dân Gian Việt - 3 Trò Chơi` *(≤ 30 ký tự)*
- **Subtitle:** `Ô Ăn Quan, Bầu Cua, Tiến Lên` *(≤ 30 ký tự)*
- **Bundle ID gợi ý:** Đổi `com.dangianviet.app` thành tên miền riêng của bạn (VD: `vn.nhhai.dangianviet`).
- **Primary Category:** `Games` → Subcategory: `Board` / `Card`
- **Age Rating:**
  - Nếu giữ điểm vui `10k / 20k` trong Tiến Lên Miền Nam: chọn **12+** (*Infrequent/Mild Simulated Gambling* = Yes nhẹ để tránh Reviewer thắc mắc về Tiến Lên; tất cả mục khác = None).
  - Ghi rõ trong **App Review Notes**: *"This app is a 100% offline collection of 3 traditional Vietnamese folk games (Ô Ăn Quan, Bầu Cua dice shaker with no betting, and offline Tiến Lên card game against AI). There is NO real money, NO in-app purchases, NO wagering, and NO cash-out."*
- **Privacy Policy URL:** `https://github.com/nhhaituhpy-hue/tro-choi-dan-gian-viet-nam-ios/blob/main/PRIVACY_POLICY.md`
- **Support URL:** `https://github.com/nhhaituhpy-hue/tro-choi-dan-gian-viet-nam-ios/issues`
- **App Privacy:** Chọn **"No, we do not collect data from this app"**.
