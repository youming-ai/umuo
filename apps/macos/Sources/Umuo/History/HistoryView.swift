import AppKit
import SwiftUI
import UmuoCore

/// 翻译历史窗（PRD §5.9）：页头（隐私模式提示、状态行；没有就不占地方）与记录列表。
/// 搜索与「清空」在窗口的系统工具栏里（`HistoryWindowController`）。
/// 状态全在 `HistoryModel` 里；不用 `@State`（只装 CLT 时编不过）。
///
/// 列表是系统 `List`：悬停或选中行时显示行内操作按钮（复制 / 再次编辑 / 删除），同时支持右键菜单、双击复制、
/// ⌘C 复制选中译文、Delete 键删除与 VoiceOver 辅助操作；没有记录时区分加载中、错误态与真正的空态。
struct HistoryView: View {
    @Bindable var model: HistoryModel

    private var t: Translate { model.t }

    var body: some View {
        VStack(spacing: 0) {
            header
            List(selection: $model.selection) {
                ForEach(model.records, id: \.id) { record in
                    row(record).tag(record.id)
                }
                // 没显示完时说清楚，并给出继续加载的入口（不带 tag：这一行不能被选中、删除）
                if model.hasMore {
                    HStack(spacing: 8) {
                        Text(t("history.shown", ["count": "\(model.records.count)"]))
                            .foregroundStyle(Color.secondary)
                        Button(t("history.loadMore")) { Task { await model.loadMore() } }
                            .disabled(model.loadingMore)
                        if model.loadingMore {
                            ProgressView().controlSize(.small)
                        }
                    }
                    .font(.callout)
                    .frame(maxWidth: .infinity)
                }
            }
            .listStyle(.inset(alternatesRowBackgrounds: true))
            .contextMenu(forSelectionType: Int64.self) { ids in
                if let record = record(ids) {
                    Button(t("history.copy")) { Task { await model.copy(record) } }
                    Button(t("history.editAgain")) { model.editAgain(record) }
                        .help(t("history.editAgainHint"))
                    Divider()
                    Button(t("history.delete"), role: .destructive) { Task { await model.delete(record.id) } }
                }
            } primaryAction: { ids in
                if let record = record(ids) { Task { await model.copy(record) } }
            }
            .onDeleteCommand {
                if let id = model.selection { Task { await model.delete(id) } }
            }
            .overlay {
                switch HistoryFormat.overlayState(recordsEmpty: model.records.isEmpty, hasLoaded: model.hasLoaded,
                                                  status: model.status, query: model.query, t)
                {
                case .none:
                    EmptyView()
                case .loading:
                    ProgressView().controlSize(.small)
                case let .empty(text, systemImage):
                    ContentUnavailableView(text, systemImage: systemImage)
                }
            }
            .background {
                if model.selection != nil {
                    Button(t("history.copy")) { handleCopyShortcut() }
                        .keyboardShortcut("c", modifiers: .command)
                        .opacity(0)
                        .frame(width: 0, height: 0)
                        .accessibilityHidden(true)
                }
            }
            .onChange(of: model.copyAnnouncementCount) { _, _ in
                AccessibilityNotification.Announcement(t("panel.copied")).post()
            }
        }
        .frame(minWidth: 560, minHeight: 420)
    }

    /// 搜索框或正文选区里选中文字时把 ⌘C 交给系统文本复制；否则复制当前选中记录的整段译文。
    private func handleCopyShortcut() {
        if let responder = NSApp.keyWindow?.firstResponder as? NSTextView,
           responder.selectedRange().length > 0
        {
            responder.copy(nil)
            return
        }
        Task { await model.copySelected() }
    }

    private func record(_ ids: Set<Int64>) -> HistoryRecord? {
        guard let id = ids.first else { return nil }
        return model.records.first { $0.id == id }
    }

    // MARK: - 页头

    @ViewBuilder private var header: some View {
        if model.privacyMode || model.status != nil {
            VStack(alignment: .leading, spacing: 8) {
                if model.privacyMode {
                    NoticeLine(text: t("history.privacyNotice"), systemImage: "eye.slash")
                }
                if let status = model.status {
                    Text(status).font(.callout).foregroundStyle(Color.secondary).textSelection(.enabled)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12).padding(.vertical, 10)
        }
    }

    // MARK: - 一行记录：时间、译文、原文、来源与模型

    private func row(_ record: HistoryRecord) -> some View {
        let expanded = model.isExpanded(record.id)
        let isLong = HistoryFormat.isLongTranslation(record.translatedText) || expanded
        let selected = model.selection == record.id
        let copied = model.copiedRecordId == record.id
        let showActions = selected || model.hoveredId == record.id || copied

        return VStack(alignment: .leading, spacing: 3) {
            Text(record.translatedText)
                .font(.body)
                .foregroundStyle(Color.primary)
                .lineLimit(expanded ? nil : HistoryFormat.collapsedLineLimit)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
            if isLong {
                Button(t(expanded ? "history.collapse" : "history.expand")) {
                    model.toggleExpanded(record.id)
                }
                .buttonStyle(.link)
                .font(.caption)
            }
            Text(record.sourceText)
                .font(.callout)
                .foregroundStyle(Color.secondary)
                .lineLimit(2)
            HStack(alignment: .center, spacing: 8) {
                Text("\(HistoryFormat.timestamp(record.createdAt))  \(HistoryFormat.recordMeta(record, t))")
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 4)
                HStack(spacing: 6) {
                    Button {
                        Task { await model.copy(record) }
                    } label: {
                        if copied {
                            Label(t("panel.copied"), systemImage: "checkmark")
                        } else {
                            Image(systemName: "doc.on.doc")
                        }
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(copied ? Color.primary : Color.secondary)
                    .help(t("history.copy"))
                    .accessibilityLabel(t("history.copy"))

                    Button {
                        model.editAgain(record)
                    } label: {
                        Image(systemName: "square.and.pencil")
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(Color.secondary)
                    .help(t("history.editAgainHint"))
                    .accessibilityLabel(t("history.editAgain"))

                    Button(role: .destructive) {
                        Task { await model.delete(record.id) }
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(Color.secondary)
                    .help(t("history.delete"))
                    .accessibilityLabel(t("history.delete"))
                }
                .font(.caption)
                .opacity(showActions ? 1 : 0)
                .allowsHitTesting(showActions)
                .accessibilityHidden(!showActions)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .onHover { hovering in
            if hovering {
                model.hoveredId = record.id
            } else if model.hoveredId == record.id {
                model.hoveredId = nil
            }
        }
        .accessibilityAction(named: Text(t("history.copy"))) {
            Task { await model.copy(record) }
        }
        .accessibilityAction(named: Text(t("history.editAgain"))) {
            model.editAgain(record)
        }
        .accessibilityAction(named: Text(t("history.delete"))) {
            Task { await model.delete(record.id) }
        }
    }
}
