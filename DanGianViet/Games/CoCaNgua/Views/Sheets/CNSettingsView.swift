import SwiftUI

/// Cài đặt âm thanh, nhạc sáo trúc, rung xúc giác và luật chơi Cờ Cá Ngựa.
struct CNSettingsView: View {
    @ObservedObject var settings: CNSettingsStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Âm Thanh & Nhạc Nền") {
                    Toggle("Hiệu ứng âm thanh (xúc xắc, bước ngựa)", isOn: $settings.soundEnabled)
                    Toggle("Lời hô lễ hội (Đá ngựa, Về chuồng)", isOn: $settings.voiceEnabled)
                    Toggle("Nhạc nền Sáo Trúc dân gian", isOn: $settings.musicEnabled)
                    if settings.musicEnabled {
                        Picker("Âm lượng Sáo Trúc", selection: $settings.musicVolume) {
                            ForEach(MusicVolumeLevel.allCases) { level in
                                Text(level.displayName).tag(level)
                            }
                        }
                        Button {
                            CNSoundManager.shared.playNextRandomMelody()
                        } label: {
                            Label("Đổi giai điệu Sáo Trúc ngẫu nhiên", systemImage: "shuffle")
                        }
                    }
                    Toggle("Rung phản hồi (Haptics)", isOn: $settings.hapticsEnabled)
                }

                Section("Luật Chơi Cờ Cá Ngựa") {
                    Toggle("Xuất chuồng & thêm lượt khi đổ 1 hoặc 6", isOn: $settings.rules.deployOnOneOrSix)
                    Toggle("Thắng khi cả 4 ngựa chiếm đủ bậc 3-4-5-6 (Chuẩn VN)", isOn: $settings.rules.requireTopFourStepsToWin)
                    Text("Tắt tùy chọn trên nếu bạn muốn thắng nhanh ngay khi cả 4 quân vào chuồng ở bất kỳ bậc nào 1–6.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Button(role: .destructive) {
                        settings.resetDefaults()
                    } label: {
                        Label("Khôi phục cài đặt mặc định", systemImage: "arrow.counterclockwise")
                    }
                }
            }
            .tint(FolkTheme.lacquerRed)
            .navigationTitle("Cài Đặt Cờ Cá Ngựa")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") { dismiss() }
                        .fontWeight(.bold)
                }
            }
        }
        .preferredColorScheme(.light)
    }
}
