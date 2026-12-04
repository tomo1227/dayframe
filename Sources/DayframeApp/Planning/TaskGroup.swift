import DayframeCore
import SwiftUI

struct TaskGroup: View {
  let title: String
  /// Identifies this group inside the timeline's reorder container.
  let collectionID: String
  let tasks: [PlanTask]
  let sectionTitles: [UUID: String]
  let session: EditorSession
  let edit: (PlanTask) -> Void
  let openDetail: (PlanTask) -> Void

  var body: some View {
    let showsRail = tasks.allSatisfy { $0.scheduledTime != nil }
    VStack(alignment: .leading, spacing: 0) {
      Text(title)
        .font(DayframeStyle.japaneseHeading(size: 16, relativeTo: .callout))
        .foregroundStyle(.secondary)
        .padding(.top, 24).padding(.bottom, 12)
      ForEach(Array(tasks.enumerated()), id: \.element.id) { index, task in
        TaskRow(
          task: task, sectionTitle: task.sectionId.flatMap { sectionTitles[$0] },
          session: session, edit: edit, openDetail: openDetail,
          rail: showsRail ? railSegment(index) : .none
        )
      }
      .reorderable(collectionID: collectionID)
    }
  }

  /// The rail carries only rows that are actually on the clock.
  private func railSegment(_ index: Int) -> TaskRow.RailSegment {
    switch (index == 0, index == tasks.count - 1) {
    case (true, true): return .solo
    case (true, false): return .start
    case (false, true): return .end
    default: return .middle
    }
  }
}
