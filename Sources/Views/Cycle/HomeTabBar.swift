import SwiftUI

/// 首页的两个视图：今日打卡 / 周期闹钟。
enum HomeTab: String, CaseIterable, Identifiable {
    case check
    case cycle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .check: return "今日打卡"
        case .cycle: return "周期闹钟"
        }
    }
}

/// 顶栏下面的两档切换，用米纸胶囊做成，和 MustDo 的印章风格一致。
struct HomeTabBar: View {
    @Binding var tab: HomeTab
    let alarmCount: Int

    var body: some View {
        HStack(spacing: 5) {
            tabButton(.check, badge: nil)
            tabButton(.cycle, badge: alarmCount)
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.card2))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.rule2, lineWidth: 1))
    }

    @ViewBuilder
    private func tabButton(_ target: HomeTab, badge: Int?) -> some View {
        let selected = tab == target
        Button {
            withAnimation(.easeOut(duration: 0.18)) {
                tab = target
            }
        } label: {
            HStack(spacing: 6) {
                Text(target.title)
                    .font(.system(size: 13, weight: selected ? .bold : .semibold))
                if let badge, badge > 0 {
                    Text("\(badge)")
                        .font(Theme.mono(9.5, weight: .semibold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(selected ? Theme.sealSoft : Theme.card))
                        .overlay(Capsule().stroke(selected ? Color.clear : Theme.rule, lineWidth: 1))
                }
            }
            .foregroundStyle(selected ? Theme.seal : Theme.ink2)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(RoundedRectangle(cornerRadius: 10).fill(selected ? Theme.card : Color.clear))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(selected ? Theme.rule : Color.clear, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}
