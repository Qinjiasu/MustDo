import SwiftUI
import UIKit

/// 米纸底：浅色是暖黄纸面，深色是墨褐，加一点很淡的横向纸纹与顶部柔光。
struct PaperBackground: View {
    var body: some View {
        ZStack {
            Theme.paper
            LinearGradient(colors: [Color.adaptive(light: "FFFCF4", dark: "504026").opacity(0.55), Color.clear],
                           startPoint: .top,
                           endPoint: .center)
            Canvas { context, size in
                let lineColor = Color.adaptive(light: "7A603A", dark: "FFF0D2").opacity(0.04)
                var y: CGFloat = 0
                while y < size.height {
                    var path = Path()
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: size.width, y: y))
                    context.stroke(path, with: .color(lineColor), lineWidth: 1)
                    y += 3
                }
            }
        }
        .ignoresSafeArea()
    }
}

/// 朱红圆章的勾形。
struct CheckShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.width * 0.10, y: rect.height * 0.52))
        path.addLine(to: CGPoint(x: rect.width * 0.37, y: rect.height * 0.80))
        path.addLine(to: CGPoint(x: rect.width * 0.92, y: rect.height * 0.20))
        return path
    }
}

/// 盖在清单左侧的朱红落章：双圈 + 对勾，落章时从大到小旋进。
struct SealMark: View {
    let rotation: Double
    var animate: Bool = false

    @State private var landed = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(Theme.seal, lineWidth: 2.4)
            Circle()
                .strokeBorder(Theme.seal.opacity(0.8), style: StrokeStyle(lineWidth: 1, dash: [2.2, 3.2]))
                .padding(5.6)
            CheckShape()
                .stroke(Theme.seal, style: StrokeStyle(lineWidth: 3.4, lineCap: .round, lineJoin: .round))
                .padding(11)
        }
        .frame(width: 42, height: 42)
        .rotationEffect(.degrees(rotation + ((animate && !landed) ? -16 : 0)))
        .scaleEffect((animate && !landed) ? 1.9 : 1)
        .opacity((animate && !landed) ? 0 : 1)
        .onAppear {
            guard animate else { return }
            withAnimation(.spring(response: 0.42, dampingFraction: 0.58)) {
                landed = true
            }
        }
    }
}

/// 每个 sheet 顶部的标题 + 关闭按钮。
struct SheetHeader: View {
    let title: String
    var onClose: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
                .font(Theme.display(19))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
            Spacer(minLength: 8)
            Button(action: onClose) {
                Text("关闭")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.ink2)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Theme.card2))
                    .overlay(Capsule().stroke(Theme.rule, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }
}

/// 底部常驻的 `@Qgg1688` 引流入口和小字说明。
struct XFooter: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 10) {
            Button {
                if let url = URL(string: "https://x.com/Qgg1688") {
                    openURL(url)
                }
            } label: {
                HStack(spacing: 6) {
                    Text("𝕏").font(.system(size: 15, weight: .bold))
                    Text("@Qgg1688").font(Theme.mono(13, weight: .bold))
                }
                .foregroundStyle(Theme.ink2)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(Capsule().fill(Theme.card))
                .overlay(Capsule().stroke(Theme.rule, lineWidth: 1))
            }
            .buttonStyle(.plain)

            Text("打卡时间与凭证只存在这台设备，不上传\n系统本地通知，锁屏也能连环提醒")
                .font(.system(size: 10.5))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 26)
    }
}

/// 一轮可点选的胶囊（提醒间隔、次数、分组都用它）。
struct ChoiceChips: View {
    let options: [ChoiceOption]
    let selected: Int
    var locked: Bool = false
    var onSelect: (Int) -> Void

    struct ChoiceOption: Identifiable {
        let value: Int
        let label: String
        var id: Int { value }
    }

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 66), spacing: 6)], alignment: .leading, spacing: 6) {
            ForEach(options) { option in
                Button {
                    onSelect(option.value)
                } label: {
                    HStack(spacing: 4) {
                        if locked {
                            Image(systemName: "lock.fill").font(.system(size: 9, weight: .bold))
                        }
                        Text(option.label)
                            .font(.system(size: 12.5, weight: option.value == selected ? .semibold : .regular))
                    }
                    .foregroundStyle(option.value == selected ? Color.white : Theme.ink2)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(RoundedRectangle(cornerRadius: 10).fill(option.value == selected ? Theme.seal : Theme.card2))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(option.value == selected ? Theme.seal : Theme.rule, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// 设置 / 编辑器里的一行开关。
struct ToggleRow: View {
    let title: String
    let detail: String
    let isOn: Bool
    var onToggle: (Bool) -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                Text(detail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Toggle("", isOn: Binding(get: { isOn }, set: { onToggle($0) }))
                .labelsHidden()
                .tint(Theme.seal)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 13).fill(Theme.card2))
        .overlay(RoundedRectangle(cornerRadius: 13).stroke(Theme.rule2, lineWidth: 1))
    }
}

/// 像 Mini-App 一样的圆角选项卡按钮。
struct OptionRow: View {
    let icon: String
    let title: String
    let detail: String
    var tint: Color = Theme.ink2
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10).fill(Theme.card)
                    RoundedRectangle(cornerRadius: 10).stroke(Theme.rule, lineWidth: 1)
                    Image(systemName: icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(tint)
                }
                .frame(width: 36, height: 36)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                    Text(detail)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 11)
            .background(RoundedRectangle(cornerRadius: 13).fill(Theme.card2))
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(Theme.rule2, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
