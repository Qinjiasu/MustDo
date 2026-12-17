import Combine
import SwiftUI

/// 白天 / 晚上：跟随系统、强制白天、强制晚上。
enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "白天"
        case .dark: return "晚上"
        }
    }

    var symbol: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }

    /// `nil` 表示交给系统。
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// 外观偏好存在本机，下次打开照旧。
@MainActor
final class AppearanceStore: ObservableObject {
    static let shared = AppearanceStore()

    @Published private(set) var mode: AppAppearance = .system

    private let defaults: UserDefaults
    private static let storageKey = "mustdo.appearance.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let raw = defaults.string(forKey: Self.storageKey) ?? ""
        self.mode = AppAppearance(rawValue: raw) ?? .system
    }

    var colorScheme: ColorScheme? { mode.colorScheme }

    func set(_ mode: AppAppearance) {
        guard self.mode != mode else { return }
        self.mode = mode
        defaults.set(mode.rawValue, forKey: Self.storageKey)
    }

    /// 顶栏一键切换：现在是深色就转白天，否则转晚上。
    func toggle(from current: ColorScheme) {
        set(current == .dark ? .light : .dark)
    }
}
