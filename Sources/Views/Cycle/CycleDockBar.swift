import SwiftUI

/// 周期闹钟页的底部悬浮条：已排通知数 + 新建按钮。
struct CycleDockBar: View {
    let alarmCount: Int
    let enabledCount: Int
    let scheduledCount: Int
    var onAdd: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(enabledCount)/\(alarmCount)")
                    .font(Theme.mono(15, weight: .bold))
                    .foregroundStyle(Theme.ink)
                Text(scheduledCount > 0 ? "已排 \(scheduledCount) 条" : "周期闹钟")
                    .font(.system(size: 9.5, weight: .medium))
                    .tracking(0.6)
                    .foregroundStyle(Theme.muted)
            }
            .frame(width: 62, alignment: .leading)

            Button(action: onAdd) {
                HStack(spacing: 7) {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 14, weight: .semibold))
                    Text("新建周期闹钟")
                        .font(.system(size: 14.5, weight: .bold))
                        .tracking(0.5)
                }
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(RoundedRectangle(cornerRadius: 13)
                    .fill(LinearGradient(colors: [Theme.sealBright, Theme.sealDeep],
                                         startPoint: .topLeading,
                                         endPoint: .bottomTrailing)))
                .shadow(color: Theme.sealDeep.opacity(0.45), radius: 9, x: 0, y: 7)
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
}
