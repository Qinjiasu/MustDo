import Foundation

/// 固定间隔（默认 21 天）按日期循环的闹钟：不吃大小月、闰年与夏令时的亏。
///
/// 每一期都用日历加法算：`起始日 + k × 间隔天数`，再把当天的 `时:分` 设进去；
/// 不用「间隔天数 × 86400 秒」，所以日期不会漂移一天。
struct CycleAlarm: Identifiable, Codable, Hashable {
    var id: String
    var title: String
    /// 起始日期（只取年月日，存当天 0 点）
    var startDate: Date
    var hour: Int
    var minute: Int
    var intervalDays: Int
    var isEnabled: Bool
    /// 已确认的期：`dayKey -> 确认时间`
    var completedPeriods: [String: Date]

    static let defaultInterval = 21
    /// 快捷按钮上的几天一档。
    static let intervalChoices = [7, 14, 21, 30]
    static let intervalRange = 1...365
    static let titleLimit = 18
    /// 每个闹钟最多预排几期通知。
    static let schedulingOccurrences = 6
}

/// 一期：一次会响的日期。
struct CycleOccurrence: Identifiable, Hashable {
    let alarmID: String
    let periodIndex: Int
    let dayKey: String
    let fireDate: Date

    var id: String { "\(alarmID)-\(dayKey)" }
}

extension CycleAlarm {
    var startDay: Date { DateText.startOfDay(startDate) }

    var timeText: String { "\(DateText.pad(hour)):\(DateText.pad(minute))" }

    var intervalText: String { "每 \(intervalDays) 天" }

    /// 起始日期往前写的说明：`每 21 天 · 09:00 · 从 2026-12-17 起`
    var scheduleText: String {
        "\(intervalText) · \(timeText) · 从 \(DateText.dayKey(startDay)) 起"
    }

    /// 第 index 期（0 起）的触发时间。
    func occurrence(_ index: Int) -> Date? {
        guard index >= 0 else { return nil }
        let calendar = DateText.calendar
        let step = max(1, intervalDays)
        guard let day = calendar.date(byAdding: .day, value: index * step, to: startDay) else { return nil }
        return calendar.date(bySettingHour: min(max(hour, 0), 23),
                             minute: min(max(minute, 0), 59),
                             second: 0,
                             of: day)
    }

    func dayKey(at index: Int) -> String {
        guard let date = occurrence(index) else { return DateText.dayKey(startDay) }
        return DateText.dayKey(date)
    }

    func isConfirmed(_ index: Int) -> Bool {
        completedPeriods[dayKey(at: index)] != nil
    }

    /// 下一期：还没确认、且不早于 now 的第一期；最多往前找 400 期。
    func nextOccurrence(after now: Date = Date()) -> CycleOccurrence? {
        for index in 0..<400 {
            guard let date = occurrence(index) else { return nil }
            let key = DateText.dayKey(date)
            if completedPeriods[key] != nil { continue }
            if date >= now {
                return CycleOccurrence(alarmID: id, periodIndex: index, dayKey: key, fireDate: date)
            }
        }
        return nil
    }

    /// 接下来 limit 期（跳过已确认的与已经过去的）。
    func upcoming(after now: Date = Date(), limit: Int) -> [CycleOccurrence] {
        guard limit > 0 else { return [] }
        var result: [CycleOccurrence] = []
        for index in 0..<400 {
            guard let date = occurrence(index) else { break }
            let key = DateText.dayKey(date)
            if completedPeriods[key] != nil { continue }
            if date >= now {
                result.append(CycleOccurrence(alarmID: id, periodIndex: index, dayKey: key, fireDate: date))
                if result.count >= limit { break }
            }
        }
        return result
    }

    /// 距下一期还有几个日历天（今天为 0）。
    func daysUntilNext(from now: Date = Date()) -> Int? {
        guard let next = nextOccurrence(after: now) else { return nil }
        return CycleAlarm.dayGap(from: now, to: next.fireDate)
    }

    static func dayGap(from: Date, to: Date) -> Int {
        let calendar = DateText.calendar
        let start = calendar.startOfDay(for: from)
        let end = calendar.startOfDay(for: to)
        return calendar.dateComponents([.day], from: start, to: end).day ?? 0
    }
}
