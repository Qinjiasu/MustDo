import Foundation

/// 日期、时间与中文星期：全部按本机时区，与 Mini-App 的格式逐字一致。
enum DateText {
    static var calendar: Calendar { Calendar.current }

    static func pad(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }

    /// `2026-12-16`：打卡记录按天存的键。
    static func dayKey(_ date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        let year = parts.year ?? 2000
        let month = parts.month ?? 1
        let day = parts.day ?? 1
        return "\(year)-\(pad(month))-\(pad(day))"
    }

    /// `HH:mm:ss`：落章时间精确到秒。
    static func time(_ date: Date) -> String {
        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        return "\(pad(parts.hour ?? 0)):\(pad(parts.minute ?? 0)):\(pad(parts.second ?? 0))"
    }

    /// `HH:mm`
    static func hourMinute(_ date: Date) -> String {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return "\(pad(parts.hour ?? 0)):\(pad(parts.minute ?? 0))"
    }

    static func weekdayCN(_ date: Date) -> String {
        let names = ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
        let index = calendar.component(.weekday, from: date) - 1
        guard index >= 0, index < names.count else { return "" }
        return names[index]
    }

    /// `12月16日 周三`
    static func headerDate(_ date: Date) -> String {
        let parts = calendar.dateComponents([.month, .day], from: date)
        return "\(parts.month ?? 1)月\(parts.day ?? 1)日 \(weekdayCN(date))"
    }

    /// `12/16`
    static func shortDate(_ date: Date) -> String {
        let parts = calendar.dateComponents([.month, .day], from: date)
        return "\(parts.month ?? 1)/\(parts.day ?? 1)"
    }

    /// `2026.12.16`
    static func dotDate(_ date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 2000).\(pad(parts.month ?? 1)).\(pad(parts.day ?? 1))"
    }

    static func startOfDay(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    /// 从 `2026-12-16` 还原当天中午，避免夏令时或时区边界把日期弄偏。
    static func date(fromDayKey key: String) -> Date? {
        let parts = key.split(separator: "-")
        guard parts.count == 3,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              let day = Int(parts[2]) else { return nil }
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return calendar.date(from: components)
    }

    static func day(_ base: Date, offsetBy days: Int) -> Date {
        calendar.date(byAdding: .day, value: days, to: base) ?? base
    }
}
