import SwiftUI

/// Cài đặt Đập Niêu Đất Hội Làng: âm thanh vỡ niêu, giọng khen tiếng Việt, nhạc sáo trúc, tên người chơi & kỷ lục.
struct DNSettingsView: View {
    @ObservedObject var settings: DNSettingsStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Âm Thanh & Cổ Vũ Cho Bé") {
                    Toggle("Hiệu ứng âm thanh (vung gậy, vỡ niêu, trống hội)", isOn: $settings.soundEnabled)
                    Toggle("Giọng tiếng Việt khen ngợi khi trúng lớn", isOn: $settings.voiceEnabled)
                        .disabled(!settings.soundEnabled)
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
                            DNSoundManager.shared.play(.uiTap, volume: 0.5)
                            DNSoundManager.shared.playNextRandomMelody()
                        } label: {
                            Label("Đổi giai điệu sáo trúc ngẫu nhiên", systemImage: "shuffle")
                        }
                    }
                }

                Section("Tên Người Chơi (Chơi 1 & 2 Người)") {
                    HStack {
                        Text("Người 1")
                            .foregroundStyle(.secondary)
                            .frame(width: 72, alignment: .leading)
                        TextField("Bé", text: $settings.player1Name)
                    }
                    HStack {
                        Text("Người 2")
                            .foregroundStyle(.secondary)
                            .frame(width: 72, alignment: .leading)
                        TextField("Ba / Mẹ", text: $settings.player2Name)
                    }
                }

                Section("Kỷ Lục Hội Làng") {
                    HStack {
                        Text("Điểm cao nhất (1 Người)")
                        Spacer()
                        Text("\(settings.bestSoloScore) điểm")
                            .fontWeight(.bold)
                            .foregroundStyle(FolkTheme.lacquerRed)
                    }
                    if settings.bestSoloScore > 0 {
                        Button(role: .destructive) {
                            settings.bestSoloScore = 0
                        } label: {
                            Text("Xóa kỷ lục điểm cao")
                        }
                    }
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
            .navigationTitle("Cài Đặt Đập Niêu Đất")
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
