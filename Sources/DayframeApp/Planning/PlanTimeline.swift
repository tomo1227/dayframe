import DayframeCore
import SwiftUI

struct PlanTimeline: View {
  let session: EditorSession
  let edit: (PlanTask) -> Void
  let openDetail: (PlanTask) -> Void

  private var needsDirectTaskDrag: Bool {
    #if os(iOS)
      // Older SwiftUI runtimes can trap when lifting a row from the reorder container.
      if #unavailable(iOS 27.2) {
        return true
      }
    #endif
    return false
  }

  var body: some View {
    let plan = session.plan
    let (timed, untimed) = splitTasks(plan.tasks)
    let sectionTitles = Dictionary(uniqueKeysWithValues: plan.sections.map { ($0.id, $0.title) })
    let directDrag = needsDirectTaskDrag
    let directMove: (([UUID], ReorderDifference<UUID, String>.Destination) -> Void)? =
      directDrag && !session.isSelecting
      ? { ids, destination in
        moveTasks(ids, to: destination)
      } : nil
    let timeline: TaskGroup = TaskGroup(
      title: String(localized: "Timeline"), collectionID: "timed", tasks: timed,
      sectionTitles: sectionTitles, session: session, edit: edit, openDetail: openDetail,
      moveDirectly: directMove)
    let reminders: TaskGroup = TaskGroup(
      title: String(localized: "Remind"), collectionID: "untimed", tasks: untimed,
      sectionTitles: sectionTitles, session: session, edit: edit, openDetail: openDetail,
      moveDirectly: directMove,
      appendTimedTasks: { items in dropIntoRemind(items) }
    )
    ScrollView {
      LazyVStack(alignment: .leading, spacing: 12) {
        PlanDayHeader(
          date: plan.date, completedCount: plan.completedCount,
          taskCount: plan.tasks.count, progress: plan.progress)
        if plan.tasks.isEmpty {
          ContentUnavailableView("An open day", systemImage: "sun.max", description: Text(""))
        }
        timeline
        if !plan.tasks.isEmpty {
          reminders
        }
      }
      .padding(DayframeStyle.margin).frame(maxWidth: 720)
      .frame(maxWidth: .infinity)
      .reorderContainer(
        for: TimelineTaskDrag.self, in: String.self,
        isEnabled: !session.isSelecting && !directDrag, move: applyReorder
      )
      .dragContainer(for: TimelineTaskDrag.self) { (id: UUID) in
        [TimelineTaskDrag(id: id)]
      }
    }
    .swipeActionsContainer()
  }

  private func splitTasks(_ tasks: [PlanTask]) -> (timed: [PlanTask], untimed: [PlanTask]) {
    var timed: [PlanTask] = []
    var untimed: [PlanTask] = []
    for task in tasks {
      if task.scheduledTime == nil {
        untimed.append(task)
      } else {
        timed.append(task)
      }
    }
    return (timed, untimed)
  }

  private func dropIntoRemind(_ items: [TimelineTaskDrag]) {
    let timedIDs = Set(session.plan.tasks.lazy.filter { $0.scheduledTime != nil }.map(\.id))
    let ids = items.map(\.id)
    guard ids.allSatisfy(timedIDs.contains) else { return }
    moveTasks(ids, to: .init(position: .end, collectionID: "untimed"))
  }

  private func applyReorder(_ difference: ReorderDifference<UUID, String>) {
    moveTasks(difference.sources, to: difference.destination)
  }

  /// Same-group reorders keep their time slots; cross-group moves change timing.
  private func moveTasks(
    _ ids: [UUID], to destination: ReorderDifference<UUID, String>.Destination
  ) {
    guard !session.isSelecting else { return }
    let groups = ["timed", "untimed"]
    guard groups.contains(destination.collectionID) else { return }
    let sources = ids.compactMap { id in session.plan.tasks.first { $0.id == id } }
    guard sources.count == ids.count, let firstSource = sources.first else { return }
    let sourceGroup = groupOf(firstSource)
    guard sources.allSatisfy({ groupOf($0) == sourceGroup }) else { return }
    guard sourceGroup != destination.collectionID else {
      reorderWithinGroup(ids, to: destination)
      return
    }
    moveAcrossGroups(to: destination, sources: sources)
  }

  private func reorderWithinGroup(
    _ ids: [UUID], to destination: ReorderDifference<UUID, String>.Destination
  ) {
    let group = destination.collectionID
    let section = session.plan.tasks.filter { groupOf($0) == group }
    var reordered = section
    destination.apply(moving: ids, to: &reordered)
    guard reordered.map(\.id) != section.map(\.id) else { return }
    var order: [PlanTask] = []
    order.reserveCapacity(session.plan.tasks.count)
    var sourceIndex = 0
    for task in session.plan.tasks {
      if groupOf(task) == group {
        order.append(reordered[sourceIndex])
        sourceIndex += 1
      } else {
        order.append(task)
      }
    }
    session.reorder(order)
  }

  private func moveAcrossGroups(
    to destination: ReorderDifference<UUID, String>.Destination, sources: [PlanTask]
  ) {
    let destinationGroup = destination.collectionID
    let sourceIDs = Set(sources.map(\.id))
    let isEnd: Bool
    var anchorID: UUID?
    switch destination.position {
    case .before(let followingID):
      guard
        let anchor = session.plan.tasks.first(where: { $0.id == followingID }),
        groupOf(anchor) == destinationGroup, !sourceIDs.contains(anchor.id)
      else { return }
      anchorID = followingID
      isEnd = false
    case .end:
      anchorID =
        session.plan.tasks.last {
          groupOf($0) == destinationGroup && !sourceIDs.contains($0.id)
        }?.id
      isEnd = true
    }

    var markdown = session.markdown
    var plan = session.plan
    for (index, source) in sources.enumerated() {
      guard let task = plan.tasks.first(where: { $0.id == source.id }) else { return }
      let destination =
        anchorID.flatMap { id in plan.tasks.first { $0.id == id } } ?? task
      let scheduledTime =
        destinationGroup == "timed"
        ? destination.scheduledTime ?? TaskDraft.defaultTime
        : nil
      markdown = MarkdownEditing.movingTask(
        task, to: destination, afterDestination: isEnd,
        scheduledTime: scheduledTime, plan: plan, in: markdown)
      if index + 1 < sources.count {
        plan = MarkdownParser.parse(markdown, date: plan.date, previous: plan)
        if isEnd { anchorID = task.id }
      }
    }
    session.setMarkdown(markdown)
  }

  private func groupOf(_ task: PlanTask) -> String {
    task.scheduledTime == nil ? "untimed" : "timed"
  }
}
