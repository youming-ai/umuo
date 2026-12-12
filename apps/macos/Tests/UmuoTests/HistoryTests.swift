import Foundation
import Testing
import UmuoCore
@testable import Umuo

// 历史窗的展示逻辑，外加历史窗视图模型的规则（三个条件一起送后端、防抖、失败要说清楚、
// 收藏状态逐行对上、清空先确认、再次编辑不带浮窗归属）。假 backend 只记调用：不碰真实历史库与剪贴板。

/// 断言的是简体中文文案，与源语言一致。
private let t = Translate(locale: .zhCN)

private let record = HistoryRecord(
    id: 1, createdAt: 1_700_000_000, sourceText: "Hello", translatedText: "你好", sourceLang: "en", targetLang: "zh-CN",
    providerId: "openai", model: "gpt-4o-mini", styleId: "standard", scene: "selection", sourceApp: "Safari",
    inputTokens: 100, outputTokens: 40, estimated: false
)

private func with(_ change: (inout HistoryRecord) -> Void) -> HistoryRecord {
    var copy = record
    change(&copy)
    return copy
}

@Suite("历史：场景标签")
struct HistorySceneTests {
    @Test func 把内部场景键翻成用户看得懂的中文() {
        #expect(HistoryFormat.sceneLabel("selection", t) == "划词")
        #expect(HistoryFormat.sceneLabel("silentReplace", t) == "闪电替换")
        #expect(HistoryFormat.sceneLabel("compose", t) == "撰写窗")
        #expect(HistoryFormat.sceneLabel("ocr", t) == "截图")
        #expect(HistoryFormat.sceneLabel("compare", t) == "对比")
        #expect(HistoryFormat.sceneLabel("voice", t) == "语音")
    }

    @Test func 未知场景原样显示而不是显示未知() {
        #expect(HistoryFormat.sceneLabel("somethingNew", t) == "somethingNew")
    }
}

@Suite("历史：时间与元信息")
struct HistoryMetaTests {
    @Test func 按本地时间输出到分钟() throws {
        // 用本地日历构造，避免测试受运行机器时区影响
        let date = try #require(Calendar.current.date(from: DateComponents(year: 2026, month: 5, day: 6, hour: 9, minute: 5)))
        #expect(HistoryFormat.timestamp(Int64(date.timeIntervalSince1970)) == "2026-05-06 09:05")
    }

    @Test func 包含模型场景与token但不再显示费用() {
        let meta = HistoryFormat.recordMeta(record, t)
        #expect(meta.contains("openai · gpt-4o-mini"))
        #expect(meta.contains("划词"))
        #expect(meta.contains("100 → 40 tokens"))
        #expect(meta.contains("Safari"))
        #expect(!meta.contains("$"))
        #expect(!meta.contains("未计价"))
    }

    @Test func 用量是估算时明确标注() {
        #expect(HistoryFormat.recordMeta(with { $0.estimated = true }, t).contains("估算"))
    }

    @Test func 拿不到来源应用时整个略过() {
        for app in [nil, ""] as [String?] {
            let meta = HistoryFormat.recordMeta(with { $0.sourceApp = app }, t)
            #expect(meta.components(separatedBy: " · ").last?.isEmpty == false)
            #expect(meta.hasSuffix("tokens"))
        }
    }

    @Test func token单位按界面语言本地化() {
        #expect(HistoryFormat.recordMeta(record, Translate(locale: .ko)).contains("100 → 40 토큰"))
        #expect(HistoryFormat.recordMeta(record, Translate(locale: .de)).contains("100 → 40 Tokens"))
        #expect(HistoryFormat.recordMeta(record, Translate(locale: .vi)).contains("100 → 40 token"))
    }
}


@Suite("历史：空列表与长译文判定")
struct HistoryEmptyTextTests {
    @Test func 空列表区分没搜到与没记录() {
        #expect(HistoryFormat.emptyText(query: "  ", t) == t("history.emptyNoRecords"))
        #expect(HistoryFormat.emptyText(query: "foo", t) == t("history.emptyNoMatch"))
    }

    @Test func 覆盖态区分加载中_错误态与真正空态且空白搜索词用时钟图标() {
        #expect(HistoryFormat.overlayState(recordsEmpty: false, hasLoaded: true, status: nil, query: "", t) == .none)
        #expect(HistoryFormat.overlayState(recordsEmpty: true, hasLoaded: false, status: nil, query: "", t) == .loading)
        #expect(HistoryFormat.overlayState(recordsEmpty: true, hasLoaded: false, status: "历史不可用：数据库坏了",
                                           query: "", t) == .none)
        #expect(HistoryFormat.overlayState(recordsEmpty: true, hasLoaded: true, status: "已清除 1 条",
                                           query: "", t) == .none)
        #expect(HistoryFormat.overlayState(recordsEmpty: true, hasLoaded: true, status: nil, query: "   ", t)
            == .empty(text: t("history.emptyNoRecords"), systemImage: "clock"))
        #expect(HistoryFormat.overlayState(recordsEmpty: true, hasLoaded: true, status: nil, query: "foo", t)
            == .empty(text: t("history.emptyNoMatch"), systemImage: "magnifyingglass"))
    }

    @Test func 长译文阈值识别超长文本与多行文本() {
        #expect(!HistoryFormat.isLongTranslation("短译文"))
        #expect(!HistoryFormat.isLongTranslation("a\nb\nc\nd"))
        #expect(HistoryFormat.isLongTranslation(String(repeating: "译", count: 221)))
        #expect(HistoryFormat.isLongTranslation("1\n2\n3\n4\n5\n6"))
    }
}

// MARK: - 视图模型

private struct Broken: Error, CustomStringConvertible {
    var description: String { "数据库坏了" }
}

@MainActor
private final class FakeHistory: HistoryBackend {
    var rows = [record]
    var filters: [HistoryFilter] = []
    var fail = false
    var confirm = true
    var confirmed: [String] = []
    var deleted: [Int64] = []
    var cleared = 0
    var copied: [String] = []
    var copyFailure: String?
    var composed: [(String, String)] = []
    var privacy = false
    var limits: [UInt32] = []
    var beforeIds: [Int64?] = []
    /// 一次最多返回几条：对应 Rust 侧 `ops.rs` 的 `HISTORY_PAGE_MAX`（超过的 limit 被内核截掉）。
    let cap: UInt32 = 500
    var afterQuery: (() -> Void)?
    /// 置 true 时带游标的翻页查询挂起到 `pendingLoadMore`，用于确定性测试并发点击与 generation 失效。
    var holdLoadMore = false
    var pendingLoadMore: CheckedContinuation<[HistoryRecord], Error>?
    /// 若设置，带游标的翻页查询直接返回该列表并清空，用于模拟边界重复 ID。
    var nextPageOverride: [HistoryRecord]?

    func query(_ filter: HistoryFilter, limit: UInt32, beforeId: Int64?) async throws -> [HistoryRecord] {
        filters.append(filter)
        limits.append(limit)
        beforeIds.append(beforeId)
        if beforeId != nil, holdLoadMore {
            return try await withCheckedThrowingContinuation { pendingLoadMore = $0 }
        }
        if fail { throw Broken() }
        if beforeId != nil, let override = nextPageOverride {
            nextPageOverride = nil
            afterQuery?()
            return override
        }
        let result = Array(rows.sorted { $0.id > $1.id }
            .filter { beforeId == nil || $0.id < beforeId! }
            .prefix(Int(min(limit, cap))))
        afterQuery?()
        return result
    }

    func privacyMode() async throws -> Bool { privacy }

    func delete(id: Int64) async throws {
        deleted.append(id)
        rows.removeAll { $0.id == id }
    }

    func clear() async throws -> UInt32 {
        cleared += 1
        defer { rows = [] }
        return UInt32(rows.count)
    }

    func confirmClear(_ message: String, confirm _: String, cancel _: String) async -> Bool {
        confirmed.append(message)
        return confirm
    }

    func copy(_ text: String) async -> String? {
        copied.append(text)
        return copyFailure
    }

    func openCompose(text: String, translation: String) throws { composed.append((text, translation)) }
}

/// 防抖的等待换成「什么都不等」：测的是「改了就重查」，不是计时器。
private let instant: @Sendable (Duration) async throws -> Void = { _ in }

@MainActor
@Suite("历史窗视图模型")
struct HistoryModelTests {
    @Test func 载入后列表到位() async {
        let backend = FakeHistory()
        let model = HistoryModel(backend: backend, sleep: instant)
        model.t = t
        await model.reload()
        #expect(model.records.map(\.id) == [1])
        #expect(model.status == nil)
    }

    @Test func 超过一页时不静默截断_显示更多再读一页_换搜索词回到第一页() async {
        let backend = FakeHistory()
        let page = Int(HistoryModel.pageSize)
        backend.rows = (1 ... page * 2 + 5).map { id in with { $0.id = Int64(id) } }
        let model = HistoryModel(backend: backend, sleep: instant)
        model.t = t
        await model.reload()
        #expect(model.records.count == page)
        #expect(model.hasMore)
        await model.loadMore()
        #expect(model.records.count == page * 2)
        #expect(model.hasMore)
        await model.loadMore()
        #expect(model.records.count == page * 2 + 5)
        #expect(!model.hasMore)
        await model.loadMore()
        #expect(model.pages == 3)

        model.query = "Hello"
        for _ in 0 ..< 200 where backend.filters.last?.query != "Hello" { await Task.yield() }
        #expect(model.pages == 1)
        #expect(backend.limits.last == HistoryModel.pageSize + 1)
    }

    @Test func 超过内核单次上限500条时仍给显示更多() async {
        let backend = FakeHistory()
        backend.rows = (1 ... 505).map { id in with { $0.id = Int64(id) } }
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        while model.records.count < 500, model.hasMore { await model.loadMore() }
        #expect(model.records.count == 500)
        #expect(model.hasMore)
        await model.loadMore()
        #expect(model.records.count == 505)
        #expect(!model.hasMore)
    }

    @Test func 正好一页时不给显示更多() async {
        let backend = FakeHistory()
        backend.rows = (1 ... Int(HistoryModel.pageSize)).map { id in with { $0.id = Int64(id) } }
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        #expect(model.records.count == Int(HistoryModel.pageSize))
        #expect(!model.hasMore)
    }

    @Test func 跨页期间新增历史不会重复或跳过边界记录() async {
        let backend = FakeHistory()
        backend.rows = (1 ... 250).map { id in with { $0.id = Int64(id) } }
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        backend.afterQuery = {
            backend.afterQuery = nil
            backend.rows.append(with { $0.id = 251 })
        }
        await model.loadMore()
        #expect(model.records.map(\.id) == Array((51 ... 250).reversed()).map(Int64.init))
        #expect(Set(model.records.map(\.id)).count == 200)
        #expect(model.hasMore)
    }

    @Test func 跨页期间删除较新记录也不会跳过下一页() async {
        let backend = FakeHistory()
        backend.rows = (1 ... 250).map { id in with { $0.id = Int64(id) } }
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        backend.afterQuery = {
            backend.afterQuery = nil
            backend.rows.removeAll { $0.id >= 151 }
        }
        await model.loadMore()
        #expect(model.records.map(\.id) == Array((51 ... 250).reversed()).map(Int64.init))
        #expect(model.hasMore)
    }

    @Test func 搜索词改了就送后端() async {
        let backend = FakeHistory()
        let model = HistoryModel(backend: backend, sleep: instant)
        model.query = "hel"
        // 修改排了一次防抖后的重查；等它跑完
        for _ in 0 ..< 20 { await Task.yield() }
        #expect(backend.filters.last == HistoryFilter(query: "hel"))
    }

    @Test func 防抖期间再改只查最后一次() async throws {
        let backend = FakeHistory()
        // 真的等一小段：前两次的等待在计时中被取消，只有最后一次真的查库
        let model = HistoryModel(backend: backend) { _ in try await Task.sleep(for: .milliseconds(20)) }
        model.query = "h"
        model.query = "he"
        model.query = "hel"
        // 机器忙时（并行跑测试）重查会晚到：等它到了再多等一会儿，确认没有第二次
        for _ in 0 ..< 200 where backend.filters.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        try await Task.sleep(for: .milliseconds(100))
        #expect(backend.filters.map(\.query) == ["hel"])
    }

    @Test func 数据库打不开时说清楚而不是显示空列表() async {
        let backend = FakeHistory()
        backend.fail = true
        let model = HistoryModel(backend: backend, sleep: instant)
        model.t = t
        await model.reload()
        #expect(model.status == "历史不可用：数据库坏了")
    }

    @Test func 重载成功只撤自己的不可用提示_不抹掉删除失败的原因() async {
        let backend = FakeHistory()
        let model = HistoryModel(backend: backend, sleep: instant)
        model.t = t
        backend.fail = true
        await model.reload()
        backend.fail = false
        await model.reload()
        #expect(model.status == nil, "数据库恢复后不再说不可用")
        // 删除失败的原因不能被确认框收起时那次重载抹掉
        model.status = "删除失败：磁盘只读"
        await model.reload()
        #expect(model.status == "删除失败：磁盘只读")
    }

    @Test func 清空先确认取消时什么都不删() async {
        let backend = FakeHistory()
        backend.confirm = false
        let model = HistoryModel(backend: backend, sleep: instant)
        model.t = t
        await model.reload()
        await model.clearAll()
        #expect(backend.confirmed == [t("history.confirmClear")])
        #expect(backend.cleared == 0)
        #expect(model.records.count == 1)

        backend.confirm = true
        await model.clearAll()
        #expect(backend.cleared == 1)
        #expect(model.records.isEmpty)
        #expect(model.status == "已清除 1 条")
    }

    @Test func 删除一条后重读() async {
        let backend = FakeHistory()
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        await model.delete(1)
        #expect(backend.confirmed == [t("history.confirmDelete")])
        #expect(backend.deleted == [1])
        #expect(model.records.isEmpty)
    }

    @Test func 删除前确认_取消则不删() async {
        let backend = FakeHistory()
        backend.confirm = false
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        await model.delete(1)
        #expect(backend.deleted.isEmpty)
        #expect(model.records.count == 1)
    }

    @Test func 重载保留仍可见的选择并清理筛选外的选择() async {
        let backend = FakeHistory()
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        model.selection = 1
        await model.reload()
        #expect(model.selection == 1)

        backend.rows = [with { $0.id = 2 }]
        await model.reload()
        #expect(model.records.map(\.id) == [2])
        #expect(model.selection == nil)
    }

    @Test func 失效的删除任务不能删除当前列表外的记录() async {
        let backend = FakeHistory()
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        backend.rows = []
        await model.reload()
        // 模拟搜索前已排队的 Delete 任务，以及系统列表尚未清理的选择。
        model.selection = 1
        await model.delete(1)
        #expect(backend.deleted.isEmpty)
    }

    @Test func 删除或清空后清理已不存在的选择() async {
        let backend = FakeHistory()
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        model.selection = 1
        await model.delete(1)
        #expect(model.selection == nil)

        backend.rows = [record]
        await model.reload()
        model.selection = 1
        await model.clearAll()
        #expect(model.selection == nil)
    }

    @Test func 再次编辑把原文与译文带进撰写窗() {
        let backend = FakeHistory()
        let model = HistoryModel(backend: backend, sleep: instant)
        model.editAgain(record)
        #expect(backend.composed.map(\.0) == ["Hello"])
        #expect(backend.composed.map(\.1) == ["你好"])
    }

    @Test func 隐私模式开着时如实标出() async {
        let backend = FakeHistory()
        backend.privacy = true
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        #expect(model.privacyMode)
    }

    @Test func 首次加载完成前hasLoaded为假_失败保持假_成功后置真() async {
        let backend = FakeHistory()
        backend.fail = true
        let model = HistoryModel(backend: backend, sleep: instant)
        model.t = t
        #expect(!model.hasLoaded)
        await model.reload()
        #expect(!model.hasLoaded)
        #expect(model.status != nil)

        backend.fail = false
        await model.reload()
        #expect(model.hasLoaded)
        #expect(model.status == nil)
    }

    @Test func 长译文展开状态可切换并在重载后清理消失的记录() async {
        let backend = FakeHistory()
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        #expect(!model.isExpanded(1))
        model.toggleExpanded(1)
        #expect(model.isExpanded(1))
        model.toggleExpanded(1)
        #expect(!model.isExpanded(1))

        model.toggleExpanded(1)
        backend.rows = [with { $0.id = 2 }]
        await model.reload()
        #expect(!model.isExpanded(1))
    }

    @Test func 复制选中记录触发视觉与播报反馈并在延时后自动恢复() async {
        let backend = FakeHistory()
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        model.selection = 1

        await model.copySelected()
        #expect(backend.copied == ["你好"])
        #expect(model.copiedRecordId == 1)
        #expect(model.copyAnnouncementCount == 1)
        // instant sleep 下的恢复任务在让出一次主线程后清除视觉标记
        for _ in 0 ..< 10 where model.copiedRecordId != nil { await Task.yield() }
        #expect(model.copiedRecordId == nil)

        backend.copyFailure = "剪贴板忙"
        await model.copySelected()
        #expect(model.status == "剪贴板忙")
        #expect(model.copyAnnouncementCount == 1)
    }

    @Test func loadMore只增量查询下一页并去重追加_不重查首页() async {
        let backend = FakeHistory()
        backend.rows = (1 ... 250).map { id in with { $0.id = Int64(id) } }
        let model = HistoryModel(backend: backend, sleep: instant)

        await model.reload()
        #expect(backend.beforeIds == [nil])
        #expect(model.records.count == 100)
        #expect(model.records.last?.id == 151)
        #expect(model.hasMore)
        #expect(!model.loadingMore)

        await model.loadMore()
        #expect(backend.beforeIds == [nil, 151])
        #expect(model.records.count == 200)
        #expect(model.records.first?.id == 250)
        #expect(model.records.last?.id == 51)
        #expect(model.pages == 2)
        #expect(model.hasMore)
        #expect(!model.loadingMore)

        // 模拟后端返回包含已存在 ID 的边界重叠项，确认去重追加且只查下一页一次
        backend.nextPageOverride = [with { $0.id = 51 }] + (1 ... 50).reversed().map { id in with { $0.id = Int64(id) } }
        await model.loadMore()
        #expect(backend.beforeIds == [nil, 151, 51])
        #expect(model.records.count == 250)
        #expect(Set(model.records.map(\.id)).count == 250)
        #expect(model.records.last?.id == 1)
        #expect(model.pages == 3)
        #expect(!model.hasMore)
        #expect(!model.loadingMore)
    }

    @Test func loadingMore进行中时并发loadMore会被忽略() async {
        let backend = FakeHistory()
        backend.rows = (1 ... 250).map { id in with { $0.id = Int64(id) } }
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()
        #expect(backend.beforeIds == [nil])

        backend.holdLoadMore = true
        let first = Task { await model.loadMore() }
        for _ in 0 ..< 50 where backend.pendingLoadMore == nil { await Task.yield() }
        #expect(backend.pendingLoadMore != nil)
        #expect(model.loadingMore)
        #expect(backend.beforeIds == [nil, 151])

        // loadingMore == true 时重复点击应被直接忽略，不发出第二次查询
        await model.loadMore()
        #expect(backend.beforeIds == [nil, 151])
        #expect(model.loadingMore)

        let nextPage = (50 ... 150).reversed().map { id in with { $0.id = Int64(id) } }
        backend.pendingLoadMore?.resume(returning: nextPage)
        backend.pendingLoadMore = nil
        await first.value

        #expect(!model.loadingMore)
        #expect(backend.beforeIds == [nil, 151])
        #expect(model.records.count == 200)
        #expect(model.pages == 2)
        #expect(model.hasMore)
    }

    @Test func reload会通过generation作废进行中的loadMore() async {
        let backend = FakeHistory()
        backend.rows = (1 ... 250).map { id in with { $0.id = Int64(id) } }
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()

        backend.holdLoadMore = true
        let staleLoadMore = Task { await model.loadMore() }
        for _ in 0 ..< 50 where backend.pendingLoadMore == nil { await Task.yield() }
        #expect(backend.pendingLoadMore != nil)
        #expect(model.loadingMore)

        // reload 递增 generation 并清掉 loadingMore
        backend.rows = [with { $0.id = 999 }]
        await model.reload()
        #expect(model.records.map(\.id) == [999])
        #expect(model.pages == 1)
        #expect(!model.hasMore)
        #expect(!model.loadingMore)

        // 迟到的旧 loadMore 返回后必须被丢弃，不能污染新列表或恢复 hasMore
        let staleRows = (50 ... 150).reversed().map { id in with { $0.id = Int64(id) } }
        backend.pendingLoadMore?.resume(returning: staleRows)
        backend.pendingLoadMore = nil
        await staleLoadMore.value

        #expect(model.records.map(\.id) == [999])
        #expect(model.pages == 1)
        #expect(!model.hasMore)
        #expect(!model.loadingMore)
    }

    @Test func 新搜索会通过generation作废进行中的loadMore() async {
        let backend = FakeHistory()
        backend.rows = (1 ... 250).map { id in with { $0.id = Int64(id) } }
        let model = HistoryModel(backend: backend, sleep: instant)
        await model.reload()

        backend.holdLoadMore = true
        let staleLoadMore = Task { await model.loadMore() }
        for _ in 0 ..< 50 where backend.pendingLoadMore == nil { await Task.yield() }
        #expect(backend.pendingLoadMore != nil)
        #expect(model.loadingMore)

        backend.rows = [with { $0.id = 777 }]
        model.query = "needle"
        #expect(!model.loadingMore)
        for _ in 0 ..< 200 where backend.filters.last?.query != "needle" || model.records.map(\.id) != [777] {
            await Task.yield()
        }
        #expect(backend.filters.last == HistoryFilter(query: "needle"))
        #expect(model.records.map(\.id) == [777])

        // 旧搜索词的迟到翻页结果不能混入新搜索结果
        let staleRows = (50 ... 150).reversed().map { id in with { $0.id = Int64(id) } }
        backend.pendingLoadMore?.resume(returning: staleRows)
        backend.pendingLoadMore = nil
        await staleLoadMore.value

        #expect(model.records.map(\.id) == [777])
        #expect(model.pages == 1)
        #expect(!model.hasMore)
        #expect(!model.loadingMore)
    }
}
