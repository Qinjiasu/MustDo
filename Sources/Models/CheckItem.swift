import Foundation

/// 四个分组，与 Mini-App 预览一一对应。
enum ItemGroup: String, Codable, CaseIterable, Identifiable, Hashable {
    case out
    case home
    case daily
    case mine

    var id: String { rawValue }

    var name: String {
        switch self {
        case .out: return "出门检查"
        case .home: return "居家安全"
        case .daily: return "每日必做"
        case .mine: return "自定义"
        }
    }

    var tag: String {
        switch self {
        case .out: return "OUT"
        case .home: return "HOME"
        case .daily: return "DAILY"
        case .mine: return "MINE"
        }
    }

    var hint: String {
        switch self {
        case .out: return "锁门 · 燃气 · 电源"
        case .home: return "水 · 窗 · 灯"
        case .daily: return "吃药 · 充电 · 闹钟"
        case .mine: return "自己的核对项"
        }
    }
}

/// 一项提醒的配置：间隔几分钟、连环几次、要不要参与。
///
/// `times == 0` 表示「一直响」：Pro 下会排一条重复触发的本地通知，直到盖章或手动停。
struct ReminderConfig: Codable, Hashable {
    var intervalMinutes: Int
    var times: Int
    var isOn: Bool

    /// 迷你 App 标签文案：`每3分 · 5次` / `每3分 · 一直` / `提醒关`。
    var label: String {
        if !isOn { return "提醒关" }
        let countText = times > 0 ? "\(times)次" : "一直"
        return "每\(intervalMinutes)分 · \(countText)"
    }

    static func defaultFor(_ item: CheckItem) -> ReminderConfig {
        ReminderConfig(intervalMinutes: item.intervalMinutes,
                       times: item.times,
                       isOn: item.intervalMinutes > 0)
    }
}

/// 一条核对项：基础清单里的 10 项或用户自己加的自定义项。
struct CheckItem: Identifiable, Codable, Hashable {
    var id: String
    var group: ItemGroup
    var name: String
    var sub: String
    var intervalMinutes: Int
    var times: Int
    var isCustom: Bool
}

/// Mini-App 预置的 10 条核对项（id、分组、名称、副标题、间隔与次数完全一致）。
enum BaseItems {
    static let all: [CheckItem] = [
        CheckItem(id: "o1", group: .out, name: "反锁门", sub: "门锁 · 拉一下确认", intervalMinutes: 3, times: 5, isCustom: false),
        CheckItem(id: "o2", group: .out, name: "关燃气", sub: "灶台开关 + 总阀", intervalMinutes: 1, times: 5, isCustom: false),
        CheckItem(id: "o3", group: .out, name: "拔插头 · 关电器", sub: "充电器 / 水壶 / 台灯", intervalMinutes: 3, times: 3, isCustom: false),
        CheckItem(id: "o4", group: .out, name: "钥匙 · 钱包 · 手机", sub: "口袋三样", intervalMinutes: 1, times: 3, isCustom: false),
        CheckItem(id: "h1", group: .home, name: "关水龙头", sub: "厨房 + 洗手台", intervalMinutes: 5, times: 3, isCustom: false),
        CheckItem(id: "h2", group: .home, name: "关窗 · 关灯", sub: "阳台 / 卧室 / 客厅", intervalMinutes: 5, times: 3, isCustom: false),
        CheckItem(id: "d1", group: .daily, name: "吃药", sub: "按剂量吃完", intervalMinutes: 5, times: 3, isCustom: false),
        CheckItem(id: "d2", group: .daily, name: "手机充电 · 定闹钟", sub: "睡前看一眼", intervalMinutes: 0, times: 0, isCustom: false),
        CheckItem(id: "m1", group: .mine, name: "抢单前核对", sub: "价格 / 数量 / 网络", intervalMinutes: 1, times: 3, isCustom: false),
        CheckItem(id: "m2", group: .mine, name: "会议前准备", sub: "静音 / 麦克风 / 共享", intervalMinutes: 3, times: 3, isCustom: false)
    ]
}

/// 可选值与上限。
enum ReminderValues {
    static let intervals = [1, 3, 5, 10]
    static let times = [3, 5, 10, 0]
    /// iOS 每个 App 最多 64 条待发本地通知，留一点余量排 60 条。
    static let maxPending = 60
    /// 周期闹钟最多占多少条待发通知；剩下的额度留给打卡连环提醒。
    static let cycleReserve = 24
    /// 免费版最多能建几个周期闹钟。
    static let freeCycleAlarmLimit = 1
    /// 免费版最多能自定义几项。
    static let freeCustomLimit = 2
    static let nameLimit = 18
}

extension CheckItem {
    func resolvedConfig(from configs: [String: ReminderConfig]) -> ReminderConfig {
        configs[id] ?? ReminderConfig.defaultFor(self)
    }
}
