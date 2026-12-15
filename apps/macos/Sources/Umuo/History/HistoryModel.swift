import Foundation
import Observation
import UmuoCore

/// 历史窗往外要做的事。正式实现是 `EngineHistoryBackend`（Engine 的 SQLite 调用一律在后台），
/// 测试换成只记调用的假实现——历史窗的规则因此不碰真实历史库、剪贴板就能测。
@MainActor
protocol HistoryBackend: AnyObject {
    func query(_ filter: HistoryFilter, limit: UInt32, beforeId: Int64?) async throws -> [HistoryRecord]
    /// 隐私模式开着时列表是空的——要说清楚原因，否则用户以为记录丢了。
    func privacyMode() async throws -> Bool
    func delete(id: Int64) async throws
    /// 返回删掉了几条。
    func clear() async throws -> UInt32
    /// 清空前的确认。
    func confirmClear(_ message: String, confirm: String, cancel: String) async -> Bool
    /// 复制到剪贴板。失败返回原因。
    func copy(_ text: String) async -> String?
    /// 「再次编辑」：在撰写窗里打开这条记录。
    func openCompose(text: String, translation: String) throws
}

/// 历史窗的视图模型（PRD §5.9）。
///
/// 最近记录：列表 + 关键词搜索 + 删除 / 清空 + 复制 / 再次编辑。收藏与来源 / 模型筛选已退出（第四批精简），
/// 已有的收藏数据原样留在库里；费用与用量统计已退出（PRD §5.10）。
@MainActor @Observable
final class HistoryModel {
    /// 搜索输入的防抖：每敲一个字就查一次库没必要，输入停顿后再查（`SEARCH_DEBOUNCE_MS`）。
    static let debounce: Duration = .milliseconds(250)
    /// 每页条数。一次只读一页（多读一条判断后面还有没有），`pageSize + 1` 必须不超过内核单次上限
    /// （`crates/umuo-app/src/ops.rs` 的 `HISTORY_PAGE_MAX`，500），否则多读的那条被截掉、「显示更多」就消失了。
    static let pageSize: UInt32 = 100
    /// 复制成功的行内短暂视觉反馈持续时间。
    static let copyFeedbackDuration: Duration = .milliseconds(1500)

    let backend: HistoryBackend
    private(set) var records: [HistoryRecord] = []
    private(set) var privacyMode = false
    /// 至少成功读取过一次历史库：首次读取完成前不覆盖「暂无历史」空态。
    private(set) var hasLoaded = false
    /// 页头的一行状态（已清除、错误原因）。
    var status: String?
    /// 重载自己设的「读不出来」提示：重载成功只撤这一句。删除、清空的失败原因留着——确认框收起时窗口重新成为 key
    /// 会触发一次重载，抹掉的话那句原因一闪而过。
    private var reloadStatus: String?
    /// 列表里选中的那一条：右键菜单、⌘C 与 Delete 键作用于它。
    var selection: Int64?
    /// 当前悬停的那一条：用于展示行内快捷操作按钮。
    var hoveredId: Int64?
    /// 已展开全文的长译文记录 ID。
    private(set) var expandedIds: Set<Int64> = []
    /// 刚刚复制成功的记录 ID，用于在行内展示短暂的「已复制」视觉反馈。
    private(set) var copiedRecordId: Int64?
    /// 每次复制成功递增，驱动视图触发 VoiceOver 播报。
    private(set) var copyAnnouncementCount = 0
    /// 已经读了几页；「显示更多」每次只增量追读下一页，整页重读时重置为 1。
    private(set) var pages = 1
    /// 后面还有没显示的记录：列表末尾给出「显示更多」，而不是静默截断。
    private(set) var hasMore = false
    /// 正在追读下一页：防止连点「显示更多」发出重复查询。
    private(set) var loadingMore = false

    /// 搜索关键词。改了就（防抖后）从第一页重查。
    var query = "" {
        didSet {
            guard query != oldValue else { return }
            generation += 1
            loadingMore = false
            pages = 1
            scheduleReload()
        }
    }

    var t = Translate(locale: .source)

    @ObservationIgnored private var pending: Task<Void, Never>?
    @ObservationIgnored private var copyFeedbackTask: Task<Void, Never>?
    /// 每次 reload 的序号：慢的旧查询晚回来时不能盖掉新查询的结果。
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private let sleep: @Sendable (Duration) async throws -> Void

    init(backend: HistoryBackend, sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }) {
        self.backend = backend
        self.sleep = sleep
    }

    /// 输入停顿 250 ms 后再查；期间再改就重新计时。
    private func scheduleReload() {
        pending?.cancel()
        let sleep = sleep
        pending = Task {
            do { try await sleep(Self.debounce) } catch { return }
            await self.reload()
        }
    }

    /// 从第一页重读（打开窗口、窗口重新获得焦点、搜索变更、增删之后）。数据库打不开时要说清楚，而不是显示一个空列表让用户以为记录没了。
    func reload() async {
        generation += 1
        let mine = generation
        loadingMore = false
        let filter = HistoryFilter(query: query)
        let size = Int(Self.pageSize)
        do {
            // 第一页游标为 nil；多读一条判断后面还有没有，这条留到下一页，不能当游标跳过去。
            let fetched = try await backend.query(filter, limit: Self.pageSize + 1, beforeId: nil)
            guard mine == generation else { return }
            let privacy = try await backend.privacyMode()
            guard mine == generation else { return }
            let rows = Array(fetched.prefix(size))
            pages = 1
            hasLoaded = true
            hasMore = fetched.count > size
            records = rows
            let visibleIds = Set(rows.map(\.id))
            // 搜索或重载后不能让 Delete 仍指向列表外的旧记录。
            if let selection, !visibleIds.contains(selection) {
                self.selection = nil
            }
            if let hoveredId, !visibleIds.contains(hoveredId) {
                self.hoveredId = nil
            }
            expandedIds.formIntersection(visibleIds)
            privacyMode = privacy
            if status == reloadStatus { status = nil }
            reloadStatus = nil
        } catch {
            guard mine == generation else { return }
            status = t("history.unavailable", ["reason": SettingsRules.message(error)])
            reloadStatus = status
        }
    }

    /// 列表末尾的「显示更多」：以当前最后一条记录 ID 为游标，只增量查下一页并去重追加（O(1) 查询）。
    func loadMore() async {
        guard hasMore, !loadingMore, let beforeId = records.last?.id else { return }
        let mine = generation
        loadingMore = true
        defer {
            if mine == generation { loadingMore = false }
        }
        let filter = HistoryFilter(query: query)
        let size = Int(Self.pageSize)
        do {
            // 下一页从已读取的最后一个 id 往前找，不用会随新增、删除而移动的偏移。
            // 多读一条判断后面还有没有；这条留到下一页，不能当游标跳过去。
            let fetched = try await backend.query(filter, limit: Self.pageSize + 1, beforeId: beforeId)
            guard mine == generation else { return }
            var existingIds = Set(records.map(\.id))
            var nextRows: [HistoryRecord] = []
            nextRows.reserveCapacity(min(fetched.count, size))
            for row in fetched.prefix(size) where existingIds.insert(row.id).inserted {
                nextRows.append(row)
            }
            records.append(contentsOf: nextRows)
            pages += 1
            hasMore = fetched.count > size
            if status == reloadStatus { status = nil }
            reloadStatus = nil
        } catch {
            guard mine == generation else { return }
            status = t("history.unavailable", ["reason": SettingsRules.message(error)])
            reloadStatus = status
        }
    }

    func delete(_ id: Int64) async {
        // 异步按钮任务执行时，搜索结果可能已更新；只删除当前列表中的记录。
        guard records.contains(where: { $0.id == id }) else { return }
        // 删除不能撤销（存储层没有回收站），与「清空」一样先确认
        guard await backend.confirmClear(t("history.confirmDelete"), confirm: t("history.delete"),
                                         cancel: t("common.cancel")) else { return }
        guard records.contains(where: { $0.id == id }) else { return }
        do {
            try await backend.delete(id: id)
            await reload()
        } catch {
            status = SettingsRules.message(error)
        }
    }

    /// 清空是破坏性操作，先确认。清空后无法恢复。
    func clearAll() async {
        guard await backend.confirmClear(t("history.confirmClear"), confirm: t("history.clear"),
                                                cancel: t("common.cancel")) else { return }
        do {
            let removed = try await backend.clear()
            pages = 1
            await reload()
            status = t("history.cleared", ["count": "\(removed)"])
        } catch {
            status = SettingsRules.message(error)
        }
    }

    func toggleExpanded(_ id: Int64) {
        if expandedIds.contains(id) {
            expandedIds.remove(id)
        } else {
            expandedIds.insert(id)
        }
    }

    func isExpanded(_ id: Int64) -> Bool {
        expandedIds.contains(id)
    }

    func copy(_ record: HistoryRecord) async {
        if let failure = await backend.copy(record.translatedText) {
            status = failure
            return
        }
        markCopied(recordId: record.id)
    }

    func copy(_ text: String) async {
        if let failure = await backend.copy(text) {
            status = failure
            return
        }
        markCopied(recordId: nil)
    }

    func copySelected() async {
        guard let id = selection, let record = records.first(where: { $0.id == id }) else { return }
        await copy(record)
    }

    private func markCopied(recordId: Int64?) {
        copiedRecordId = recordId
        copyAnnouncementCount += 1
        copyFeedbackTask?.cancel()
        let sleep = sleep
        let token = copyAnnouncementCount
        copyFeedbackTask = Task { [weak self] in
            do { try await sleep(Self.copyFeedbackDuration) } catch { return }
            guard let self, self.copyAnnouncementCount == token else { return }
            self.copiedRecordId = nil
        }
    }

    func editAgain(_ record: HistoryRecord) {
        do { try backend.openCompose(text: record.sourceText, translation: record.translatedText) } catch {
            status = SettingsRules.message(error)
        }
    }
}
