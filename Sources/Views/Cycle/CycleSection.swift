import SwiftUI

/// 周期闹钟这一页：汇总卡、闹钟卡片列表、新建入口与系统限制说明。
struct CycleSection: View {
    let alarms: [CycleAlarm]
    let enabledCount: Int
    let soonest: (alarm: CycleAlarm, occurrence: CycleOccurrence)?
    let scheduledCount: Int
    let hint: String?

    var onAdd: () -> Void
    var onEdit: (CycleAlarm) -> Void
    var onToggle: (CycleAlarm) -> Void
    var onConfirm: (CycleAlarm) -> Void
    var onUndo: (CycleAlarm) -> Void
    var onPreview: (CycleAlarm) -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            VStack(spacing: 14) {
                summary(now: context.date)
                if alarms.isEmpty {
                    emptyCard
                } else {
                    ForEach(sorted(now: context.date)) { alarm in
                        CycleAlarmCard(alarm: alarm,
                                       now: context.date,
                                       onToggle: { onToggle(alarm) },
                                       onConfirm: { onConfirm(alarm) },
                                       onUndo: { onUndo(alarm) },
                                       onEdit: { onEdit(alarm) },
                                       onPreview: { onPreview(alarm) })
                    }
                }
                addButton
                note
            }
        }
    }

    // MARK: - 汇总卡

    private func summary(now: Date) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("周期闹钟 · 按日期循环")
                    .font(.system(size: 13, weight: .semibold))
                    .tracking(0.5)
                    .foregroundStyle(Theme.ink2)
                Spacer()
                Text(alarms.isEmpty ? "未设置" : "\(enabledCount)/\(alarms.count) 个开启")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.brass)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Theme.brassSoft))
                    .overlay(Capsule().stroke(Theme.brass.opacity(0.25), lineWidth: 1))
            }

            HStack(spacing: 14) {
                CycleDial(daysLeft: daysLeft(now: now),
                          interval: soonest?.alarm.intervalDays ?? CycleAlarm.defaultInterval,
                          isEmpty: alarms.isEmpty)
                VStack(alignment: .leading, spacing: 3) {
                    Text(headline(now: now))
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(subline(now: now))
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
        }
        .padding(.top, 26)
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 20).fill(Theme.card)
                LinearGradient(colors: [Color.adaptive(light: "FFFDF7", dark: "FFECC0").opacity(0.75), Color.clear],
                               startPoint: .top,
                               endPoint: .center)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }
        )
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.rule, lineWidth: 1))
        .overlay(alignment: .top) {
            GrommetView().offset(y: -13)
        }
        .shadow(color: Color.black.opacity(0.13), radius: 17, x: 0, y: 14)
        .padding(.top, 8)
    }

    private func daysLeft(now: Date) -> Int? {
        guard let soonest else { return nil }
        return CycleAlarm.dayGap(from: now, to: soonest.occurrence.fireDate)
    }

    private func headline(now: Date) -> String {
        if alarms.isEmpty { return "还没有周期闹钟" }
        guard enabledCount > 0 else { return "全部暂停中" }
        guard let soonest else { return "暂时没有待响的期" }
        guard let gap = daysLeft(now: now) else { return soonest.alarm.title }
        switch gap {
        case 0: return "\(soonest.alarm.title)：今天 \(soonest.alarm.timeText)"
        case 1: return "\(soonest.alarm.title)：明天 \(soonest.alarm.timeText)"
        default: return "\(soonest.alarm.title)：\(gap) 天后 \(soonest.alarm.timeText)"
        }
    }

    private func subline(now: Date) -> String {
        if alarms.isEmpty {
            return "固定 21 天响一次：从起始日期按日历天算，大小月和闰年都不会错位。"
        }
        guard enabledCount > 0 else {
            return "打开任意一个开关，它就会按日期继续下一期。"
        }
        guard let soonest else {
            return "把起始日期往后改一下，就能接着循环。"
        }
        let date = DateText.dayKey(soonest.occurrence.fireDate)
        var text = "最近一期 \(date) \(DateText.weekdayCN(soonest.occurrence.fireDate)) · 共 \(enabledCount) 个在跑"
        if scheduledCount > 0 {
            text += " · 已排 \(scheduledCount) 条系统通知"
        }
        if let hint, !hint.isEmpty {
            text += "\n" + hint
        }
        return text
    }

    // MARK: - 空状态与入口

    private var emptyCard: some View {
        VStack(spacing: 8) {
            Text("固定 21 天，按日期循环")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Theme.ink)
            Text("换滤芯、浇花、对账、体检……苹果自带闹钟没有「每 21 天一次」。\n点下面新建一个，选好起始日期和间隔就行。")
                .font(.system(size: 12))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .padding(.horizontal, 18)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card2))
        .overlay(RoundedRectangle(cornerRadius: 16)
            .stroke(Theme.rule, style: StrokeStyle(lineWidth: 1, dash: [4, 4])))
    }

    private var addButton: some View {
        Button(action: onAdd) {
            HStack(spacing: 6) {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .bold))
                Text("新建周期闹钟")
                    .font(.system(size: 13, weight: .semibold))
            }
            .foregroundStyle(Theme.ink2)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 12).fill(Theme.card2))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .stroke(Theme.rule, style: StrokeStyle(lineWidth: 1, dash: [4, 4])))
        }
        .buttonStyle(.plain)
    }

    private var note: some View {
        Text("按日期算，不按秒数：起始日 + k × 间隔天数，循环期不会因为大小月或闰年跑偏。\niOS 每个 App 最多 64 条待发通知，这里给周期闹钟预排最近 \(ReminderValues.cycleReserve) 期；系统静音或专注模式下可能听不到铃声，请把通知声音打开。")
            .font(.system(size: 10.5))
            .foregroundStyle(Theme.muted)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, 2)
    }

    private func sorted(now: Date) -> [CycleAlarm] {
        alarms.sorted { lhs, rhs in
            let left = lhs.nextOccurrence(after: now)?.fireDate ?? Date.distantFuture
            let right = rhs.nextOccurrence(after: now)?.fireDate ?? Date.distantFuture
            if left == right { return lhs.title < rhs.title }
            return left < right
        }
    }
}

/// 汇总卡上的环：环里是「还剩几天」，外圈按周期进度走。
struct CycleDial: View {
    let daysLeft: Int?
    let interval: Int
    let isEmpty: Bool

    private var progress: Double {
        guard let daysLeft, interval > 0 else { return 0 }
        let used = Double(max(0, interval - daysLeft)) / Double(interval)
        return min(max(used, 0), 1)
    }

    var body: some View {
        ZStack {
            Circle()
                .inset(by: 3.5)
                .stroke(Theme.rule2, lineWidth: 7)
            Circle()
                .inset(by: 3.5)
                .trim(from: 0, to: progress)
                .stroke(Theme.seal, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.45), value: progress)
            VStack(spacing: 1) {
                Text(isEmpty ? "—" : "\(daysLeft ?? 0)")
                    .font(.system(size: 26, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text(isEmpty ? "" : "/\(interval)天")
                    .font(Theme.mono(10))
                    .foregroundStyle(Theme.muted)
            }
        }
        .frame(width: 86, height: 86)
    }
}
