import DayframeCore
import SwiftData
import SwiftUI

@MainActor @Observable
final class EditorSession {
  var markdown: String
  private(set) var plan: DailyPlan
  var error: String?
  let record: DayRecord
  let repository: DayRepository
  private var savedMarkdown: String
  private var lastRecordMarkdown: String

  init(record: DayRecord, context: ModelContext) {
    self.record = record
    repository = DayRepository(context: context)
    let editingMarkdown = record.markdownForEditing
    markdown = editingMarkdown
    savedMarkdown = editingMarkdown
    lastRecordMarkdown = record.markdown
    plan = record.plan
    if editingMarkdown != record.markdown { reparse() }
  }

  func reparse() {
    plan = MarkdownParser.parse(
      markdown, date: record.displayDate(), previous: plan, dayId: record.id)
  }

  func setMarkdown(_ value: String) {
    markdown = value
    reparse()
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
          localized: "This plan was edited in another window. Your draft was saved in Dayframe/Recovered.")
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

  func delete(_ tasks: [PlanTask]) {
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

  /// Reorders tasks to `order` by moving each displaced task back onto its
  /// target position, re-parsing between steps so task identities survive.
  func reorder(_ order: [PlanTask]) {
    guard order.count > 1 else { return }
    var current = plan.tasks
    guard Set(current.map(\.id)) == Set(order.map(\.id)) else { return }
    for (index, target) in order.enumerated() {
      guard current.indices.contains(index), current[index].id != target.id else { continue }
      guard let actual = current.first(where: { $0.id == target.id }) else { continue }
      setMarkdown(MarkdownEditing.movingTask(actual, to: current[index], plan: plan, in: markdown))
      current = plan.tasks
    }
    save()
  }
}
