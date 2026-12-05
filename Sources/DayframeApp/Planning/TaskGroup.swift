import DayframeCore
import SwiftUI

struct TaskGroup: View {
  @Environment(\.colorScheme) private var scheme

  let title: String
  /// Identifies this group inside the timeline's reorder container.
  let collectionID: String
  let tasks: [PlanTask]
  let sectionTitles: [UUID: String]
  let session: EditorSession
  let edit: (PlanTask) -> Void
  let openDetail: (PlanTask) -> Void
  var moveDirectly: (([UUID], ReorderDifference<UUID, String>.Destination) -> Void)?
  var appendTimedTasks: (([TimelineTaskDrag]) -> Void)?

  var body: some View {
    let showsRail = tasks.allSatisfy { $0.scheduledTime != nil }
    VStack(alignment: .leading, spacing: 0) {
      VStack(alignment: .leading, spacing: 0) {
        Text(title)
          .font(DayframeStyle.japaneseHeading(size: 16, relativeTo: .callout))
          .foregroundStyle(DayframeStyle.ink(in: scheme))
          .accessibilityAddTraits(.isHeader)
          .padding(.top, DayframeStyle.spacing).padding(.bottom, 12)
        if tasks.isEmpty && appendTimedTasks != nil {
          Color.clear.frame(height: 44).accessibilityHidden(true)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .contentShape(Rectangle())
      .dropDestination(
        for: TimelineTaskDrag.self, isEnabled: appendTimedTasks != nil && !session.isSelecting
      ) { items, _ in
        appendTimedTasks?(items)
      }
      ForEach(tasks) { task in
        let row = TaskRow(
          task: task, sectionTitle: task.sectionId.flatMap { sectionTitles[$0] },
          session: session, edit: edit, openDetail: openDetail,
          rail: showsRail ? railSegment(for: task) : .none
        )
        if let moveDirectly {
          row
            .draggable(TimelineTaskDrag(id: task.id))
            .dropDestination(for: TimelineTaskDrag.self) { items, drop in
              guard let index = tasks.firstIndex(where: { $0.id == task.id }) else { return }
              let ids = items.map(\.id)
              guard !ids.contains(task.id) else { return }
              let insertionIndex = drop.location.y < drop.size.height / 2 ? index : index + 1
              let following = tasks.dropFirst(insertionIndex).first { !ids.contains($0.id) }
              moveDirectly(
                ids,
                .init(
                  position: following.map { .before($0.id) } ?? .end,
                  collectionID: collectionID))
            }
        } else {
          row
        }
      }
      .reorderable(collectionID: collectionID)
    }
  }

  /// The rail carries only rows that are actually on the clock.
  private func railSegment(for task: PlanTask) -> TaskRow.RailSegment {
    switch (task.id == tasks.first?.id, task.id == tasks.last?.id) {
    case (true, true): return .solo
    case (true, false): return .start
    case (false, true): return .end
    default: return .middle
    }
  }
}
