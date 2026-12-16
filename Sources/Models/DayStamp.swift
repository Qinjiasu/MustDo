import Foundation

/// 某一天的盖章汇总，用于近 14 天条与连续天数。
struct DayStamp: Codable, Hashable {
    var done: Int
    var total: Int
    var all: Bool
}

enum ProofKind: String, Codable, Hashable {
    case photo
    case text

    var label: String {
        switch self {
        case .photo: return "照片凭证"
        case .text: return "时间水印凭证"
        }
    }
}

/// 一条留证记录：照片或生成的时间水印凭证，文件落在本机沙盒里。
struct ProofRecord: Codable, Hashable, Identifiable {
    var dayKey: String
    var itemID: String
    var createdAt: Date
    var kind: ProofKind
    var filename: String

    var id: String { "\(dayKey)-\(itemID)" }
}

/// 本机设置：提示音与触感。
struct AppSettings: Codable, Hashable {
    var sound: Bool = true
    var haptic: Bool = true
}

/// 一条会短暂出现的底部提示。
struct Notice: Identifiable, Equatable {
    let id = UUID()
    let text: String
}
