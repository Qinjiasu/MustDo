import SwiftUI

/// 底部悬浮条：已确认进度 + 主按钮（开启 / 停止连环提醒，或今天已全部确认）。
struct DockBar: View {
    let done: Int
    let total: Int
    let isReminding: Bool
    let allDone: Bool
    var onPrimary: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(done)/\(total)")
                    .font(Theme.mono(15, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text("已确认")
                    .font(.system(size: 9.5, weight: .medium))
                    .tracking(0.6)
                    .foregroundStyle(Theme.muted)
            }
            .frame(width: 52, alignment: .leading)

            Button(action: onPrimary) {
                HStack(spacing: 7) {
                    Image(systemName: iconName)
                        .font(.system(size: 14, weight: .semibold))
                    Text(buttonTitle)
                        .font(.system(size: 14.5, weight: .bold))
                        .tracking(0.5)
                }
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(RoundedRectangle(cornerRadius: 13).fill(backgroundGradient))
                .shadow(color: shadowColor, radius: 9, x: 0, y: 7)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .background(RoundedRectangle(cornerRadius: 18).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.rule, lineWidth: 1))
        .shadow(color: Color.black.opacity(0.15), radius: 14, x: 0, y: 10)
        .padding(.horizontal, 12)
        .padding(.top, 6)
        .padding(.bottom, 4)
        .background(
            LinearGradient(colors: [Theme.paper.opacity(0), Theme.paper, Theme.paper],
                           startPoint: .top,
                           endPoint: .bottom)
                .ignoresSafeArea(edges: .bottom)
                .allowsHitTesting(false)
        )
    }

    private var buttonTitle: String {
        if isReminding { return "停止连环提醒" }
        if allDone { return "今天全部确认" }
        return "开启连环提醒"
    }

    private var iconName: String {
        if isReminding { return "bell.slash.fill" }
        if allDone { return "checkmark.circle.fill" }
        return "bell.fill"
    }

    private var backgroundGradient: LinearGradient {
        if isReminding {
            return LinearGradient(colors: [Color(hex: "5B4A38"), Color(hex: "3D3125")],
                                  startPoint: .topLeading,
                                  endPoint: .bottomTrailing)
        }
        if allDone {
            return LinearGradient(colors: [Color(hex: "B08A3E"), Color(hex: "7A5A24")],
                                  startPoint: .topLeading,
                                  endPoint: .bottomTrailing)
        }
        return LinearGradient(colors: [Theme.sealBright, Theme.sealDeep],
                              startPoint: .topLeading,
                              endPoint: .bottomTrailing)
    }

    private var shadowColor: Color {
        if isReminding { return Color.black.opacity(0.35) }
        if allDone { return Color(hex: "7A5A24").opacity(0.4) }
        return Theme.sealDeep.opacity(0.45)
    }
}
