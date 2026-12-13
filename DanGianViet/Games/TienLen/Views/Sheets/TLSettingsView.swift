import SwiftUI

struct TLSettingsView: View {
    @ObservedObject var settings: TLSettingsStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Nhạc Sáo Trúc & Âm Thanh") {
                    Toggle("Nhạc sáo trúc không lời (đổi giai điệu ngẫu nhiên)", isOn: $settings.musicEnabled)
                    if settings.musicEnabled {
                        Picker("Âm lượng sáo trúc", selection: $settings.musicVolume) {
                            ForEach(MusicVolumeLevel.allCases) { level in
                                Text(level.displayName).tag(level)
                            }
                        }
                        .pickerStyle(.segmented)

                        Button {
                            TLSoundManager.shared.play(.uiTap, volume: 0.6)
                            TLSoundManager.shared.playNextRandomMelody()
                        } label: {
                            Label("Đổi sang giai điệu sáo trúc khác", systemImage: "shuffle")
                        }
                    }
                    Toggle("Hiệu ứng đánh bài & trống chiêng chặt heo", isOn: $settings.soundEnabled)
                    Toggle("Lồng tiếng các pha đặc biệt (Chặt heo, Tới trắng)", isOn: $settings.voiceEnabled)
                    Toggle("Phản hồi rung (Haptics)", isOn: $settings.hapticsEnabled)
                }

                Section("Người chơi") {
                    HStack {
                        Text("Tên của bạn")
                            .foregroundStyle(.secondary)
                        Spacer()
                        TextField("Bạn", text: $settings.playerName)
                            .multilineTextAlignment(.trailing)
                    }
                }

                Section("Thông tin & Quyền riêng tư") {
                    HStack {
                        Text("Phiên bản")
                        Spacer()
                        Text(appVersionString).foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("100% Ngoại tuyến • Không tiền thật")
                            .font(.subheadline.weight(.semibold))
                        Text("Tiến Lên Miền Nam hoạt động hoàn toàn ngoại tuyến, không nạp tiền thật, không quảng cáo và không thu thập dữ liệu cá nhân.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section {
                    Button("Khôi phục cài đặt mặc định", role: .destructive) {
                        settings.resetDefaults()
                    }
                }
            }
            .tint(FolkTheme.lacquerRed)
            .navigationTitle("Cài Đặt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Xong") {
                        TLSoundManager.shared.play(.uiTap, volume: 0.6)
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }

    private var appVersionString: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(v) (\(b))"
    }
}
