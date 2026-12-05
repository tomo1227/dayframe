import DayframeCore
import SwiftData
import SwiftUI

@MainActor @Observable
final class EditorSession {
  var markdown: String
  private(set) var plan: DailyPlan
  var error: String?
  /// Whether the Markdown editor currently holds keyboard focus.
  var isEditing = false
  let record: DayRecord
  let repository: DayRepository
  @ObservationIgnored private var parsedMarkdown: String
  private var savedMarkdown: String
  private var lastRecordMarkdown: String

  init(record: DayRecord, context: ModelContext) {
    self.record = record
    repository = DayRepository(context: context)
    let editingMarkdown = record.markdownForEditing
    markdown = editingMarkdown
    parsedMarkdown = record.markdown
    savedMarkdown = editingMarkdown
    lastRecordMarkdown = record.markdown
    plan = record.plan
    if editingMarkdown != record.markdown { reparse() }
  }

  func reparse() {
    let date = record.displayDate()
    guard markdown != parsedMarkdown || date != plan.date else { return }
    plan = MarkdownParser.parse(markdown, date: date, previous: plan, dayId: record.id)
    parsedMarkdown = markdown
  }

  func setMarkdown(_ value: String) {
    markdown = value
    reparse()
  }

  func applyTemplate(_ body: String) {
    guard body != markdown else { return }
    if record.modelContext == nil, markdown == savedMarkdown {
      record.markdown = DayRecord.markdownTemplate(for: record.dayKey) + body
      receiveRecordChange()
    } else {
      replaceMarkdown(body)
    }
  }

  private func replaceMarkdown(_ value: String) {
    do {
      try RecoveryArchive.save(markdown, dayKey: record.dayKey)
      setMarkdown(value)
      save()
    } catch { self.error = error.localizedDescription }
  }

  func save() {
    guard markdown != savedMarkdown else { return }
    reparse()
    do {
      try repository.save(record, markdown: markdown, plan: plan)
      savedMarkdown = markdown
      lastRecordMarkdown = record.markdown
      self.error = nil
    } catch { self.error = error.localizedDescription }
  }

  func saveAfterPause() async {
    do { try await Task.sleep(for: .milliseconds(350)) } catch { return }
    save()
  }

  func receiveRecordChange() {
    guard record.markdown != lastRecordMarkdown else { return }
    if markdown != savedMarkdown {
      do {
        try RecoveryArchive.save(markdown, dayKey: record.dayKey)
        error = String(
          localized:
            "This plan was edited in another window. Your draft was saved in Dayframe/Recovered.")
      } catch {
        self.error = error.localizedDescription
        return
      }
    }
    lastRecordMarkdown = record.markdown
    savedMarkdown = record.markdownForEditing
    setMarkdown(savedMarkdown)
  }

  func toggle(_ task: PlanTask) {
    setMarkdown(MarkdownParser.settingCompletion(!task.isCompleted, task: task, in: markdown))
    save()
  }

  func delete(taskIDs: Set<UUID>) {
    reparse()
    let tasks = plan.tasks.filter { taskIDs.contains($0.id) }
    guard !tasks.isEmpty else { return }
    setMarkdown(MarkdownEditing.deletingTasks(tasks, in: markdown))
    save()
  }

  func move(_ task: PlanTask, to destination: PlanTask?) {
    setMarkdown(MarkdownEditing.movingTask(task, to: destination, plan: plan, in: markdown))
    save()
  }

  // MARK: Selection

  /// `nil` while selection mode is off; an initially empty set while on.
  var selection: Set<UUID>?
  var isSelecting: Bool { selection != nil }

  /// Selected tasks in plan order.
  var selectedTasks: [PlanTask] {
    guard let selection else { return [] }
    return plan.tasks.filter { selection.contains($0.id) }
  }

  func startSelecting() { selection = [] }
  func stopSelecting() { selection = nil }

  func toggleSelection(_ task: PlanTask) {
    guard var selection else { return }
    if selection.contains(task.id) {
      selection.remove(task.id)
    } else {
      selection.insert(task.id)
    }
    self.selection = selection
  }

  /// Publishes the drop immediately; the workspace saves it after a pause.
  func reorder(_ order: [PlanTask]) {
    reparse()
    guard let reordered = MarkdownEditing.reorderingTasks(order.map(\.id), plan: plan, in: markdown)
    else {
      error = String(localized: "Could not reorder tasks. Please try again.")
      return
    }
    markdown = reordered.markdown
    plan = reordered.plan
    parsedMarkdown = reordered.markdown
  }
}
