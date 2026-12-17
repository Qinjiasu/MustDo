import SwiftUI

/// 一个周期闹钟的卡片：名称与开关、下一期倒计时、未来 5 期、确认 / 试听 / 编辑。
struct CycleAlarmCard: View {
    let alarm: CycleAlarm
    let now: Date

    var onToggle: () -> Void
    var onConfirm: () -> Void
    var onUndo: () -> Void
    var onEdit: () -> Void
    var onPreview: () -> Void

    @State private var expanded = false

    private var next: CycleOccurrence? { alarm.nextOccurrence(after: now) }

    private var upcoming: [CycleOccurrence] { alarm.upcoming(after: now, limit: 5) }

    private var confirmedCount: Int { alarm.completedPeriods.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            nextBlock
            disclosure
            actions
        }
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.rule, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.12), radius: 14, x: 0, y: 10)
        .opacity(alarm.isEnabled ? 1 : 0.72)
    }

    // MARK: - 头部

    private var header: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(alarm.title)
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text(alarm.scheduleText)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 8)
            Toggle("", isOn: Binding(get: { alarm.isEnabled }, set: { _ in onToggle() }))
                .labelsHidden()
                .tint(Theme.seal)
                .accessibilityLabel("开启 \(alarm.title)")
        }
        .padding(.horizontal, 13)
        .padding(.top, 13)
        .padding(.bottom, 10)
    }

    // MARK: - 下一期

    private var nextBlock: some View {
        VStack(spacing: 0) {
            DashedDivider()
            HStack(spacing: 12) {
                VStack(spacing: 2) {
                    Text(countdown.big)
                        .font(.system(size: countdown.isShort ? 18 : 26, weight: .black, design: .rounded))
                        .foregroundStyle(Theme.seal)
                    Text(countdown.small)
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.muted)
                }
                .frame(minWidth: 62)

                VStack(alignment: .leading, spacing: 2) {
                    if let next {
                        Text("\(DateText.dayKey(next.fireDate)) \(DateText.weekdayCN(next.fireDate)) \(alarm.timeText)")
                            .font(Theme.mono(12.5, weight: .semibold))
                            .foregroundStyle(Theme.ink2)
                        Text(alarm.isEnabled
                             ? "下次响铃 · 第 \(next.periodIndex + 1) 期"
                             : "已暂停，不会响 · 第 \(next.periodIndex + 1) 期")
                            .font(.system(size: 10.5))
                            .foregroundStyle(Theme.muted)
                    } else {
                        Text("没有待响的期")
                            .font(Theme.mono(12.5, weight: .semibold))
                            .foregroundStyle(Theme.ink2)
                        Text("把起始日期改到以后，就能接着循环")
                            .font(.system(size: 10.5))
                            .foregroundStyle(Theme.muted)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 11)
        }
        .background(Theme.card2.opacity(0.6))
    }

    private var countdown: (big: String, small: String, isShort: Bool) {
        guard let next else { return ("—", "无下一期", true) }
        let gap = CycleAlarm.dayGap(from: now, to: next.fireDate)
        switch gap {
        case 0: return ("今天", alarm.timeText, true)
        case 1: return ("明天", alarm.timeText, true)
        default: return ("\(gap)", "天后 · \(alarm.timeText)", false)
        }
    }

    // MARK: - 未来 5 期

    private var disclosure: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeOut(duration: 0.16)) {
                    expanded.toggle()
                }
            } label: {
                HStack(spacing: 6) {
                    Text("未来 5 期")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.brass)
                    Spacer(minLength: 0)
                    Text(expanded ? "收起" : "展开")
                        .font(.system(size: 10.5))
                        .foregroundStyle(Theme.muted)
                    Image(systemName: expanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, 13)
                .padding(.vertical, 9)
            }
            .buttonStyle(.plain)

            if expanded {
                if upcoming.isEmpty {
                    Text("没有待响的期")
                        .font(Theme.mono(11))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 13)
                        .padding(.bottom, 11)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 112), spacing: 6)],
                              alignment: .leading,
                              spacing: 6) {
                        ForEach(upcoming) { occurrence in
                            dateChip(occurrence, isFirst: occurrence.id == upcoming.first?.id)
                        }
                    }
                    .padding(.horizontal, 13)
                    .padding(.bottom, 11)
                }
            }
        }
    }

    private func dateChip(_ occurrence: CycleOccurrence, isFirst: Bool) -> some View {
        HStack(spacing: 3) {
            Text(DateText.dayKey(occurrence.fireDate))
                .font(Theme.mono(11, weight: isFirst ? .semibold : .regular))
            Text(DateText.weekdayCN(occurrence.fireDate))
                .font(.system(size: 9.5))
                .foregroundStyle(isFirst ? Theme.seal.opacity(0.8) : Theme.muted)
        }
        .foregroundStyle(isFirst ? Theme.seal : Theme.ink2)
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 7)
            .fill(isFirst ? Theme.sealSoft : Theme.card2))
        .overlay(RoundedRectangle(cornerRadius: 7)
            .stroke(isFirst ? Theme.seal.opacity(0.45) : Theme.rule2, lineWidth: 1))
    }

    // MARK: - 按钮

    private var actions: some View {
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                if next != nil {
                    pill("本期已确认", solid: true, action: onConfirm)
                }
                pill("试听", solid: false, action: onPreview)
                pill("编辑", solid: false, action: onEdit)
            }
            .padding(.horizontal, 13)

            if confirmedCount > 0 {
                Button(action: onUndo) {
                    Text("已确认 \(confirmedCount) 期 · 撤销最近一期")
                        .font(.system(size: 10.5))
                        .foregroundStyle(Theme.muted)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.bottom, 12)
    }

    private func pill(_ title: String, solid: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(solid ? Color.white : Theme.ink2)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 10).fill(solid ? Theme.seal : Theme.card2))
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(solid ? Color.clear : Theme.rule, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
