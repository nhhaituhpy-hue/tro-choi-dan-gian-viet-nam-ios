import SwiftUI

/// Bảng cài đặt Lô Tô: âm thanh, nhạc sáo trúc, giọng đọc hô số, tốc độ tự bốc & chế độ dò số.
struct LTSettingsView: View {
    @ObservedObject var settings: LTSettingsStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Âm Thanh & Giọng Hô Số") {
                    Toggle("Hiệu ứng âm thanh (xóc túi, đóng dấu, trống Kinh)", isOn: $settings.soundEnabled)
                    Toggle("Giọng tiếng Việt đọc số", isOn: $settings.voiceEnabled)
                        .disabled(!settings.soundEnabled)
                    Toggle("Đọc cả câu rao Lô Tô (thay vì chỉ đọc số)", isOn: $settings.speakRhymesEnabled)
                        .disabled(!settings.soundEnabled || !settings.voiceEnabled)
                    Toggle("Rung nhẹ (Haptics)", isOn: $settings.hapticsEnabled)
                }

                Section("Nhạc Nền Sáo Trúc") {
                    Toggle("Nhạc nền sáo trúc Sân Đình", isOn: $settings.musicEnabled)
                    if settings.musicEnabled {
                        Picker("Âm lượng nhạc nền", selection: $settings.musicVolume) {
                            ForEach(MusicVolumeLevel.allCases) { level in
                                Text(level.displayName).tag(level)
                            }
                        }
                        Button {
                            LTSoundManager.shared.play(.uiTap, volume: 0.5)
                            LTSoundManager.shared.playNextRandomMelody()
                        } label: {
                            Label("Đổi giai điệu sáo trúc ngẫu nhiên", systemImage: "shuffle")
                        }
                    }
                }

                Section("Bốc Số & Dò Giấy") {
                    Picker("Tốc độ Tự Động Bốc", selection: $settings.drawSpeed) {
                        ForEach(LTDrawSpeed.allCases) { speed in
                            Text(speed.displayName).tag(speed)
                        }
                    }

                    Toggle("Tự động đánh dấu số (khi chơi với Máy)", isOn: $settings.autoMarkEnabled)
                    Toggle("Hiển thị câu rao Lô Tô dân gian", isOn: $settings.showRhymesBanner)
                }

                Section {
                    Button(role: .destructive) {
                        settings.resetDefaults()
                    } label: {
                        Text("Khôi phục cài đặt mặc định")
                    }
                }
            }
            .tint(FolkTheme.lacquerRed)
            .navigationTitle("Cài Đặt Lô Tô")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") { dismiss() }
                        .fontWeight(.bold)
                }
            }
        }
    }
}
