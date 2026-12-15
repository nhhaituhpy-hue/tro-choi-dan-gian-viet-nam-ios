import SwiftUI

/// Cài đặt Đập Niêu Đất Hội Làng: âm thanh, giọng khen tiếng Việt, nhạc sáo trúc, tên người chơi & 2 bảng kỷ lục.
struct DNSettingsView: View {
    @ObservedObject var settings: DNSettingsStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Âm Thanh & Cổ Vũ") {
                    Toggle("Hiệu ứng âm thanh (vung gậy, BỐP!, vỡ loảng xoảng)", isOn: $settings.soundEnabled)
                    Toggle("Giọng nữ cổ vũ (mốc 5, 10, 15... & kết thúc ván)", isOn: $settings.voiceEnabled)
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

                Section("Tên Người Chơi (1 & 2 Người)") {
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

                Section("Kỷ Lục Hội Làng (1 Người)") {
                    HStack {
                        Text("Chế độ 3 Mạng")
                        Spacer()
                        Text("\(settings.bestLivesScore) điểm")
                            .fontWeight(.bold)
                            .foregroundStyle(FolkTheme.lacquerRed)
                    }
                    HStack {
                        Text("Chế độ 1 Phút")
                        Spacer()
                        Text("\(settings.bestTimedScore) điểm")
                            .fontWeight(.bold)
                            .foregroundStyle(FolkTheme.lacquerRed)
                    }
                    if settings.bestLivesScore > 0 || settings.bestTimedScore > 0 {
                        Button(role: .destructive) {
                            settings.bestLivesScore = 0
                            settings.bestTimedScore = 0
                        } label: {
                            Text("Xóa cả 2 kỷ lục điểm cao")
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
