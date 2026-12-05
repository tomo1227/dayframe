import DayframeCore
import SwiftData
import SwiftUI

struct DayWorkspace: View {
  @Environment(\.scenePhase) private var scenePhase
  @State private var session: EditorSession
  @State private var mode: EditorMode = .plan
  @State private var taskDraft: TaskDraft?
  @State private var detailTask: PlanTask?
  @State private var showingPlanActions = false
  @State private var showingSection = false
  @State private var editingSection: PlanSection?
  @State private var showingExport = false
  @State private var showingError = false
  @State private var taskIDsToDelete: Set<UUID>?

  init(record: DayRecord, context: ModelContext) {
    _session = State(initialValue: EditorSession(record: record, context: context))
  }

  var body: some View {
    WorkspaceLayout(session: session, mode: $mode, edit: edit, openDetail: { detailTask = $0 })
      .toolbar {
        ToolbarItemGroup(placement: .primaryAction) {
          Button("New task", systemImage: "plus", action: addTask).keyboardShortcut("n")
            .accessibilityIdentifier("new-task")
          Button("Export image", systemImage: "square.and.arrow.up", action: exportImage)
            .accessibilityIdentifier("export-image")
            .keyboardShortcut("e", modifiers: [.command, .shift])
          if session.isSelecting {
            Button("Done", action: session.stopSelecting)
              .accessibilityIdentifier("done-selecting")
            if !session.selectedTasks.isEmpty {
              Button(
                "Delete \(session.selectedTasks.count) tasks",
                systemImage: "trash"
              ) {
                taskIDsToDelete = Set(session.selectedTasks.map(\.id))
              }
              .tint(.red)
              .accessibilityIdentifier("delete-selected-tasks")
            }
          } else {
            Button("Select", systemImage: "checkmark.circle", action: session.startSelecting)
              .accessibilityIdentifier("select-tasks")
          }
        }
        ToolbarItem(placement: .primaryAction) {
          Button("Plan actions", systemImage: "ellipsis", action: openPlanActions)
            .accessibilityIdentifier("plan-actions")
            .popover(isPresented: $showingPlanActions) {
              WorkspaceActions(
                session: session, addSection: addSection, editSection: editSection)
            }
        }
      }
      .sheet(item: $taskDraft) { draft in TaskEditor(draft: draft, session: session) }
      .sheet(item: $detailTask) { task in TaskDetailView(task: task, session: session) }
      .sheet(isPresented: $showingSection) {
        SectionEditor(section: editingSection, session: session)
      }
      .sheet(isPresented: $showingExport) {
        ExportView(plan: session.plan, markdown: session.markdown)
      }
      .alert("Delete selected tasks?", item: $taskIDsToDelete) { taskIDs in
        Button("Cancel", role: .cancel) {}
        Button("Delete \(taskIDs.count) tasks", role: .destructive) {
          session.delete(taskIDs: taskIDs)
          session.stopSelecting()
        }
      }
      .alert("Unable to complete action", isPresented: $showingError) {
      } message: {
        Text(session.error ?? "")
      }
      .onChange(of: mode) { session.stopSelecting() }
      .onChange(of: session.markdown) { session.reparse() }
      .onChange(of: session.record.markdown) { session.receiveRecordChange() }
      .onChange(of: session.error) { showingError = session.error != nil }
      .onChange(of: scenePhase) { if scenePhase != .active { session.save() } }
      .task(id: session.markdown) { await session.saveAfterPause() }
      .onDisappear(perform: leaveWorkspace)
  }

  private func addTask() {
    session.stopSelecting()
    taskDraft = TaskDraft()
  }
  private func openPlanActions() {
    session.stopSelecting()
    showingPlanActions = true
  }
  private func edit(_ task: PlanTask) { taskDraft = TaskDraft(task: task) }
  private func addSection() {
    session.stopSelecting()
    editingSection = nil
    showingSection = true
  }
  private func editSection(_ section: PlanSection) {
    session.stopSelecting()
    editingSection = section
    showingSection = true
  }
  private func exportImage() {
    session.stopSelecting()
    session.save()
    showingExport = true
  }

  private func leaveWorkspace() {
    session.stopSelecting()
    session.save()
  }
}
