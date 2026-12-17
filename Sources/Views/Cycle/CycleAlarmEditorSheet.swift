import SwiftUI

/// 新建 / 编辑一个周期闹钟：名称、起始日期、提醒时间与间隔天数。
struct CycleAlarmEditorSheet: View {
    let editing: CycleAlarm?

    var onClose: () -> Void
    var onSaved: (CycleAlarm) -> Void
    var onDeleted: (CycleAlarm) -> Void
    var onPaywall: (String) -> Void

    @EnvironmentObject private var cycleStore: CycleAlarmStore
    @EnvironmentObject private var storeManager: StoreManager

    @FocusState private var titleFocused: Bool

    @State private var title: String
    @State private var startDate: Date
    @State private var timeOfDay: Date
    @State private var interval: Int
    @State private var intervalText: String
    @State private var errorText = ""
    @State private var showDeleteConfirm = false

    init(editing: CycleAlarm?,
         onClose: @escaping () -> Void,
         onSaved: @escaping (CycleAlarm) -> Void,
         onDeleted: @escaping (CycleAlarm) -> Void,
         onPaywall: @escaping (String) -> Void) {
        self.editing = editing
        self.onClose = onClose
        self.onSaved = onSaved
        self.onDeleted = onDeleted
        self.onPaywall = onPaywall

        let base = editing
        let calendar = DateText.calendar
        let hour = base?.hour ?? 9
        let minute = base?.minute ?? 0
        let time = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: Date()) ?? Date()
        let days = base?.intervalDays ?? CycleAlarm.defaultInterval

        _title = State(initialValue: base?.title ?? "")
        _startDate = State(initialValue: base?.startDate ?? Date())
        _timeOfDay = State(initialValue: time)
        _interval = State(initialValue: days)
        _intervalText = State(initialValue: "\(days)")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SheetHeader(title: editing == nil ? "新建周期闹钟" : "编辑周期闹钟", onClose: onClose)

                Text("按日历天算：从起始日那天起，每 \(interval) 天一期，提醒时间是当天的 \(timeText)。")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 6) {
                    TextField("例如：换净水器滤芯", text: $title)
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.ink)
                        .focused($titleFocused)
                        .submitLabel(.done)
                        .autocorrectionDisabled()
                        .padding(.horizontal, 12)
                        .padding(.vertical, 12)
                        .background(RoundedRectangle(cornerRadius: 11).fill(Theme.card2))
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(titleFocused ? Theme.seal : Theme.rule, lineWidth: 1))
                        .onChange(of: title) { _, newValue in
                            if newValue.count > CycleAlarm.titleLimit {
                                title = String(newValue.prefix(CycleAlarm.titleLimit))
                            }
                        }
                    if !errorText.isEmpty {
                        Text(errorText)
                            .font(.system(size: 11.5))
                            .foregroundStyle(Theme.seal)
                    }
                }

                fieldLabel("起始日期 · 提醒时间")
                HStack(spacing: 8) {
                    pickerBox(title: "起始日期") {
                        DatePicker("", selection: $startDate, displayedComponents: .date)
                            .labelsHidden()
                            .datePickerStyle(.compact)
                    }
                    pickerBox(title: "提醒时间") {
                        DatePicker("", selection: $timeOfDay, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                            .datePickerStyle(.compact)
                    }
                }

                fieldLabel("每隔多少天")
                ChoiceChips(options: intervalOptions, selected: interval) { value in
                    interval = value
                    intervalText = "\(value)"
                }

                HStack(spacing: 8) {
                    TextField("21", text: $intervalText)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.center)
                        .font(Theme.mono(15, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 74)
                        .padding(.vertical, 11)
                        .background(RoundedRectangle(cornerRadius: 11).fill(Theme.card2))
                        .overlay(RoundedRectangle(cornerRadius: 11).stroke(Theme.rule, lineWidth: 1))
                        .onChange(of: intervalText) { _, newValue in
                            let digits = newValue.filter(\.isNumber)
                            if digits != newValue {
                                intervalText = digits
                                return
                            }
                            if let value = Int(digits), value >= CycleAlarm.intervalRange.lowerBound {
                                interval = min(value, CycleAlarm.intervalRange.upperBound)
                            }
                        }
                    Text("天（1–365，可自定义）")
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.muted)
                    Spacer(minLength: 0)
                }

                previewBox

                if editing == nil && !storeManager.isPro && cycleStore.alarms.count >= ReminderValues.freeCycleAlarmLimit {
                    Button {
                        onPaywall("解锁更多周期闹钟")
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "lock.fill").font(.system(size: 10, weight: .bold))
                            Text("免费版可以建 \(ReminderValues.freeCycleAlarmLimit) 个周期闹钟，更多请升级 Pro")
                                .font(.system(size: 11.5, weight: .medium))
                        }
                        .foregroundStyle(Theme.brass)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 11).fill(Theme.brassSoft))
                    }
                    .buttonStyle(.plain)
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
                        Text(editing == nil ? "创建闹钟" : "保存")
                            .font(.system(size: 14.5, weight: .bold))
                            .foregroundStyle(Color.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.seal))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 4)

                if let editing {
                    Button {
                        showDeleteConfirm = true
                    } label: {
                        Text("删除这个周期闹钟")
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(Theme.seal)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.sealSoft))
                    }
                    .buttonStyle(.plain)
                    .alert("删除「\(editing.title)」？", isPresented: $showDeleteConfirm) {
                        Button("算了", role: .cancel) {}
                        Button("删除", role: .destructive) {
                            cycleStore.remove(id: editing.id)
                            onDeleted(editing)
                        }
                    } message: {
                        Text("删掉后这个周期闹钟和它的确认记录都会消失，不能恢复。")
                    }
                }

                Text("系统限制：iOS 每个 App 最多 64 条待发本地通知，这里给周期闹钟预排最近 \(ReminderValues.cycleReserve) 期，其余额度留给打卡连环提醒。静音或专注模式下可能听不到铃声。")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.muted)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.bottom, 8)
            }
            .padding(.horizontal, 18)
            .padding(.top, 14)
        }
        .background(Theme.card.ignoresSafeArea())
        .onAppear {
            if editing == nil {
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: 350_000_000)
                    titleFocused = true
                }
            }
        }
    }

    // MARK: - 小件

    private var timeText: String {
        let parts = DateText.calendar.dateComponents([.hour, .minute], from: timeOfDay)
        return "\(DateText.pad(parts.hour ?? 9)):\(DateText.pad(parts.minute ?? 0))"
    }

    private var intervalOptions: [ChoiceChips.ChoiceOption] {
        CycleAlarm.intervalChoices.map { ChoiceChips.ChoiceOption(value: $0, label: "\($0) 天") }
    }

    private var draft: CycleAlarm {
        let parts = DateText.calendar.dateComponents([.hour, .minute], from: timeOfDay)
        return CycleAlarm(id: editing?.id ?? "draft",
                          title: title.isEmpty ? "周期闹钟" : title,
                          startDate: startDate,
                          hour: parts.hour ?? 9,
                          minute: parts.minute ?? 0,
                          intervalDays: interval,
                          isEnabled: true,
                          completedPeriods: editing?.completedPeriods ?? [:])
    }

    private var previewBox: some View {
        let alarm = draft
        let next = alarm.nextOccurrence()
        let second = alarm.upcoming(limit: 2)
        var text = "下次响铃 —"
        if let next {
            let gap = CycleAlarm.dayGap(from: Date(), to: next.fireDate)
            let when = gap == 0 ? "就是今天" : "还剩 \(gap) 天"
            text = "下次响铃 \(DateText.dayKey(next.fireDate)) \(DateText.weekdayCN(next.fireDate)) \(alarm.timeText) · \(when)"
            if second.count > 1 {
                text += "\n之后第 2 期：\(DateText.dayKey(second[1].fireDate)) \(DateText.weekdayCN(second[1].fireDate))"
            }
        }
        return Text(text)
            .font(.system(size: 12))
            .foregroundStyle(Theme.ink2)
            .lineSpacing(3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card2))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.rule2, lineWidth: 1))
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(Theme.mono(11, weight: .medium))
            .tracking(1.6)
            .foregroundStyle(Theme.muted)
            .padding(.top, 4)
    }

    private func pickerBox<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Theme.muted)
            content()
                .labelsHidden()
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 11).fill(Theme.card2))
        .overlay(RoundedRectangle(cornerRadius: 11).stroke(Theme.rule, lineWidth: 1))
    }

    // MARK: - 保存

    private func save() {
        let collapsed = title.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        let trimmed = collapsed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorText = "先给它起一个名字"
            return
        }
        let parts = DateText.calendar.dateComponents([.hour, .minute], from: timeOfDay)
        let hour = parts.hour ?? 9
        let minute = parts.minute ?? 0

        if let editing {
            var updated = editing
            updated.title = trimmed
            updated.startDate = startDate
            updated.hour = hour
            updated.minute = minute
            updated.intervalDays = interval
            cycleStore.update(updated)
            onSaved(updated)
            return
        }

        if !storeManager.isPro && cycleStore.alarms.count >= ReminderValues.freeCycleAlarmLimit {
            onPaywall("解锁更多周期闹钟")
            return
        }

        guard let created = cycleStore.add(title: trimmed,
                                           startDate: startDate,
                                           hour: hour,
                                           minute: minute,
                                           intervalDays: interval) else {
            errorText = "存不下这个闹钟，稍后再试"
            return
        }
        onSaved(created)
    }
}
