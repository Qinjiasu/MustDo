import SwiftUI
import UIKit

/// 设置：强提醒、系统通知状态、导出今日记录、Pro、已隐藏项与重置。
struct SettingsSheet: View {
    let dayKey: String
    var onClose: () -> Void
    var onUpgrade: () -> Void
    var onPreview: () -> Void

    @EnvironmentObject private var store: MustDoStore
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var scheduler: ReminderScheduler
    @EnvironmentObject private var appearance: AppearanceStore
    @Environment(\.openURL) private var openURL

    @State private var showResetConfirm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SheetHeader(title: "设置", onClose: onClose)

                Text(ledeText)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)

                sectionLabel("强提醒")
                VStack(spacing: 8) {
                    ToggleRow(title: "提示音",
                              detail: "打勾时轻响一下，连环提醒时连响三声",
                              isOn: store.settings.sound) { store.setSound($0) }
                    ToggleRow(title: "触感",
                              detail: "打勾时轻震一下（iPhone 用触感反馈代替振动）",
                              isOn: store.settings.haptic) { store.setHaptic($0) }
                }
                OptionRow(icon: "bolt.fill",
                          title: "强提醒预览",
                          detail: "提示音 + 触感，试一下效果") {
                    store.playPreviewFeedback()
                    onPreview()
                }

                sectionLabel("外观")
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        ForEach(AppAppearance.allCases) { option in
                            Button {
                                appearance.set(option)
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: option.symbol)
                                        .font(.system(size: 14, weight: .semibold))
                                    Text(option.title)
                                        .font(.system(size: 11.5, weight: .medium))
                                }
                                .foregroundStyle(appearance.mode == option ? Color.white : Theme.ink2)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(RoundedRectangle(cornerRadius: 12)
                                    .fill(appearance.mode == option ? Theme.seal : Theme.card2))
                                .overlay(RoundedRectangle(cornerRadius: 12)
                                    .stroke(appearance.mode == option ? Color.clear : Theme.rule, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(appearance.mode == option ? [.isSelected] : [])
                        }
                    }
                    Text("顶栏右上角的太阳 / 月亮也是一键切换；选「跟随系统」就跟着 iPhone 的深浅色走。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                sectionLabel("系统通知")
                notificationSection

                sectionLabel("今日记录")
                VStack(spacing: 8) {
                    ShareLink(item: store.exportText(dayKey: dayKey)) {
                        OptionRowLabel(icon: "square.and.arrow.up",
                                       title: "导出今天的打卡记录",
                                       detail: "存成 .txt，交给系统分享面板（发给自己或留档）",
                                       tint: Theme.ink2)
                    }
                    .buttonStyle(.plain)

                    OptionRow(icon: "arrow.counterclockwise",
                              title: "一键重置今日状态",
                              detail: "清掉今天的勾和凭证，重新走一遍",
                              tint: Theme.seal) {
                        showResetConfirm = true
                    }
                }

                if !store.hiddenItems.isEmpty {
                    sectionLabel("已隐藏")
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 6)], alignment: .leading, spacing: 6) {
                        ForEach(store.hiddenItems) { item in
                            Button {
                                store.restoreItem(itemID: item.id, dayKey: dayKey)
                            } label: {
                                Text("恢复「\(item.name)」")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Theme.ink2)
                                    .lineLimit(1)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .frame(maxWidth: .infinity)
                                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card2))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.rule, lineWidth: 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                sectionLabel("MustDo Pro")
                proCard

                sectionLabel("关于")
                VStack(spacing: 8) {
                    ShareLink(item: shareText) {
                        OptionRowLabel(icon: "square.and.arrow.up",
                                       title: "分享给朋友",
                                       detail: "带上 MustDo 介绍、官网与 𝕏 @Qgg1688，直接发出去",
                                       tint: Theme.brass)
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 10) {
                        Button {
                            openLink("https://qinjiasu.github.io/MustDo/privacy-policy.html")
                        } label: {
                            linkLabel(icon: "hand.raised", title: "隐私政策")
                        }
                        .buttonStyle(.plain)
                        Button {
                            openLink("https://qinjiasu.github.io/MustDo/support.html")
                        } label: {
                            linkLabel(icon: "questionmark.circle", title: "技术支持")
                        }
                        .buttonStyle(.plain)
                    }
                    HStack(spacing: 8) {
                        Text("版本")
                        Spacer()
                        Text(versionText)
                            .font(Theme.mono(12, weight: .semibold))
                    }
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.ink2)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(RoundedRectangle(cornerRadius: 13).fill(Theme.card2))
                    .overlay(RoundedRectangle(cornerRadius: 13).stroke(Theme.rule2, lineWidth: 1))
                }

                Text("MustDo 的打卡时间与凭证只存在这台设备，不上传、不需要账号。连环提醒用系统本地通知（UNUserNotificationCenter），锁屏也会响。")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)

                XFooter()

                Button(action: onClose) {
                    Text("完成")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(RoundedRectangle(cornerRadius: 13).fill(Theme.ink))
                }
                .buttonStyle(.plain)
                .padding(.bottom, 12)
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
        }
        .background(Theme.card.ignoresSafeArea())
        .alert("重置今天？", isPresented: $showResetConfirm) {
            Button("算了", role: .cancel) {}
            Button("清空今天", role: .destructive) {
                store.resetToday(dayKey: dayKey)
            }
        } message: {
            Text("会清掉今天所有的时间章和凭证，记录不能恢复。只是想改一项的话，点那一项左侧的印章就能单独撤销。")
        }
    }

    // MARK: - 分块

    private var ledeText: String {
        let info = store.storageInfo()
        let storageText = info.count > 0
            ? "已存 \(info.count) 张凭证，约 \(max(1, info.bytes / 1024))KB。"
            : "目前还没有凭证。"
        return "提醒音、触感和本机数据都在这里。" + storageText
    }

    private var notificationSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "bell.badge.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.ink2)
                    .frame(width: 22)
                Text("通知权限")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text(scheduler.statusText)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(scheduler.isAuthorized ? Theme.brass : Theme.seal)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 13).fill(Theme.card2))
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(Theme.rule2, lineWidth: 1))

            if scheduler.isAuthorized {
                HStack {
                    Label("已排定的连环通知", systemImage: "calendar.badge.clock")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.ink2)
                    Spacer()
                    Text("\(scheduler.scheduledCount) 条")
                        .font(Theme.mono(13, weight: .semibold))
                        .foregroundStyle(Theme.ink2)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
            } else {
                Button {
                    if scheduler.status == .denied {
                        openSystemSettings()
                    } else {
                        Task {
                            let granted = await scheduler.requestAuthorization()
                            if !granted, scheduler.status == .denied {
                                openSystemSettings()
                            }
                        }
                    }
                } label: {
                    Text(scheduler.status == .denied ? "通知被关掉了，去系统设置打开" : "开启系统通知")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.seal)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sealSoft))
                }
                .buttonStyle(.plain)
            }

            Text("连环提醒是系统本地通知：按每项配置的间隔和次数连环提醒，锁屏也会响；勾选某一项后，这一项的待发通知会自动撤销。")
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var proCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(storeManager.isPro ? "LIFETIME · ACTIVE" : "ONE-TIME · LIFETIME")
                .font(Theme.mono(10, weight: .semibold))
                .tracking(2)
                .foregroundStyle(Theme.proGold.opacity(0.85))

            Text(storeManager.isPro ? "Pro 已解锁" : "免费版 · 最多 \(ReminderValues.freeCustomLimit) 项自定义")
                .font(Theme.display(21))
                .foregroundStyle(Theme.proText)

            Text(storeManager.isPro
                 ? "无限自定义项 · 连环高密度通知 · 拍照 / 水印留证，全部已生效"
                 : "¥8.00 / $0.99 终身版 · 一次买断，解锁无限自定义项、连环高密度通知和拍照 / 水印留证")
                .font(.system(size: 12.5))
                .foregroundStyle(Theme.proText.opacity(0.78))
                .fixedSize(horizontal: false, vertical: true)

            if storeManager.isPro {
                Button {
                    Task { await storeManager.restorePurchases() }
                } label: {
                    Text(storeManager.isPurchasing ? "正在同步…" : "恢复购买")
                        .font(.system(size: 14, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .foregroundStyle(Theme.proText)
                        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.12)))
                }
                .buttonStyle(.plain)
                .disabled(storeManager.isPurchasing)
            } else {
                Button(action: onUpgrade) {
                    Text("解锁 Pro · ¥8.00 / $0.99")
                        .font(.system(size: 15, weight: .heavy))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(Color(hex: "241D14"))
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(LinearGradient(colors: [Theme.proGoldSoft, Theme.proGold],
                                                     startPoint: .top,
                                                     endPoint: .bottom))
                        )
                }
                .buttonStyle(.plain)
            }

            if let error = storeManager.errorMessage {
                Text(error)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.proText.opacity(0.8))
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(LinearGradient(colors: [Theme.proTop, Theme.proBottom],
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
        )
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.proGold.opacity(0.3), lineWidth: 1))
    }

    private func sectionLabel(_ title: String) -> some View {
        Text(title)
            .font(Theme.mono(11, weight: .medium))
            .tracking(1.6)
            .foregroundStyle(Theme.muted)
            .padding(.top, 4)
    }

    private func linkLabel(icon: String, title: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon).font(.system(size: 12, weight: .semibold))
            Text(title).font(.system(size: 13, weight: .semibold))
        }
        .foregroundStyle(Theme.ink2)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card2))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.rule, lineWidth: 1))
    }

    /// 「分享给朋友」发出去的整段介绍：官网与 𝕏 入口都在里面。
    private var shareText: String {
        "MustDo · 强迫症防漏打卡：点一下就盖时间章，出门后不用再回去看。还能设固定 21 天的周期闹钟（换滤芯、浇花、对账、体检都不再靠记），按日期循环，大小月和闰年不会跑偏。\n¥8.00 / $0.99 一次买断 · 零后端 · 零账号 · 数据只在本机\nhttps://qinjiasu.github.io/MustDo/\n𝕏 @Qgg1688"
    }

    private var versionText: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private func openLink(_ address: String) {
        if let url = URL(string: address) {
            openURL(url)
        }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}

/// `ShareLink` 自定义外观用的行样式（与 OptionRow 一致）。
struct OptionRowLabel: View {
    let icon: String
    let title: String
    let detail: String
    var tint: Color = Theme.ink2

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10).fill(Theme.card)
                RoundedRectangle(cornerRadius: 10).stroke(Theme.rule, lineWidth: 1)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .frame(width: 36, height: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(detail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 13).fill(Theme.card2))
        .overlay(RoundedRectangle(cornerRadius: 13).stroke(Theme.rule2, lineWidth: 1))
    }
}
