import Combine
import Foundation

/// 周期闹钟的本机存档与动作：只写 UserDefaults，不出手机、不需要账号。
@MainActor
final class CycleAlarmStore: ObservableObject {
    @Published private(set) var alarms: [CycleAlarm] = []

    private let defaults: UserDefaults
    private static let storageKey = "mustdo.cycleAlarms.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    // MARK: - 读取

    var enabledAlarms: [CycleAlarm] { alarms.filter(\.isEnabled) }

    var hasEnabledAlarm: Bool { alarms.contains(where: \.isEnabled) }

    var enabledCount: Int { enabledAlarms.count }

    /// 按下一期时间排序；没有下一期的排到最后。
    var sortedAlarms: [CycleAlarm] {
        alarms.sorted { lhs, rhs in
            let left = lhs.nextOccurrence()?.fireDate ?? Date.distantFuture
            let right = rhs.nextOccurrence()?.fireDate ?? Date.distantFuture
            if left == right { return lhs.title < rhs.title }
            return left < right
        }
    }

    /// 最近要响的那一个（只在开启的里面找）。
    func soonest(now: Date = Date()) -> (alarm: CycleAlarm, occurrence: CycleOccurrence)? {
        var best: (alarm: CycleAlarm, occurrence: CycleOccurrence)? = nil
        for alarm in enabledAlarms {
            guard let next = alarm.nextOccurrence(after: now) else { continue }
            if let current = best, current.occurrence.fireDate <= next.fireDate { continue }
            best = (alarm, next)
        }
        return best
    }

    func alarm(id: String) -> CycleAlarm? {
        alarms.first { $0.id == id }
    }

    // MARK: - 增删改

    @discardableResult
    func add(title: String, startDate: Date, hour: Int, minute: Int, intervalDays: Int) -> CycleAlarm? {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let alarm = CycleAlarm(id: Self.makeID(),
                               title: String(trimmed.prefix(CycleAlarm.titleLimit)),
                               startDate: DateText.startOfDay(startDate),
                               hour: min(max(hour, 0), 23),
                               minute: min(max(minute, 0), 59),
                               intervalDays: min(max(intervalDays, CycleAlarm.intervalRange.lowerBound), CycleAlarm.intervalRange.upperBound),
                               isEnabled: true,
                               completedPeriods: [:])
        alarms.append(alarm)
        persist()
        return alarm
    }

    func update(_ alarm: CycleAlarm) {
        guard let index = alarms.firstIndex(where: { $0.id == alarm.id }) else { return }
        var next = alarm
        next.title = String(next.title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(CycleAlarm.titleLimit))
        next.startDate = DateText.startOfDay(next.startDate)
        next.hour = min(max(next.hour, 0), 23)
        next.minute = min(max(next.minute, 0), 59)
        next.intervalDays = min(max(next.intervalDays, CycleAlarm.intervalRange.lowerBound), CycleAlarm.intervalRange.upperBound)
        alarms[index] = next
        persist()
    }

    func remove(id: String) {
        alarms.removeAll { $0.id == id }
        persist()
    }

    func setEnabled(_ enabled: Bool, id: String) {
        guard let index = alarms.firstIndex(where: { $0.id == id }) else { return }
        alarms[index].isEnabled = enabled
        persist()
    }

    // MARK: - 确认本期

    /// 确认下一期：记下这一期的 dayKey，下一期自然顺延。
    @discardableResult
    func confirmNext(id: String, at date: Date = Date()) -> CycleOccurrence? {
        guard let index = alarms.firstIndex(where: { $0.id == id }) else { return nil }
        guard let next = alarms[index].nextOccurrence(after: date) else { return nil }
        var alarm = alarms[index]
        alarm.completedPeriods[next.dayKey] = date
        if alarm.completedPeriods.count > 24 {
            let overflow = alarm.completedPeriods.count - 24
            for key in alarm.completedPeriods.keys.sorted().prefix(overflow) {
                alarm.completedPeriods.removeValue(forKey: key)
            }
        }
        alarms[index] = alarm
        persist()
        return next
    }

    /// 撤销最近一次确认（把那一期放回待响），返回被撤销的那一期 dayKey。
    @discardableResult
    func undoLastConfirmation(id: String) -> String? {
        guard let index = alarms.firstIndex(where: { $0.id == id }) else { return nil }
        guard let last = alarms[index].completedPeriods.keys.sorted().last else { return nil }
        var alarm = alarms[index]
        alarm.completedPeriods.removeValue(forKey: last)
        alarms[index] = alarm
        persist()
        return last
    }

    // MARK: - 存档

    private static func makeID() -> String {
        "a" + UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(10).lowercased()
    }

    private func load() {
        guard let data = defaults.data(forKey: Self.storageKey),
              let stored = try? JSONDecoder().decode([CycleAlarm].self, from: data) else {
            return
        }
        alarms = stored
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(alarms) else { return }
        defaults.set(data, forKey: Self.storageKey)
    }
}
