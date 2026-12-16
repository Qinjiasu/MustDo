import SwiftUI
import UIKit

/// 一条核对项：左边朱红落章 / 虚线空章，中间名称与提醒标签，右边拍照留证；
/// 点印章或名称盖章（已盖章则询问撤销），右滑确认、左滑撤销。
struct CheckItemRow: View {
    let item: CheckItem
    let config: ReminderConfig
    let checkTime: Date?
    let proof: ProofRecord?
    let isLanding: Bool
    var onToggle: () -> Void
    var onConfigTap: () -> Void
    var onProof: () -> Void
    var onSwipeConfirm: () -> Void
    var onSwipeUndo: () -> Void

    @State private var offset: CGFloat = 0
    @State private var isDragging = false

    private static let threshold: CGFloat = 58
    private static let maxOffset: CGFloat = 110

    private var isChecked: Bool {
        checkTime != nil
    }

    private var rotation: Double {
        Self.rotation(for: item.id)
    }

    var body: some View {
        ZStack {
            swipeBackground
            rowContent
                .offset(x: offset)
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.corner))
        .background(RoundedRectangle(cornerRadius: Theme.corner).fill(Theme.card2))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.corner)
                .stroke(isChecked ? Theme.seal.opacity(0.2) : Theme.rule2, lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.07), radius: 10, x: 0, y: 7)
        .simultaneousGesture(swipeGesture)
    }

    // MARK: - 背景与内容

    private var swipeBackground: some View {
        ZStack {
            if offset > 0 {
                LinearGradient(colors: [Theme.sealDeep, Theme.sealBright], startPoint: .leading, endPoint: .trailing)
            } else if offset < 0 {
                LinearGradient(colors: [Theme.muted, Theme.ink2], startPoint: .leading, endPoint: .trailing)
            } else {
                Theme.card2
            }
            HStack {
                if offset > 0 {
                    Text("确认")
                        .font(.system(size: 12.5, weight: .bold))
                        .tracking(1)
                        .foregroundStyle(Color.white.opacity(0.85))
                    Spacer()
                } else if offset < 0 {
                    Spacer()
                    Text("撤销")
                        .font(.system(size: 12.5, weight: .bold))
                        .tracking(1)
                        .foregroundStyle(Color.white.opacity(0.85))
                }
            }
            .padding(.horizontal, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var rowContent: some View {
        HStack(spacing: 11) {
            HStack(spacing: 11) {
                sealButton

                VStack(alignment: .leading, spacing: 3) {
                    Button(action: onToggle) {
                        Text(item.name)
                            .font(.system(size: 15.5, weight: .semibold))
                            .tracking(0.2)
                            .foregroundStyle(isChecked ? Theme.ink2 : Theme.ink)
                            .lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if let checkTime {
                        HStack(spacing: 4) {
                            Text("已确认").font(.system(size: 10.5))
                            Text(DateText.time(checkTime)).font(Theme.mono(11.5, weight: .semibold))
                            Text("· 无需再回去看").font(.system(size: 10.5))
                        }
                        .foregroundStyle(Theme.seal)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    } else {
                        HStack(spacing: 6) {
                            Button(action: onConfigTap) {
                                Text(config.label)
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(config.isOn ? Theme.brass : Theme.muted)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 1.5)
                                    .background(Capsule().fill(config.isOn ? Theme.brassSoft : Color.clear))
                                    .overlay(Capsule().stroke(config.isOn ? Theme.brass.opacity(0.25) : Theme.rule, lineWidth: 1))
                            }
                            .buttonStyle(.plain)

                            if !item.sub.isEmpty {
                                Text(item.sub)
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.muted)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
            }
            .padding(.leading, 10)

            Spacer(minLength: 0)

            proofButton
                .padding(.trailing, 12)
        }
        .padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: Theme.corner).fill(isChecked ? Theme.blush : Theme.card))
    }

    private var sealButton: some View {
        Button(action: onToggle) {
            ZStack {
                if isChecked {
                    SealMark(rotation: rotation, animate: isLanding)
                        .id(isLanding ? "land-\(item.id)-\(checkTime?.timeIntervalSince1970 ?? 0)" : "seal-\(item.id)")
                } else {
                    RoundedRectangle(cornerRadius: 11)
                        .strokeBorder(Theme.rule, style: StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                        .frame(width: 42, height: 42)
                        .overlay(Circle().fill(Theme.rule).frame(width: 5, height: 5))
                }
            }
            .frame(width: 42, height: 42)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isChecked ? "撤销 \(item.name)" : "确认 \(item.name)")
    }

    private var proofButton: some View {
        Button(action: onProof) {
            ZStack {
                if isChecked, let proof {
                    ProofThumbnail(record: proof)
                } else {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Theme.card2)
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Theme.rule2, lineWidth: 1))
                        .overlay(
                            Image(systemName: "camera")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.muted)
                        )
                        .frame(width: 30, height: 38)
                }
            }
            .frame(width: 30, height: 38)
            .clipShape(RoundedRectangle(cornerRadius: 7))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(Theme.rule2, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isChecked && proof != nil ? "查看凭证" : "拍照留证")
    }

    // MARK: - 滑动手势

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                let dx = value.translation.width
                let dy = value.translation.height
                if !isDragging {
                    guard abs(dx) > abs(dy), abs(dx) > 6 else { return }
                    isDragging = true
                }
                offset = max(-Self.maxOffset, min(Self.maxOffset, dx))
            }
            .onEnded { _ in
                guard isDragging else { return }
                let finalOffset = offset
                isDragging = false
                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                    offset = 0
                }
                if finalOffset > Self.threshold {
                    onSwipeConfirm()
                } else if finalOffset < -Self.threshold {
                    if isChecked {
                        onSwipeUndo()
                    }
                }
            }
    }

    static func rotation(for id: String) -> Double {
        var hash = 0
        for scalar in id.unicodeScalars {
            hash = (hash * 31 + Int(scalar.value)) % 997
        }
        return Double((hash % 11) - 5)
    }
}

/// 清单右侧的凭证缩略图。
struct ProofThumbnail: View {
    let record: ProofRecord
    @State private var image: UIImage?

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Group {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Theme.card2
                }
            }
            .frame(width: 30, height: 38)
            .clipped()

            Circle()
                .fill(Theme.seal)
                .frame(width: 6, height: 6)
                .overlay(Circle().stroke(Color.white.opacity(0.8), lineWidth: 1))
                .padding(.top, 2)
                .padding(.trailing, 2)
        }
        .task(id: record.filename) {
            image = ProofStore.loadImage(record.filename)
        }
    }
}
