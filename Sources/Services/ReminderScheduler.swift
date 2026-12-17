@preconcurrency import UserNotifications
import Combine
import Foundation

/// 系统通知弹到前台时的展示策略：App 开着也照样弹横幅、进通知列表并响铃。
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate, @unchecked Sendable {
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}

/// 排进调度器的一条待发提醒。
struct ReminderPlanItem: Sendable {
    let id: String
    let name: String
    let intervalMinutes: Int
    let times: Int
    let enabled: Bool
}

/// 计划里的一次本地通知。
struct PlannedAlert: Sendable {
    let itemID: String
    let itemName: String
    let dayKey: String
    let sequence: Int
    let totalTimes: Int
    let intervalMinutes: Int
    let fireDate: Date
    let repeats: Bool
}

/// 真机高密度连环本地通知：全部由 `UNUserNotificationCenter` 在本机排定，不经过任何服务器。
///
/// - 每项按配置的间隔（1 / 3 / 5 / 10 分钟）与次数（3 / 5 / 10 次或一直响）连环提醒；
/// - 免费版每项只排 1 次（单次提醒）；
/// - iOS 每个 App 最多 64 条待发本地通知，这里按时间先后最多排 60 条；
/// - 勾选某一项后立刻撤销该项所有待发通知，全部确认或手动停止则全部撤销。
@MainActor
final class ReminderScheduler: ObservableObject {
    static let shared = ReminderScheduler()

    @Published private(set) var status: UNAuthorizationStatus = .notDetermined
    @Published private(set) var isActive: Bool = false
    @Published private(set) var scheduledCount: Int = 0

    private let center = UNUserNotificationCenter.current()
    private let identifierPrefix = "mustdo.chain."
    private let presenter = NotificationPresenter()

    init() {
        center.delegate = presenter
    }

    var isAuthorized: Bool {
        switch status {
        case .authorized, .provisional, .ephemeral:
            return true
        default:
            return false
        }
    }

    var statusText: String {
        switch status {
        case .authorized, .provisional, .ephemeral:
            return "已开启"
        case .denied:
            return "已关闭"
        case .notDetermined:
            return "未开启"
        @unknown default:
            return "未知"
        }
    }

    // MARK: - 权限

    func refreshStatus() async {
        let settings = await center.notificationSettings()
        status = settings.authorizationStatus
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound])
            await refreshStatus()
            return granted
        } catch {
            await refreshStatus()
            return false
        }
    }

    // MARK: - 计划

    /// 纯函数：根据当前未确认项排出通知计划。
    ///
    /// `reservedForCycle` 是给周期闹钟留出的待发额度（有开启的周期闹钟时为 `ReminderValues.cycleReserve`），
    /// 两边合计不超过 `ReminderValues.maxPending`。
    nonisolated static func plan(items: [ReminderPlanItem], isPro: Bool, dayKey: String, now: Date, reservedForCycle: Int = 0) -> [PlannedAlert] {
        var finite: [PlannedAlert] = []
        var repeating: [PlannedAlert] = []

        for item in items where item.enabled {
            let interval = item.intervalMinutes
            guard interval >= 1 else { continue }

            if isPro {
                if item.times == 0 {
                    repeating.append(PlannedAlert(itemID: item.id,
                                                  itemName: item.name,
                                                  dayKey: dayKey,
                                                  sequence: 0,
                                                  totalTimes: 0,
                                                  intervalMinutes: interval,
                                                  fireDate: now.addingTimeInterval(Double(interval) * 60),
                                                  repeats: true))
                } else {
                    for sequence in 1...item.times {
                        finite.append(PlannedAlert(itemID: item.id,
                                                   itemName: item.name,
                                                   dayKey: dayKey,
                                                   sequence: sequence,
                                                   totalTimes: item.times,
                                                   intervalMinutes: interval,
                                                   fireDate: now.addingTimeInterval(Double(interval * sequence) * 60),
                                                   repeats: false))
                    }
                }
            } else {
                finite.append(PlannedAlert(itemID: item.id,
                                           itemName: item.name,
                                           dayKey: dayKey,
                                           sequence: 1,
                                           totalTimes: 1,
                                           intervalMinutes: interval,
                                           fireDate: now.addingTimeInterval(Double(interval) * 60),
                                           repeats: false))
            }
        }

        finite.sort { $0.fireDate < $1.fireDate }
        let room = max(0, ReminderValues.maxPending - repeating.count - max(0, reservedForCycle))
        return repeating + Array(finite.prefix(room))
    }

    // MARK: - 开启 / 停止

    /// 开启连环提醒。先把旧的通知全撤掉，再按当前未确认项重新排定。
    @discardableResult
    func start(items: [ReminderPlanItem], isPro: Bool, dayKey: String, now: Date = Date(), reservedForCycle: Int = 0) async -> Bool {
        await refreshStatus()
        if status == .notDetermined {
            _ = await requestAuthorization()
        }
        guard isAuthorized else { return false }

        await cancelAllMine()

        let alerts = Self.plan(items: items, isPro: isPro, dayKey: dayKey, now: now, reservedForCycle: reservedForCycle)
        guard !alerts.isEmpty else {
            scheduledCount = 0
            isActive = false
            return false
        }

        var added = 0
        for alert in alerts {
            let content = UNMutableNotificationContent()
            content.title = title(for: alert, isPro: isPro)
            content.subtitle = alert.itemName
            content.body = bodyText(for: alert, isPro: isPro)
            content.sound = Self.notificationSound()
            content.userInfo = [
                "itemID": alert.itemID,
                "dayKey": alert.dayKey,
                "sequence": alert.sequence
            ]

            let trigger: UNNotificationTrigger
            if alert.repeats {
                trigger = UNTimeIntervalNotificationTrigger(timeInterval: Double(max(1, alert.intervalMinutes) * 60),
                                                            repeats: true)
            } else {
                let delta = max(1, alert.fireDate.timeIntervalSince(now))
                trigger = UNTimeIntervalNotificationTrigger(timeInterval: delta, repeats: false)
            }

            let suffix = alert.repeats ? "repeat" : "\(alert.sequence)"
            let identifier = "\(identifierPrefix)\(alert.dayKey).\(alert.itemID).\(suffix)"
            let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

            do {
                try await center.add(request)
                added += 1
            } catch {
                continue
            }
        }

        scheduledCount = added
        isActive = added > 0
        return added > 0
    }

    /// 勾选或删除某项时，只撤销它自己的待发通知。
    func cancelItem(_ itemID: String, dayKey: String) async {
        let token = ".\(itemID)."
        let dayToken = ".\(dayKey)."

        let pending = await center.pendingNotificationRequests()
        let pendingIDs = pending.map(\.identifier).filter {
            $0.hasPrefix(identifierPrefix) && $0.contains(token) && $0.contains(dayToken)
        }
        if !pendingIDs.isEmpty {
            center.removePendingNotificationRequests(withIdentifiers: pendingIDs)
        }

        let delivered = await center.deliveredNotifications()
        let deliveredIDs = delivered.map(\.request.identifier).filter {
            $0.hasPrefix(identifierPrefix) && $0.contains(token) && $0.contains(dayToken)
        }
        if !deliveredIDs.isEmpty {
            center.removeDeliveredNotifications(withIdentifiers: deliveredIDs)
        }

        await refreshPendingState()
    }

    /// 停止连环提醒：撤销全部待发通知。
    func stopAll() async {
        await cancelAllMine()
        scheduledCount = 0
        isActive = false
    }

    /// 重新读一遍系统里的待发通知，并在 App 回到前台时清掉过期日期的旧提醒。
    func refreshPendingState(activeDayKey: String? = nil) async {
        let pending = await center.pendingNotificationRequests()
        var mine = pending.filter { $0.identifier.hasPrefix(identifierPrefix) }

        if let activeDayKey {
            let dayToken = ".\(activeDayKey)."
            let stale = mine.filter { !$0.identifier.contains(dayToken) }.map(\.identifier)
            if !stale.isEmpty {
                center.removePendingNotificationRequests(withIdentifiers: stale)
                mine = mine.filter { $0.identifier.contains(dayToken) }
            }
        }

        scheduledCount = mine.count
        isActive = !mine.isEmpty
    }

    private func cancelAllMine() async {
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

    // MARK: - 文案与声音

    private func title(for alert: PlannedAlert, isPro: Bool) -> String {
        if alert.repeats { return "MustDo · 连环提醒" }
        if isPro && alert.totalTimes > 1 {
            return "MustDo · 第 \(alert.sequence)/\(alert.totalTimes) 次提醒"
        }
        return "MustDo · 提醒"
    }

    private func bodyText(for alert: PlannedAlert, isPro: Bool) -> String {
        if alert.repeats {
            return "「\(alert.itemName)」还没盖章 · 每 \(alert.intervalMinutes) 分钟连环提醒，直到你确认"
        }
        if isPro && alert.totalTimes > 1 {
            return "「\(alert.itemName)」还没盖章 · 点进去盖个时间章"
        }
        return "该确认「\(alert.itemName)」了 · 点一下盖个时间章"
    }

    private static func notificationSound() -> UNNotificationSound {
        if Bundle.main.url(forResource: "alert", withExtension: "wav") != nil {
            return UNNotificationSound(named: UNNotificationSoundName("alert.wav"))
        }
        return .default
    }
}
