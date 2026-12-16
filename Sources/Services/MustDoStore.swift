import Combine
import Foundation
import UIKit

/// 整份本机状态：自定义项、每项提醒配置、每天的时间章与凭证、近 14 天汇总。
private struct PersistedState: Codable {
    var customItems: [CheckItem] = []
    var configs: [String: ReminderConfig] = [:]
    var hiddenIDs: [String] = []
    var checks: [String: [String: Date]] = [:]
    var proofs: [String: [String: ProofRecord]] = [:]
    var days: [String: DayStamp] = [:]
    var settings: AppSettings = AppSettings()
}

/// MustDo 的全部本机数据与动作：只写 UserDefaults 与沙盒文件，不出手机、不需要账号。
@MainActor
final class MustDoStore: ObservableObject {
    @Published private(set) var customItems: [CheckItem] = []
    @Published private(set) var configs: [String: ReminderConfig] = [:]
    @Published private(set) var hiddenIDs: Set<String> = []
    @Published private(set) var checks: [String: [String: Date]] = [:]
    @Published private(set) var proofs: [String: [String: ProofRecord]] = [:]
    @Published private(set) var days: [String: DayStamp] = [:]
    @Published private(set) var settings = AppSettings()
    /// 刚盖章的那一项（用来播一次落章动画）。
    @Published private(set) var stampID: String? = nil
    /// 底部短暂提示。
    @Published var notice: Notice? = nil

    private let defaults: UserDefaults
    private static let stateKey = "mustdo.state.v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    // MARK: - 读取

    var allItems: [CheckItem] {
        BaseItems.all + customItems
    }

    var activeItems: [CheckItem] {
        allItems.filter { !hiddenIDs.contains($0.id) }
    }

    var customCount: Int {
        customItems.count
    }

    var hiddenItems: [CheckItem] {
        allItems.filter { hiddenIDs.contains($0.id) }
    }

    func item(id: String) -> CheckItem? {
        allItems.first { $0.id == id }
    }

    func config(for item: CheckItem) -> ReminderConfig {
        item.resolvedConfig(from: configs)
    }

    func items(in group: ItemGroup) -> [CheckItem] {
        activeItems.filter { $0.group == group }
    }

    func checks(for dayKey: String) -> [String: Date] {
        checks[dayKey] ?? [:]
    }

    func checkTime(_ itemID: String, dayKey: String) -> Date? {
        checks[dayKey]?[itemID]
    }

    func isChecked(_ itemID: String, dayKey: String) -> Bool {
        checks[dayKey]?[itemID] != nil
    }

    func doneCount(dayKey: String) -> Int {
        let map = checks[dayKey] ?? [:]
        return activeItems.filter { map[$0.id] != nil }.count
    }

    func totalCount() -> Int {
        activeItems.count
    }

    func allDone(dayKey: String) -> Bool {
        let items = activeItems
        guard !items.isEmpty else { return false }
        let map = checks[dayKey] ?? [:]
        return items.allSatisfy { map[$0.id] != nil }
    }

    func proofRecord(itemID: String, dayKey: String) -> ProofRecord? {
        proofs[dayKey]?[itemID]
    }

    func proofImage(_ record: ProofRecord?) -> UIImage? {
        guard let record else { return nil }
        return ProofStore.loadImage(record.filename)
    }

    func dayStamp(_ dayKey: String) -> DayStamp? {
        days[dayKey]
    }

    func storageInfo() -> (count: Int, bytes: Int) {
        var count = 0
        var bytes = 0
        for dayProofs in proofs.values {
            for record in dayProofs.values {
                count += 1
                bytes += ProofStore.byteSize(of: record.filename)
            }
        }
        return (count, bytes)
    }

    // MARK: - 盖章与撤销

    /// 确认一项：记录到秒的时间章并立刻撤销该项待发通知；全部确认后停掉连环提醒。
    @discardableResult
    func confirm(itemID: String, at date: Date = Date(), silent: Bool = false) -> Bool {
        guard let item = item(id: itemID) else { return false }
        let key = DateText.dayKey(date)
        if checks[key]?[itemID] != nil { return false }

        checks[key, default: [:]][itemID] = date
        stampID = itemID
        refreshDayRecord(dayKey: key)
        persist()

        if !silent {
            playStampFeedback()
            postNotice("已确认 \(DateText.time(date)) · 无需再回去看")
        }

        let finished = allDone(dayKey: key)
        let wasReminding = ReminderScheduler.shared.isActive
        Task { @MainActor in
            await ReminderScheduler.shared.cancelItem(itemID, dayKey: key)
            if finished {
                await ReminderScheduler.shared.stopAll()
                if wasReminding {
                    self.postNotice("全部确认 · 连环提醒已停")
                }
            }
        }

        let stamped = itemID
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 900_000_000)
            if self.stampID == stamped {
                self.stampID = nil
            }
        }
        _ = item
        return true
    }

    /// 撤销这一项的时间章（照片或凭证记录留着，重新确认后会再出现）。
    func undo(itemID: String, dayKey: String) {
        checks[dayKey]?[itemID] = nil
        if checks[dayKey]?.isEmpty == true {
            checks.removeValue(forKey: dayKey)
        }
        stampID = nil
        refreshDayRecord(dayKey: dayKey)
        persist()
        postNotice("已撤销这一项")
    }

    // MARK: - 自定义项与提醒配置

    @discardableResult
    func addItem(name: String, group: ItemGroup, intervalMinutes: Int, times: Int, dayKey: String? = nil) -> CheckItem? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let suffix = UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(10).lowercased()
        let newItem = CheckItem(id: "c\(suffix)",
                                group: group,
                                name: String(trimmed.prefix(ReminderValues.nameLimit)),
                                sub: "自定义核对",
                                intervalMinutes: max(1, intervalMinutes),
                                times: max(0, times),
                                isCustom: true)
        customItems.append(newItem)
        if let dayKey {
            refreshDayRecord(dayKey: dayKey)
        }
        persist()
        return newItem
    }

    func updateConfig(_ config: ReminderConfig, for itemID: String) {
        configs[itemID] = config
        persist()
    }

    /// 删除自定义项或隐藏基础项；今天这一项的勾与凭证一并清掉，待发通知也撤销。
    func hideItem(itemID: String, dayKey: String) {
        guard let target = item(id: itemID) else { return }
        if target.isCustom {
            customItems.removeAll { $0.id == itemID }
            configs.removeValue(forKey: itemID)
        } else {
            hiddenIDs.insert(itemID)
        }
        removeCheckAndProof(itemID: itemID, dayKey: dayKey)
        refreshDayRecord(dayKey: dayKey)
        persist()
        postNotice(target.isCustom ? "已删除" : "已隐藏，可在设置里恢复")

        Task { @MainActor in
            await ReminderScheduler.shared.cancelItem(itemID, dayKey: dayKey)
        }
    }

    func restoreItem(itemID: String, dayKey: String) {
        hiddenIDs.remove(itemID)
        refreshDayRecord(dayKey: dayKey)
        persist()
        postNotice("已恢复到清单")
    }

    /// 一键重置今天：清掉今天所有时间章与凭证。
    func resetToday(dayKey: String) {
        if let dayProofs = proofs[dayKey] {
            for record in dayProofs.values {
                ProofStore.delete(record.filename)
            }
        }
        proofs.removeValue(forKey: dayKey)
        checks.removeValue(forKey: dayKey)
        stampID = nil
        refreshDayRecord(dayKey: dayKey)
        persist()
        postNotice("今天已重置，重新走一遍")
        Task { @MainActor in
            await ReminderScheduler.shared.stopAll()
        }
    }

    // MARK: - 凭证

    /// 保存照片凭证或时间水印凭证；若这一项还没盖章，自动补一枚时间章。
    @discardableResult
    func saveProof(itemID: String, dayKey: String, kind: ProofKind, data: Data, date: Date = Date()) -> Bool {
        guard item(id: itemID) != nil else { return false }
        let payload: Data?
        switch kind {
        case .photo:
            payload = ProofStore.compress(data)
        case .text:
            payload = data
        }
        guard let payload, !payload.isEmpty else { return false }

        let filename = "\(dayKey)_\(itemID).jpg"
        do {
            try ProofStore.save(payload, filename: filename)
        } catch {
            return false
        }

        let record = ProofRecord(dayKey: dayKey, itemID: itemID, createdAt: date, kind: kind, filename: filename)
        proofs[dayKey, default: [:]][itemID] = record
        persist()

        let wasChecked = isChecked(itemID, dayKey: dayKey)
        if !wasChecked {
            _ = confirm(itemID: itemID, at: date, silent: true)
            playStampFeedback()
        }
        postNotice((kind == .photo ? "照片凭证已存好" : "时间水印凭证已生成") + " · 只在本机")
        return true
    }

    func deleteProof(itemID: String, dayKey: String) {
        if let record = proofs[dayKey]?[itemID] {
            ProofStore.delete(record.filename)
        }
        proofs[dayKey]?[itemID] = nil
        if proofs[dayKey]?.isEmpty == true {
            proofs.removeValue(forKey: dayKey)
        }
        persist()
        postNotice("凭证已删除")
    }

    // MARK: - 设置

    func setSound(_ enabled: Bool) {
        settings.sound = enabled
        persist()
    }

    func setHaptic(_ enabled: Bool) {
        settings.haptic = enabled
        persist()
    }

    func playStampFeedback() {
        if settings.haptic {
            let generator = UIImpactFeedbackGenerator(style: .rigid)
            generator.prepare()
            generator.impactOccurred()
        }
        if settings.sound {
            SoundPlayer.shared.play(.stamp)
        }
    }

    func playPreviewFeedback() {
        if settings.haptic {
            let generator = UINotificationFeedbackGenerator()
            generator.prepare()
            generator.notificationOccurred(.success)
        }
        if settings.sound {
            SoundPlayer.shared.play(.alert)
        }
    }

    // MARK: - 近 14 天与连续天数

    func ensureDay(_ dayKey: String) {
        if days[dayKey] == nil {
            refreshDayRecord(dayKey: dayKey)
            persist()
        }
    }

    /// 按当前清单重算某天汇总：已确认数、总数、是否全部确认。
    func refreshDayRecord(dayKey: String) {
        let items = activeItems
        let total = items.count
        let map = checks[dayKey] ?? [:]
        let doneNow = items.filter { map[$0.id] != nil }.count
        days[dayKey] = DayStamp(done: doneNow, total: total, all: total > 0 && doneNow == total)
    }

    /// 连续全部确认的天数：今天还没全确认时从昨天往前数，与 Mini-App 逻辑一致。
    func streak(dayKey: String, now: Date = Date()) -> Int {
        var cursor = DateText.startOfDay(now)
        if days[dayKey]?.all != true {
            cursor = DateText.day(cursor, offsetBy: -1)
        }
        var count = 0
        var guardCount = 0
        while guardCount < 400 {
            guardCount += 1
            let key = DateText.dayKey(cursor)
            if let stamp = days[key], stamp.all, stamp.total > 0 {
                count += 1
                cursor = DateText.day(cursor, offsetBy: -1)
            } else {
                break
            }
        }
        return count
    }

    /// 导出今天的打卡记录为纯文本，交给系统分享面板。
    func exportText(dayKey: String) -> String {
        let items = activeItems
        let base = DateText.date(fromDayKey: dayKey) ?? Date()
        var lines = ["MustDo · 今日打卡记录", "\(dayKey) \(DateText.weekdayCN(base))", ""]
        let map = checks[dayKey] ?? [:]
        for item in items {
            let prefix: String
            if let time = map[item.id] {
                prefix = "[✔ \(DateText.time(time))] "
            } else {
                prefix = "[  ] "
            }
            var line = prefix + item.name
            if !item.sub.isEmpty {
                line += "（\(item.sub)）"
            }
            if proofs[dayKey]?[item.id] != nil {
                line += " + 凭证"
            }
            lines.append(line)
        }
        let doneNow = items.filter { map[$0.id] != nil }.count
        lines.append("")
        lines.append("已确认 \(doneNow)/\(items.count) · 全在本机记录，未上传")
        return lines.joined(separator: "\n")
    }

    // MARK: - 提示

    func postNotice(_ text: String) {
        let current = Notice(text: text)
        notice = current
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if self.notice?.id == current.id {
                self.notice = nil
            }
        }
    }

    // MARK: - 存档

    private func removeCheckAndProof(itemID: String, dayKey: String) {
        checks[dayKey]?[itemID] = nil
        if checks[dayKey]?.isEmpty == true {
            checks.removeValue(forKey: dayKey)
        }
        if let record = proofs[dayKey]?[itemID] {
            ProofStore.delete(record.filename)
        }
        proofs[dayKey]?[itemID] = nil
        if proofs[dayKey]?.isEmpty == true {
            proofs.removeValue(forKey: dayKey)
        }
    }

    private func load() {
        guard let data = defaults.data(forKey: Self.stateKey),
              let state = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            return
        }
        customItems = state.customItems
        configs = state.configs
        hiddenIDs = Set(state.hiddenIDs)
        checks = state.checks
        proofs = state.proofs
        days = state.days
        settings = state.settings
    }

    private func persist() {
        var state = PersistedState()
        state.customItems = customItems
        state.configs = configs
        state.hiddenIDs = Array(hiddenIDs)
        state.checks = checks
        state.proofs = proofs
        state.days = days
        state.settings = settings
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults.set(data, forKey: Self.stateKey)
    }
}
