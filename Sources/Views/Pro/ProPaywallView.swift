import SwiftUI

/// 碰到免费额度或 Pro 功能时弹出来的付费墙。
struct ProPaywallView: View {
    let reason: String

    @EnvironmentObject private var storeManager: StoreManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    Text("MUSTDO PRO")
                        .font(Theme.mono(10, weight: .medium))
                        .tracking(2.6)
                        .foregroundStyle(Theme.gold)

                    Text("¥8.00 / $0.99 终身版 · 一次买断")
                        .font(Theme.display(22, weight: .bold))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 12)

                    Text(reason + " · 无订阅、无续费")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                .padding(.top, 16)

                VStack(alignment: .leading, spacing: 13) {
                    featureRow(icon: "list.bullet",
                               title: "无限自定义核对项",
                               detail: "免费版最多 \(ReminderValues.freeCustomLimit) 项，Pro 想加多少加多少")
                    featureRow(icon: "bell.and.waves.left.and.right",
                               title: "连环高密度本地通知",
                               detail: "每项按 1 / 3 / 5 / 10 分钟连环提醒 3 / 5 / 10 次或一直响，确认后自动停")
                    featureRow(icon: "camera.viewfinder",
                               title: "拍照 / 水印留证",
                               detail: "拍一张或生成带时间章的凭证图，只存在这台设备")
                    featureRow(icon: "calendar.badge.clock",
                               title: "不限个数的周期闹钟",
                               detail: "固定 21 天（也可 7 / 14 / 30 或任意天数）按日期循环，免费版可建 \(ReminderValues.freeCycleAlarmLimit) 个")
                    featureRow(icon: "circle.lefthalf.filled",
                               title: "白天 / 晚上一键切换",
                               detail: "顶栏太阳 / 月亮按钮，也可以在设置里选跟随系统、白天或晚上")
                    featureRow(icon: "infinity",
                               title: "一次买断 · 支持家人共享",
                               detail: "后续版本不再收费，不是订阅")
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Theme.card)
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.rule, lineWidth: 1))
                )
                .padding(.horizontal, 16)

                Spacer(minLength: 0)

                if let error = storeManager.errorMessage {
                    Text(error)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.seal)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                VStack(spacing: 12) {
                    Button {
                        Task {
                            let success = await storeManager.purchasePro()
                            if success { dismiss() }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if storeManager.isPurchasing {
                                ProgressView()
                                    .progressViewStyle(.circular)
                                    .tint(Theme.paper)
                            } else {
                                Text("以 \(storeManager.displayPrice) 解锁终身版")
                                    .font(.system(size: 16, weight: .bold))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .foregroundStyle(Color.white)
                        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.ink))
                    }
                    .buttonStyle(.plain)
                    .disabled(storeManager.isPurchasing)

                    HStack(spacing: 22) {
                        Button("恢复购买") {
                            Task {
                                await storeManager.restorePurchases()
                                if storeManager.isPro { dismiss() }
                            }
                        }
                        Button("以后再说") { dismiss() }
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.muted)
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
            }
            .background(Theme.paper.ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                        .font(.system(size: 14, weight: .semibold))
                }
            }
        }
        .presentationDetents([.large])
    }

    private func featureRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.seal)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(detail)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
