import SwiftUI

/// 连环提醒进行中的横幅：显示已排定的系统通知条数与还剩几项，可随时停止。
struct RemindBanner: View {
    let scheduledCount: Int
    let remaining: Int
    var onStop: () -> Void

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: "bell.fill")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(Color.white)
            VStack(alignment: .leading, spacing: 1) {
                Text("连环提醒进行中")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Color.white)
                Text("已排定 \(scheduledCount) 条本地通知 · 还差 \(remaining) 项")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.85))
            }
            Spacer(minLength: 6)
            Button(action: onStop) {
                Text("停止")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.white.opacity(0.2)))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(LinearGradient(colors: [Theme.sealBright, Theme.sealDeep],
                                     startPoint: .topLeading,
                                     endPoint: .bottomTrailing))
        )
        .shadow(color: Theme.sealDeep.opacity(0.45), radius: 10, x: 0, y: 9)
    }
}
