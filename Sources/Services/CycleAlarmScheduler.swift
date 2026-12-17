@preconcurrency import UserNotifications
import Combine
import Foundation

/// 计划里的一次周期闹钟通知。
struct CycleAlertPlan: Sendable, Hashable {
    let alarmID: String
    let title: String
    let dayKey: String
    let periodIndex: Int
    let intervalDays: Int
    let fireDate: Date
}

/// 周期闹钟的本地通知排期。
///
/// - 全部由 `UNUserNotificationCenter` 在本机排定，不经过任何服务器；
/// - 用 `UNCalendarNotificationTrigger` 按年月日 + 时:分触发，夏令时也不跑偏；
/// - iOS 每个 App 最多 64 条待发本地通知：周期闹钟最多占 24 条（`ReminderValues.cycleReserve`），
///   打卡连环提醒保留其余额度，两边合计不超过 60 条；
/// - 每次回到前台、新增 / 编辑 / 开关 / 确认闹钟后都重算并重排；
/// - 每个闹钟最多预排 6 期，且保证每个开启的闹钟至少排上它的下一期。
@MainActor
final class CycleAlarmScheduler: ObservableObject {
    static let shared = CycleAlarmScheduler()

    @Published private(set) var scheduledCount: Int = 0
    /// 给界面用的简短说明（没排上、权限没开等）。
    @Published private(set) var hint: String? = nil

    private let center = UNUserNotificationCenter.current()
    private let identifierPrefix = "mustdo.cycle."

    var maxScheduled: Int { ReminderValues.cycleReserve }

    // MARK: - 计算计划（纯函数）

    /// 给开启的闹钟排期：先保住每个闹钟的下一期，再按时间先后填满 budget 条。
    nonisolated static func plan(alarms: [CycleAlarm], now: Date, budget: Int) -> [CycleAlertPlan] {
        guard budget > 0 else { return [] }
        var firsts: [CycleAlertPlan] = []
        var rest: [CycleAlertPlan] = []

        for alarm in alarms where alarm.isEnabled {
            let upcoming = alarm.upcoming(after: now, limit: CycleAlarm.schedulingOccurrences)
            guard let first = upcoming.first else { continue }
            firsts.append(CycleAlertPlan(alarmID: alarm.id,
                                         title: alarm.title,
                                         dayKey: first.dayKey,
                                         periodIndex: first.periodIndex,
                                         intervalDays: alarm.intervalDays,
                                         fireDate: first.fireDate))
            for occurrence in upcoming.dropFirst() {
                rest.append(CycleAlertPlan(alarmID: alarm.id,
                                           title: alarm.title,
                                           dayKey: occurrence.dayKey,
                                           periodIndex: occurrence.periodIndex,
                                           intervalDays: alarm.intervalDays,
                                           fireDate: occurrence.fireDate))
            }
        }

        firsts.sort { $0.fireDate < $1.fireDate }
        rest.sort { $0.fireDate < $1.fireDate }

        var result: [CycleAlertPlan] = []
        for plan in firsts where result.count < budget {
            result.append(plan)
        }
        for plan in rest {
            if result.count >= budget { break }
            result.append(plan)
        }
        return result.sorted { $0.fireDate < $1.fireDate }
    }

    // MARK: - 排期

    /// 重算并重排全部周期闹钟通知，返回实际排上的条数。
    @discardableResult
    func schedule(alarms: [CycleAlarm], now: Date = Date()) async -> Int {
        let settings = await center.notificationSettings()
        if settings.authorizationStatus == .notDetermined {
            _ = try? await center.requestAuthorization(options: [.alert, .badge, .sound])
        }
        let refreshed = await center.notificationSettings()
        let allowed: Bool
        switch refreshed.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            allowed = true
        default:
            allowed = false
        }

        guard allowed else {
            await cancelAll()
            scheduledCount = 0
            hint = alarms.contains(where: \.isEnabled) ? "通知权限没开，周期闹钟暂时不会响" : nil
            return 0
        }

        let plans = Self.plan(alarms: alarms, now: now, budget: maxScheduled)
        await cancelAll()

        var added = 0
        for plan in plans {
            let content = UNMutableNotificationContent()
            content.title = "MustDo · 周期闹钟"
            content.subtitle = plan.title
            content.body = "第 \(plan.periodIndex + 1) 期 · 每 \(plan.intervalDays) 天一次，响过记得确认本期"
            content.sound = Self.notificationSound()
            content.userInfo = [
                "cycleAlarmID": plan.alarmID,
                "cyclePeriod": plan.periodIndex,
                "cycleDayKey": plan.dayKey
            ]

            var components = DateText.calendar.dateComponents([.year, .month, .day, .hour, .minute],
                                                             from: plan.fireDate)
            components.second = 0
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let identifier = "\(identifierPrefix)\(plan.alarmID).\(plan.dayKey)"
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

            do {
                try await center.add(request)
                added += 1
            } catch {
                continue
            }
        }

        scheduledCount = added
        if !plans.isEmpty && added == 0 {
            hint = "周期闹钟没排上，请检查通知权限"
        } else if added < plans.count {
            hint = "系统待发通知额度吃紧，只排上了最近 \(added) 期"
        } else {
            hint = nil
        }
        return added
    }

    /// 只撤掉某一个闹钟的通知。
    func cancelAlarm(_ alarmID: String) async {
        let token = "\(identifierPrefix)\(alarmID)."
        let pending = await center.pendingNotificationRequests()
        let pendingIDs = pending.map(\.identifier).filter { $0.hasPrefix(token) }
        if !pendingIDs.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: pendingIDs)
        }
        let delivered = await center.deliveredNotifications()
        let deliveredIDs = delivered.map(\.request.identifier).filter { $0.hasPrefix(token) }
        if !deliveredIDs.isEmpty {
            center.removeDeliveredNotifications(withIdentifiers: deliveredIDs)
        }
        await refreshCount()
    }

    /// 重新读一遍系统里还有多少条周期闹钟通知在等。
    func refreshCount() async {
        let pending = await center.pendingNotificationRequests()
        scheduledCount = pending.filter { $0.identifier.hasPrefix(identifierPrefix) }.count
    }

    private func cancelAll() async {
        let pending = await center.pendingNotificationRequests()
        let pendingIDs = pending.map(\.identifier).filter { $0.hasPrefix(identifierPrefix) }
        if !pendingIDs.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: pendingIDs)
        }
        let delivered = await center.deliveredNotifications()
        let deliveredIDs = delivered.map(\.request.identifier).filter { $0.hasPrefix(identifierPrefix) }
        if !deliveredIDs.isEmpty {
            center.removeDeliveredNotifications(withIdentifiers: deliveredIDs)
        }
    }

    private static func notificationSound() -> UNNotificationSound {
        if Bundle.main.url(forResource: "alert", withExtension: "wav") != nil {
            return UNNotificationSound(named: UNNotificationSoundName("alert.wav"))
        }
        return .default
    }
}
