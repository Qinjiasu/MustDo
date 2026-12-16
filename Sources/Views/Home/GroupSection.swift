import SwiftUI

/// 一个分组：OUT / HOME / DAILY / MINE 标签、组名、完成计数与核对项列表。
struct GroupSection: View {
    let group: ItemGroup
    let items: [CheckItem]
    let dayKey: String
    let onToggle: (CheckItem) -> Void
    let onSwipeRight: (CheckItem) -> Void
    let onSwipeLeft: (CheckItem) -> Void
    let onProof: (CheckItem) -> Void
    let onConfig: (CheckItem) -> Void
    let onAdd: () -> Void

    @EnvironmentObject private var store: MustDoStore
    @EnvironmentObject private var storeManager: StoreManager

    private var doneCount: Int {
        items.filter { store.isChecked($0.id, dayKey: dayKey) }.count
    }

    /// 免费版只排单次通知，标签也如实显示「1次」；Pro 显示完整连环次数。
    private func displayConfig(for item: CheckItem) -> ReminderConfig {
        let raw = store.config(for: item)
        guard !storeManager.isPro else { return raw }
        return ReminderConfig(intervalMinutes: raw.intervalMinutes, times: 1, isOn: raw.isOn)
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Text(group.tag)
                    .font(Theme.mono(9, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(Theme.brass)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 5).fill(Theme.brassSoft))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(Theme.brass.opacity(0.25), lineWidth: 1))
                Text(group.name)
                    .font(.system(size: 14, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(Theme.ink)
                Spacer()
                Text("\(doneCount)/\(items.count)")
                    .font(Theme.mono(11, weight: .semibold))
                    .foregroundStyle(!items.isEmpty && doneCount == items.count ? Theme.seal : Theme.muted)
            }
            .padding(.horizontal, 2)

            VStack(spacing: 8) {
                ForEach(items) { item in
                    let config = displayConfig(for: item)
                    let checkTime = store.checkTime(item.id, dayKey: dayKey)
                    let proof = store.proofRecord(itemID: item.id, dayKey: dayKey)
                    CheckItemRow(
                        item: item,
                        config: config,
                        checkTime: checkTime,
                        proof: proof,
                        isLanding: store.stampID == item.id,
                        onToggle: { onToggle(item) },
                        onConfigTap: { onConfig(item) },
                        onProof: { onProof(item) },
                        onSwipeConfirm: { onSwipeRight(item) },
                        onSwipeUndo: { onSwipeLeft(item) }
                    )
                }
            }

            if group == .mine {
                Button(action: onAdd) {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .bold))
                        Text("新增一项核对")
                            .font(.system(size: 12.5, weight: .medium))
                    }
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Theme.rule, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
}
