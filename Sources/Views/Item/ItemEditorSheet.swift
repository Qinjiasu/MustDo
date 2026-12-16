import SwiftUI

/// 单项设置：提醒间隔、连环次数、是否参与连环提醒、留证与隐藏 / 删除。
struct ItemEditorSheet: View {
    let itemID: String
    let dayKey: String
    var onClose: () -> Void
    var onOpenProof: (String) -> Void
    var onPaywall: (String) -> Void

    @EnvironmentObject private var store: MustDoStore
    @EnvironmentObject private var storeManager: StoreManager

    @State private var showHideConfirm = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SheetHeader(title: item?.name ?? "提醒设置", onClose: onClose)

                if let item {
                    let config = store.config(for: item)

                    Text("提醒只对这一项生效：到点后按这个节奏连环响，直到你打勾。iOS 用系统本地通知，锁屏也能响。")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)

                    fieldLabel("提醒间隔")
                    ChoiceChips(options: intervalOptions, selected: config.intervalMinutes) { value in
                        var next = config
                        next.intervalMinutes = value
                        if !next.isOn {
                            next.isOn = true
                            if item.intervalMinutes == 0, next.times == 0 {
                                next.times = 3
                            }
                        }
                        store.updateConfig(next, for: item.id)
                    }

                    fieldLabel("连环次数")
                    if storeManager.isPro {
                        ChoiceChips(options: timesOptions, selected: config.times) { value in
                            var next = config
                            next.times = value
                            if !next.isOn {
                                next.isOn = true
                            }
                            if next.intervalMinutes < 1 {
                                next.intervalMinutes = 3
                            }
                            store.updateConfig(next, for: item.id)
                        }
                    } else {
                        ChoiceChips(options: [.init(value: 1, label: "单次")], selected: 1) { _ in }
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 10, weight: .bold))
                                .padding(.top, 2)
                            VStack(alignment: .leading, spacing: 4) {
                                Text("免费版每项只响 1 次；连环高密度（3 / 5 / 10 次或一直响）是 Pro 功能。")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(Theme.muted)
                                    .fixedSize(horizontal: false, vertical: true)
                                Button {
                                    onPaywall("解锁连环高密度通知")
                                } label: {
                                    Text("升级 Pro · ¥8.00 / $0.99 终身版")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(Theme.brass)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    fieldLabel("这一项")
                    ToggleRow(title: "参与连环提醒",
                              detail: "关掉后这一项不会响，但今天仍要勾",
                              isOn: config.isOn) { isOn in
                        var next = config
                        next.isOn = isOn
                        if isOn {
                            if next.intervalMinutes < 1 { next.intervalMinutes = 3 }
                            if item.intervalMinutes == 0, next.times == 0 { next.times = 3 }
                        }
                        store.updateConfig(next, for: item.id)
                    }

                    Button {
                        if storeManager.isPro {
                            onOpenProof(item.id)
                        } else {
                            onPaywall("解锁拍照 / 水印留证")
                        }
                    } label: {
                        OptionRowLabel(
                            icon: "camera.viewfinder",
                            title: store.proofRecord(itemID: item.id, dayKey: dayKey) != nil ? "查看 / 更换凭证" : "拍照留证",
                            detail: storeManager.isPro ? "照片或时间水印凭证只存在这台设备" : "拍照 / 水印留证是 Pro 功能",
                            tint: storeManager.isPro ? Theme.ink2 : Theme.brass
                        )
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 8) {
                        Button(action: onClose) {
                            Text("完成")
                                .font(.system(size: 14.5, weight: .bold))
                                .foregroundStyle(Color.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Theme.ink))
                        }
                        .buttonStyle(.plain)

                        Button {
                            showHideConfirm = true
                        } label: {
                            Text(item.isCustom ? "删除这项" : "隐藏这项")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.seal)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sealSoft))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.top, 4)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 20)
        }
        .background(Theme.card.ignoresSafeArea())
        .alert(alertTitle, isPresented: $showHideConfirm) {
            Button("保留", role: .cancel) {}
            Button(isCustomItem ? "删除" : "隐藏", role: .destructive) {
                store.hideItem(itemID: itemID, dayKey: dayKey)
                onClose()
            }
        } message: {
            Text(alertMessage)
        }
    }

    private var item: CheckItem? {
        store.item(id: itemID)
    }

    private var isCustomItem: Bool {
        item?.isCustom ?? false
    }

    private var alertTitle: String {
        isCustomItem ? "删除这项？" : "隐藏这项？"
    }

    private var alertMessage: String {
        let name = item?.name ?? ""
        if isCustomItem {
            return "「\(name)」会从清单里删掉，今天的勾也一起清掉。"
        }
        return "「\(name)」不再出现在每日清单里，之后可以在设置里恢复。"
    }

    private var intervalOptions: [ChoiceChips.ChoiceOption] {
        ReminderValues.intervals.map { ChoiceChips.ChoiceOption(value: $0, label: "\($0) 分钟") }
    }

    private var timesOptions: [ChoiceChips.ChoiceOption] {
        ReminderValues.times.map { ChoiceChips.ChoiceOption(value: $0, label: $0 == 0 ? "一直响" : "\($0) 次") }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .tracking(1.2)
            .foregroundStyle(Theme.muted)
    }
}
