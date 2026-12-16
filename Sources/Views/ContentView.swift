import Combine
import SwiftUI
import UIKit

/// 首页弹出哪一种 sheet。
enum HomeSheet: Identifiable {
    case settings
    case add
    case item(String)
    case proof(itemID: String, viewer: Bool)
    case paywall(String)

    var id: String {
        switch self {
        case .settings:
            return "settings"
        case .add:
            return "add"
        case .item(let id):
            return "item-\(id)"
        case .proof(let itemID, let viewer):
            return "proof-\(itemID)-\(viewer ? "v" : "p")"
        case .paywall(let reason):
            return "paywall-\(reason)"
        }
    }
}

private struct UndoTarget: Identifiable {
    let id: String
    let name: String
    let timeText: String
}

/// MustDo 主界面：玄关挂牌、分组清单、连环提醒横幅与底部主按钮。
struct ContentView: View {
    @EnvironmentObject private var store: MustDoStore
    @EnvironmentObject private var storeManager: StoreManager
    @EnvironmentObject private var scheduler: ReminderScheduler
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    @State private var dayKey: String = DateText.dayKey(Date())
    @State private var sheet: HomeSheet? = nil
    @State private var undoTarget: UndoTarget? = nil
    @State private var showDeniedAlert = false
    @State private var flash = false

    var body: some View {
        ZStack {
            PaperBackground()

            ScrollView {
                LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                    Section {
                        VStack(spacing: 0) {
                            HeroTagCard(dayKey: dayKey,
                                        date: dayDate,
                                        done: store.doneCount(dayKey: dayKey),
                                        total: store.totalCount(),
                                        streak: store.streak(dayKey: dayKey),
                                        days: store.days)

                            if scheduler.isActive {
                                RemindBanner(scheduledCount: scheduler.scheduledCount,
                                             remaining: remainingCount) {
                                    stopReminding()
                                }
                                .padding(.top, 12)
                            }

                            groupsSection
                                .padding(.top, 16)

                            XFooter()
                        }
                        .padding(.horizontal, 14)
                        .padding(.bottom, 16)
                    } header: {
                        topBar
                    }
                }
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                dockBar
            }
            .overlay {
                flashOverlay
            }
            .overlay(alignment: .bottom) {
                toastOverlay
            }
        }
        .tint(Theme.seal)
        .task {
            await onAppearTasks()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                handleBecameActive()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged)) { _ in
            handleDayChangeIfNeeded()
        }
        .sheet(item: $sheet) { active in
            sheetContent(active)
        }
        .alert("撤销这次确认？", isPresented: Binding(
            get: { undoTarget != nil },
            set: { if !$0 { undoTarget = nil } }
        )) {
            Button("保留确认", role: .cancel) {
                undoTarget = nil
            }
            Button("撤销", role: .destructive) {
                if let target = undoTarget {
                    store.undo(itemID: target.id, dayKey: dayKey)
                }
                undoTarget = nil
            }
        } message: {
            if let target = undoTarget {
                Text("「\(target.name)」已经在 \(target.timeText) 盖过章。如果不是记错了，就保留它，别再回去看。")
            }
        }
        .alert("通知被关掉了", isPresented: $showDeniedAlert) {
            Button("去系统设置") { openSystemSettings() }
            Button("以后再说", role: .cancel) {}
        } message: {
            Text("连环提醒需要系统通知权限。请到「设置 › 通知 › MustDo」打开通知后再试。")
        }
    }

    // MARK: - 顶栏

    private var topBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9)
                        .fill(LinearGradient(colors: [Theme.sealBright, Theme.sealDeep],
                                             startPoint: .topLeading,
                                             endPoint: .bottomTrailing))
                    Image(systemName: "checkmark")
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundStyle(Color.white)
                }
                .frame(width: 32, height: 32)
                .shadow(color: Theme.sealDeep.opacity(0.5), radius: 6, x: 0, y: 5)

                VStack(alignment: .leading, spacing: 1) {
                    Text("MustDo")
                        .font(Theme.display(20, weight: .black))
                        .tracking(0.4)
                        .foregroundStyle(Theme.ink)
                    Text("强迫症防漏打卡")
                        .font(.system(size: 10.5, weight: .medium))
                        .tracking(0.6)
                        .foregroundStyle(Theme.muted)
                }
            }

            Spacer(minLength: 6)

            Button {
                if let url = URL(string: "https://x.com/Qgg1688") {
                    openURL(url)
                }
            } label: {
                Text("𝕏")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Theme.ink2)
                    .frame(width: 34, height: 34)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.rule, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("X @Qgg1688")

            Button {
                sheet = .settings
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Theme.ink2)
                    .frame(width: 34, height: 34)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.card))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.rule, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("设置")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(
            Theme.paper
                .overlay(alignment: .bottom) {
                    LinearGradient(colors: [Theme.paper.opacity(0), Theme.paper],
                                   startPoint: .top,
                                   endPoint: .bottom)
                        .frame(height: 14)
                        .offset(y: 14)
                        .allowsHitTesting(false)
                }
                .ignoresSafeArea(edges: .top)
        )
    }

    // MARK: - 分组

    private var groupsSection: some View {
        VStack(spacing: 20) {
            ForEach(ItemGroup.allCases) { group in
                let items = store.items(in: group)
                if !items.isEmpty || group == .mine {
                    GroupSection(
                        group: group,
                        items: items,
                        dayKey: dayKey,
                        onToggle: { handleToggle($0) },
                        onSwipeRight: { handleSwipeRight($0) },
                        onSwipeLeft: { handleSwipeLeft($0) },
                        onProof: { handleProof($0) },
                        onConfig: { item in sheet = .item(item.id) },
                        onAdd: { handleAdd() }
                    )
                }
            }
        }
    }

    // MARK: - 底栏与浮层

    private var dockBar: some View {
        DockBar(done: store.doneCount(dayKey: dayKey),
                total: store.totalCount(),
                isReminding: scheduler.isActive,
                allDone: store.allDone(dayKey: dayKey)) {
            handlePrimaryRemind()
        }
    }

    private var flashOverlay: some View {
        RadialGradient(colors: [Theme.seal.opacity(0.34), Theme.seal.opacity(0)],
                       center: .center,
                       startRadius: 20,
                       endRadius: 420)
            .ignoresSafeArea()
            .opacity(flash ? 1 : 0)
            .allowsHitTesting(false)
            .animation(.easeOut(duration: 0.5), value: flash)
    }

    private var toastOverlay: some View {
        Group {
            if let notice = store.notice {
                Text(notice.text)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(Color(hex: "FDF9F0"))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Color(hex: "231A12").opacity(0.94)))
                    .shadow(color: Color.black.opacity(0.3), radius: 12, x: 0, y: 8)
                    .padding(.horizontal, 24)
                    .padding(.bottom, scheduler.isActive ? 94 : 86)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                    .id(notice.id)
            }
        }
        .animation(.easeOut(duration: 0.2), value: store.notice)
    }

    // MARK: - Sheet 内容

    @ViewBuilder
    private func sheetContent(_ active: HomeSheet) -> some View {
        switch active {
        case .settings:
            SettingsSheet(dayKey: dayKey,
                          onClose: { sheet = nil },
                          onUpgrade: { presentLater(.paywall("解锁无限自定义项、连环高密度通知与拍照留证")) },
                          onPreview: { triggerFlash() })
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        case .add:
            AddItemSheet(dayKey: dayKey,
                         onClose: { sheet = nil },
                         onPaywall: { reason in presentLater(.paywall(reason)) })
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        case .item(let id):
            ItemEditorSheet(itemID: id,
                            dayKey: dayKey,
                            onClose: { sheet = nil },
                            onOpenProof: { itemID in presentLater(.proof(itemID: itemID, viewer: false)) },
                            onPaywall: { reason in presentLater(.paywall(reason)) })
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        case .proof(let itemID, let viewer):
            ProofSheet(itemID: itemID,
                       dayKey: dayKey,
                       startInViewer: viewer,
                       onClose: { sheet = nil })
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        case .paywall(let reason):
            ProPaywallView(reason: reason)
                .presentationDragIndicator(.visible)
        }
    }

    // MARK: - 动作

    private var dayDate: Date {
        DateText.date(fromDayKey: dayKey) ?? Date()
    }

    private var remainingCount: Int {
        max(0, store.totalCount() - store.doneCount(dayKey: dayKey))
    }

    private func handleToggle(_ item: CheckItem) {
        if let time = store.checkTime(item.id, dayKey: dayKey) {
            undoTarget = UndoTarget(id: item.id, name: item.name, timeText: DateText.time(time))
        } else {
            store.confirm(itemID: item.id)
        }
    }

    private func handleSwipeRight(_ item: CheckItem) {
        if store.isChecked(item.id, dayKey: dayKey) {
            store.postNotice("这一项已经确认了")
        } else {
            store.confirm(itemID: item.id)
        }
    }

    private func handleSwipeLeft(_ item: CheckItem) {
        guard let time = store.checkTime(item.id, dayKey: dayKey) else { return }
        undoTarget = UndoTarget(id: item.id, name: item.name, timeText: DateText.time(time))
    }

    private func handleProof(_ item: CheckItem) {
        if !storeManager.isPro {
            presentLater(.paywall("解锁拍照 / 水印留证"))
            return
        }
        let hasProof = store.isChecked(item.id, dayKey: dayKey) && store.proofRecord(itemID: item.id, dayKey: dayKey) != nil
        sheet = .proof(itemID: item.id, viewer: hasProof)
    }

    private func handleAdd() {
        if !storeManager.isPro && store.customCount >= ReminderValues.freeCustomLimit {
            presentLater(.paywall("解锁无限自定义项"))
        } else {
            sheet = .add
        }
    }

    private func stopReminding() {
        Task {
            await scheduler.stopAll()
            store.postNotice("连环提醒已停止")
        }
    }

    private func handlePrimaryRemind() {
        if scheduler.isActive {
            stopReminding()
            return
        }
        let active = store.activeItems
        if active.isEmpty {
            store.postNotice("还没有核对项，先加一项吧")
            return
        }
        if store.allDone(dayKey: dayKey) {
            store.postNotice("今天 \(active.count) 项全部确认 · 收工")
            return
        }

        let pending = active.filter { !store.isChecked($0.id, dayKey: dayKey) }
        let planItems: [ReminderPlanItem] = pending.compactMap { item in
            let config = store.config(for: item)
            guard config.isOn, config.intervalMinutes >= 1 else { return nil }
            return ReminderPlanItem(id: item.id,
                                    name: item.name,
                                    intervalMinutes: config.intervalMinutes,
                                    times: config.times,
                                    enabled: true)
        }
        if planItems.isEmpty {
            store.postNotice("剩下的 \(pending.count) 项都没开提醒，去点开提醒标签设置")
            return
        }

        Task {
            let started = await scheduler.start(items: planItems, isPro: storeManager.isPro, dayKey: dayKey)
            if started {
                let prefix = storeManager.isPro ? "连环提醒已开启" : "已开启单次提醒（升级 Pro 可连环高密度提醒）"
                store.postNotice("\(prefix) · 已排定 \(scheduler.scheduledCount) 条系统通知")
                let generator = UINotificationFeedbackGenerator()
                generator.notificationOccurred(.success)
            } else if scheduler.status == .denied {
                showDeniedAlert = true
            } else {
                store.postNotice("连环提醒没开起来，请检查通知权限")
            }
        }
    }

    private func presentLater(_ next: HomeSheet) {
        sheet = nil
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 450_000_000)
            sheet = next
        }
    }

    private func triggerFlash() {
        flash = false
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 30_000_000)
            flash = true
            try? await Task.sleep(nanoseconds: 600_000_000)
            flash = false
        }
    }

    // MARK: - 生命周期

    private func onAppearTasks() async {
        let key = DateText.dayKey(Date())
        if key != dayKey {
            dayKey = key
        }
        store.ensureDay(dayKey)
        await scheduler.refreshStatus()
        await scheduler.refreshPendingState(activeDayKey: dayKey)
        await storeManager.updatePurchasedStatus()
    }

    private func handleBecameActive() {
        handleDayChangeIfNeeded()
        Task {
            await scheduler.refreshStatus()
            await scheduler.refreshPendingState(activeDayKey: dayKey)
        }
    }

    private func handleDayChangeIfNeeded() {
        let key = DateText.dayKey(Date())
        guard key != dayKey else { return }
        dayKey = key
        store.ensureDay(key)
        store.postNotice("新的一天，清单已重新打开")
        Task {
            await scheduler.stopAll()
        }
    }

    private func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
