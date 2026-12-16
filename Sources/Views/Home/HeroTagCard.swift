import SwiftUI

/// 玄关挂牌：日期、连续天数、环形进度、实时时钟与近 14 天盖章条。
struct HeroTagCard: View {
    let dayKey: String
    let date: Date
    let done: Int
    let total: Int
    let streak: Int
    let days: [String: DayStamp]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text(DateText.headerDate(date))
                        .font(.system(size: 13, weight: .semibold))
                        .tracking(0.5)
                        .foregroundStyle(Theme.ink2)
                    Spacer()
                    Text("连续 \(streak) 天")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.brass)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Theme.brassSoft))
                        .overlay(Capsule().stroke(Theme.brass.opacity(0.25), lineWidth: 1))
                }

                HStack(spacing: 14) {
                    DialView(done: done, total: total)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(heroMain)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(Theme.ink)
                        Text(heroSub)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                        ClockPill()
                    }
                    Spacer(minLength: 0)
                }

                DashedDivider()

                VStack(alignment: .leading, spacing: 7) {
                    HStack {
                        Text("近 14 天盖章")
                        Spacer()
                        Text(todayStat)
                    }
                    .font(.system(size: 10.5, weight: .medium))
                    .tracking(0.5)
                    .foregroundStyle(Theme.muted)
                    StampStripView(dayKey: dayKey, days: days)
                }
                .padding(.top, 2)
            }
            .padding(.top, 26)
            .padding(.horizontal, 16)
            .padding(.bottom, 14)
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
        }
    }

    private var heroMain: String {
        if total == 0 { return "还没有核对项" }
        if done == 0 { return "还有 \(total) 项没确认" }
        if done < total { return "还剩 \(total - done) 项" }
        return "全部确认，可以放心了"
    }

    private var heroSub: String {
        if total == 0 { return "在「自定义」里加一项，开始今天的第一件事。" }
        if done == 0 { return "点一下就盖时间章，出门后不用再怀疑自己。" }
        if done < total { return "已确认的都盖了时间章，翻回来就能看见。" }
        return "今天这一关过了：\(total) 项全有时间章。"
    }

    private var todayStat: String {
        if let stamp = days[dayKey], stamp.all, stamp.total > 0 {
            return "今天已盖章"
        }
        if done > 0 {
            return "今天 \(done)/\(total)"
        }
        return "今天还没开始"
    }
}

/// 挂牌顶部的黄铜气眼。
struct GrommetView: View {
    var body: some View {
        ZStack {
            Circle().fill(
                RadialGradient(colors: [Color(hex: "F6E6BD"), Color(hex: "C9A765"), Color(hex: "8A6929"), Color(hex: "5D461A")],
                               center: UnitPoint(x: 0.38, y: 0.32),
                               startRadius: 1,
                               endRadius: 15)
            )
            Circle().strokeBorder(Theme.card, lineWidth: 4)
        }
        .frame(width: 26, height: 26)
        .shadow(color: Color.black.opacity(0.25), radius: 3, x: 0, y: 2)
    }
}

/// 完成进度环：中间 `done / total`。
struct DialView: View {
    let done: Int
    let total: Int

    private var progress: Double {
        total > 0 ? Double(done) / Double(total) : 0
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
            HStack(alignment: .firstTextBaseline, spacing: 1) {
                Text("\(done)")
                    .font(.system(size: 27, weight: .black, design: .rounded))
                    .foregroundStyle(Theme.ink)
                Text("/\(total)")
                    .font(Theme.mono(11))
                    .foregroundStyle(Theme.muted)
            }
        }
        .frame(width: 86, height: 86)
    }
}

/// 每秒走一次的「现在 HH:MM:SS」。
struct ClockPill: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            HStack(spacing: 6) {
                Text("现在")
                    .font(.system(size: 9.5, weight: .semibold))
                    .tracking(1)
                    .foregroundStyle(Theme.muted)
                Text(DateText.time(context.date))
                    .font(Theme.mono(12, weight: .semibold))
                    .foregroundStyle(Theme.ink2)
            }
            .padding(.leading, 8)
            .padding(.trailing, 9)
            .padding(.vertical, 3)
            .background(Capsule().fill(Theme.card2))
            .overlay(Capsule().stroke(Theme.rule2, lineWidth: 1))
        }
        .padding(.top, 4)
    }
}

struct DashedDivider: View {
    var body: some View {
        GeometryReader { proxy in
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0.5))
                path.addLine(to: CGPoint(x: proxy.size.width, y: 0.5))
            }
            .stroke(Theme.rule, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
        }
        .frame(height: 1)
    }
}

/// 近 14 天盖章条：全确认填满朱红，部分确认描边显示个数，今天多一圈浅红。
struct StampStripView: View {
    let dayKey: String
    let days: [String: DayStamp]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(cells) { cell in
                VStack(spacing: 3) {
                    ZStack {
                        if cell.all {
                            RoundedRectangle(cornerRadius: 4).fill(Theme.seal)
                            Text("✓")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Color.white)
                        } else if cell.done > 0 {
                            RoundedRectangle(cornerRadius: 4).fill(Theme.sealSoft)
                            RoundedRectangle(cornerRadius: 4).stroke(Theme.seal, lineWidth: 1)
                            Text("\(cell.done)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Theme.seal)
                        } else {
                            RoundedRectangle(cornerRadius: 4)
                                .stroke(Theme.rule, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                            Color.clear
                        }
                    }
                    .frame(height: 20)
                    .overlay {
                        if cell.isToday {
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(Theme.seal.opacity(0.28), lineWidth: 2)
                                .padding(-2)
                        }
                    }
                    Text(cell.label)
                        .font(Theme.mono(8.5))
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private struct StripCell: Identifiable {
        let id: String
        let done: Int
        let all: Bool
        let label: String
        let isToday: Bool
    }

    private var cells: [StripCell] {
        let base = DateText.date(fromDayKey: dayKey) ?? Date()
        var result: [StripCell] = []
        for offset in stride(from: -13, through: 0, by: 1) {
            let date = DateText.day(base, offsetBy: offset)
            let key = DateText.dayKey(date)
            let stamp = days[key]
            let doneNow = stamp?.done ?? 0
            let allDone = (stamp?.all ?? false) && (stamp?.total ?? 0) > 0
            result.append(StripCell(id: key,
                                    done: doneNow,
                                    all: allDone,
                                    label: DateText.shortDate(date),
                                    isToday: key == dayKey))
        }
        return result
    }
}
