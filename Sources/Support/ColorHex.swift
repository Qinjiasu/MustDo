import Foundation
import SwiftUI
import UIKit

extension UIColor {
    /// 从 `#B23226` 或 `B23226` 建色，解析失败时退回深墨色。
    convenience init(hex: String) {
        var value = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.hasPrefix("#") {
            value.removeFirst()
        }
        var raw: UInt64 = 0
        guard value.count == 6, Scanner(string: value).scanHexInt64(&raw) else {
            self.init(red: 0.14, green: 0.11, blue: 0.08, alpha: 1)
            return
        }
        let red = CGFloat((raw & 0xFF0000) >> 16) / 255
        let green = CGFloat((raw & 0x00FF00) >> 8) / 255
        let blue = CGFloat(raw & 0x0000FF) / 255
        self.init(red: red, green: green, blue: blue, alpha: 1)
    }
}

extension Color {
    init(hex: String) {
        self.init(uiColor: UIColor(hex: hex))
    }

    /// 浅色 / 深色两套取值，跟随系统外观切换。
    static func adaptive(light: String, dark: String) -> Color {
        Color(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}
