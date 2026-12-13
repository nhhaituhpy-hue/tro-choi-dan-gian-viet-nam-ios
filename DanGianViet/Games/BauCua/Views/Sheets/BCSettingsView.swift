import SwiftUI

/// Màn hình Cài đặt âm thanh sáo diều vi vu, tiếng bát đĩa, lồng tiếng & hò reo trẻ con, rung haptic và lắc máy.
struct BCSettingsView: View {
    @ObservedObject var settings: BCSettingsStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Nhạc Sáo Trúc & Âm Thanh Hò Reo") {
                    Toggle("Nhạc sáo trúc không lời (đổi giai điệu ngẫu nhiên)", isOn: $settings.musicEnabled)
                    if settings.musicEnabled {
                        Picker("Âm lượng sáo trúc", selection: $settings.musicVolume) {
                            ForEach(MusicVolumeLevel.allCases) { level in
                                Text(level.displayName).tag(level)
                            }
                        }
                        .pickerStyle(.segmented)

                        Button {
                            BCSoundManager.shared.play(.uiTap, volume: 0.6)
                            BCSoundManager.shared.playNextRandomMelody()
                        } label: {
                            Label("Đổi sang giai điệu sáo trúc khác", systemImage: "shuffle")
                        }
                    }
                    Toggle("Hiệu ứng bát sứ, xúc xắc & vỗ tay", isOn: $settings.soundEnabled)
                    Toggle("Lồng tiếng hò reo khi ra 2 mặt / 3 mặt giống nhau", isOn: $settings.voiceEnabled)

                    if settings.voiceEnabled {
                        Button {
                            BCSoundManager.shared.play(.cheerDouble, volume: 0.56)
                            BCSoundManager.shared.playVoice(.doubleCheer, delay: 0.14, volume: 1.0)
                        } label: {
                            Label("Nghe thử tiếng hò reo (2 mặt giống nhau)", systemImage: "waveform.circle.fill")
                        }

                        Button {
                            BCSoundManager.shared.play(.cheerTriple, volume: 0.62)
                            BCSoundManager.shared.playVoice(.tripleCheer, delay: 0.14, volume: 1.0)
                        } label: {
                            Label("Nghe thử tiếng hò reo (3 mặt giống nhau)", systemImage: "party.popper.fill")
                        }
                    }
                }

                Section("Trải nghiệm & Thao tác") {
                    Toggle("Phản hồi rung (Haptics)", isOn: $settings.hapticsEnabled)
                    Toggle("Lắc điện thoại / iPad để xáo bát", isOn: $settings.shakeDeviceEnabled)
                }

                Section("Thông tin & Quyền riêng tư") {
                    HStack {
                        Text("Phiên bản")
                        Spacer()
                        Text(appVersionString)
                            .foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("100% Ngoại tuyến • Thuần Dân Gian • An Toàn 4+")
                            .font(.subheadline.weight(.semibold))
                        Text("Bầu Cua là ứng dụng giải trí dân gian thuần túy, không có tính năng đặt cược hay tiền ảo, không quảng cáo và không thu thập bất kỳ dữ liệu cá nhân nào. Mọi cài đặt chỉ lưu cục bộ trên thiết bị của bạn.")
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
                        BCSoundManager.shared.play(.uiTap, volume: 0.6)
                        dismiss()
                    }
                    .fontWeight(.bold)
                }
            }
        }
    }

    private var appVersionString: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
