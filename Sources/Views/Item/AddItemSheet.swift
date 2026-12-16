import SwiftUI

/// 新增一项核对：名称、分组、提醒间隔与连环次数。
struct AddItemSheet: View {
    let dayKey: String
    var onClose: () -> Void
    var onPaywall: (String) -> Void

    @EnvironmentObject private var store: MustDoStore
    @EnvironmentObject private var storeManager: StoreManager
    @FocusState private var nameFocused: Bool

    @State private var name = ""
    @State private var group: ItemGroup = .mine
    @State private var intervalMinutes = 3
    @State private var times = 3
    @State private var errorText = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SheetHeader(title: "新增一项核对", onClose: onClose)

                Text("写清楚这一项到底要核对什么，越具体越不容易回头怀疑。")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 6) {
                    TextField("例如：拔掉吹风机插头", text: $name)
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.ink)
                        .focused($nameFocused)
                        .submitLabel(.done)
                        .autocorrectionDisabled()
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 11).fill(Theme.card2))
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(nameFocused ? Theme.seal : Theme.rule, lineWidth: 1))
                        .onChange(of: name) { _, newValue in
                            if newValue.count > ReminderValues.nameLimit {
                                name = String(newValue.prefix(ReminderValues.nameLimit))
                            }
                        }
                    if !errorText.isEmpty {
                        Text(errorText)
                            .font(.system(size: 11.5))
                            .foregroundStyle(Theme.seal)
                    }
                }

                fieldLabel("放到哪一组")
                ChoiceChips(options: groupOptions, selected: selectedGroupIndex) { index in
                    if let picked = ItemGroup.allCases[safe: index] {
                        group = picked
                    }
                }

                fieldLabel("提醒间隔")
                ChoiceChips(options: intervalOptions, selected: intervalMinutes) { value in
                    intervalMinutes = value
                }

                fieldLabel("连环次数")
                if storeManager.isPro {
                    ChoiceChips(options: timesOptions, selected: times) { value in
                        times = value
                    }
                } else {
                    ChoiceChips(options: [.init(value: 1, label: "单次")], selected: 1) { _ in }
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 10, weight: .bold))
                            .padding(.top, 2)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("免费版新加项只响 1 次；连环高密度（3 / 5 / 10 次或一直响）与无限自定义项是 Pro 功能。")
                                .font(.system(size: 11.5))
                                .foregroundStyle(Theme.muted)
                                .fixedSize(horizontal: false, vertical: true)
                            Button {
                                onPaywall("解锁无限自定义项与连环高密度通知")
                            } label: {
                                Text("升级 Pro · ¥8.00 / $0.99 终身版")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Theme.brass)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                if !storeManager.isPro {
                    Text("免费版自定义项 \(store.customCount)/\(ReminderValues.freeCustomLimit) 项；Pro 解锁无限自定义项。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(store.customCount >= ReminderValues.freeCustomLimit ? Theme.seal : Theme.muted)
                }

                HStack(spacing: 8) {
                    Button(action: onClose) {
                        Text("取消")
                            .font(.system(size: 14.5, weight: .semibold))
                            .foregroundStyle(Theme.ink2)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card2))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.rule, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button(action: save) {
                        Text("加进清单")
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.seal))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
            .padding(.bottom, 20)
        }
        .background(Theme.card.ignoresSafeArea())
        .onAppear {
            Task { @MainActor in
                try? await Task.sleep(nanoseconds: 350_000_000)
                nameFocused = true
            }
        }
    }

    private func save() {
        let collapsed = name.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        let trimmed = collapsed.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            errorText = "先给它起一个名字"
            return
        }
        if trimmed.count > ReminderValues.nameLimit {
            errorText = "名字最多 \(ReminderValues.nameLimit) 个字"
            return
        }
        if !storeManager.isPro && store.customCount >= ReminderValues.freeCustomLimit {
            onPaywall("解锁无限自定义项")
            return
        }
        let stored = store.addItem(name: trimmed,
                                   group: group,
                                   intervalMinutes: intervalMinutes,
                                   times: storeManager.isPro ? times : 1,
                                   dayKey: dayKey)
        if stored != nil {
            store.postNotice("已加进「\(group.name)」")
            onClose()
        } else {
            errorText = "没加进去，请再试一次"
        }
    }

    private var groupOptions: [ChoiceChips.ChoiceOption] {
        ItemGroup.allCases.enumerated().map { index, item in
            ChoiceChips.ChoiceOption(value: index, label: item.name)
        }
    }

    private var selectedGroupIndex: Int {
        ItemGroup.allCases.firstIndex(of: group) ?? ItemGroup.allCases.count - 1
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

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
