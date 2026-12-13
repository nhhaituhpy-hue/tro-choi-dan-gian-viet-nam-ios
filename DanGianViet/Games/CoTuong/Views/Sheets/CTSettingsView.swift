import SwiftUI

/// Cài đặt kiểu chữ quân cờ, đồng hồ thời gian và âm thanh cho Cờ Tướng.
struct CTSettingsView: View {
    @ObservedObject var settings: CTSettingsStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Quân Cờ & Thời Gian") {
                    Picker("Kiểu chữ trên quân cờ", selection: $settings.pieceScriptStyle) {
                        ForEach(CTPieceScriptStyle.allCases) { style in
                            Text(style.displayName).tag(style)
                        }
                    }

                    Picker("Đồng hồ mỗi ván", selection: $settings.timeControl) {
                        ForEach(CTTimeControl.allCases) { tc in
                            Text(tc.displayName).tag(tc)
                        }
                    }
                    Text("Thay đổi đồng hồ sẽ áp dụng khi bạn bắt đầu ván cờ mới.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Âm Thanh & Nhạc Nền") {
                    Toggle("Tiếng quân cờ gỗ & Chiếu Tướng", isOn: $settings.soundEnabled)
                    Toggle("Lời hô (Chiếu Tướng, Chiếu Bí, Hòa Cờ)", isOn: $settings.voiceEnabled)
                    Toggle("Nhạc nền Sáo Trúc dân gian", isOn: $settings.musicEnabled)
                    if settings.musicEnabled {
                        Picker("Âm lượng Sáo Trúc", selection: $settings.musicVolume) {
                            ForEach(MusicVolumeLevel.allCases) { level in
                                Text(level.displayName).tag(level)
                            }
                        }
                        Button {
                            CTSoundManager.shared.playNextRandomMelody()
                        } label: {
                            Label("Đổi giai điệu Sáo Trúc ngẫu nhiên", systemImage: "shuffle")
                        }
                    }
                    Toggle("Rung phản hồi (Haptics)", isOn: $settings.hapticsEnabled)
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
            .navigationTitle("Cài Đặt Cờ Tướng")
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
