import SwiftUI

/// 米纸、墨字、朱红印章与黄铜：与 MustDo Mini-App 同一套配色，深浅色各一档。
///
/// 全部写成只读计算属性：既跟着系统的深浅色走，也不留下共享的可变状态。
enum Theme {
    // 纸面
    static var paper: Color { .adaptive(light: "EFE5D4", dark: "14110D") }
    static var paper2: Color { .adaptive(light: "E6DAC4", dark: "1B1711") }
    static var card: Color { .adaptive(light: "FDF9F0", dark: "1E1A14") }
    static var card2: Color { .adaptive(light: "F6EEDD", dark: "251F18") }

    // 墨与线
    static var ink: Color { .adaptive(light: "231A12", dark: "F4ECDD") }
    static var ink2: Color { .adaptive(light: "584734", dark: "CBBDA6") }
    static var muted: Color { .adaptive(light: "8D7B64", dark: "9A8A74") }
    static var rule: Color { .adaptive(light: "E0D2B9", dark: "3A3126") }
    static var rule2: Color { .adaptive(light: "EEE3CF", dark: "2C251C") }

    // 朱红印泥
    static var seal: Color { .adaptive(light: "B23226", dark: "E2675A") }
    static var sealDeep: Color { .adaptive(light: "8F2419", dark: "A83B33") }
    static var sealBright: Color { .adaptive(light: "C0392B", dark: "C4503F") }
    static var sealSoft: Color { .adaptive(light: "F8ECE4", dark: "33201B") }
    static var blush: Color { .adaptive(light: "F8ECE4", dark: "221A15") }

    // 黄铜与金
    static var brass: Color { .adaptive(light: "A07A35", dark: "D8AE63") }
    static var brassSoft: Color { .adaptive(light: "F1E7D2", dark: "33291B") }
    static var gold: Color { .adaptive(light: "B08A3E", dark: "D7AE5C") }
    static var goldDeep: Color { .adaptive(light: "7A5A24", dark: "9E7B38") }

    // Pro 卡（深棕配金）
    static var proTop: Color { Color(hex: "2A2114") }
    static var proBottom: Color { Color(hex: "1B1610") }
    static var proText: Color { Color(hex: "F4E7C8") }
    static var proGold: Color { Color(hex: "D7AE5C") }
    static var proGoldSoft: Color { Color(hex: "F2D391") }

    static let corner: CGFloat = 15

    static func display(_ size: CGFloat, weight: Font.Weight = .black) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func text(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
}
