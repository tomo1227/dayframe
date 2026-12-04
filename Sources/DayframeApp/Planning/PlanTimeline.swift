import DayframeCore
import SwiftUI

struct PlanTimeline: View {
  @Environment(\.calendar) private var calendar
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.locale) private var locale
  let session: EditorSession
  let openDetail: (PlanTask) -> Void
  let edit: (PlanTask) -> Void

  var body: some View {
    let plan = session.plan
    let timed = plan.tasks.filter { $0.scheduledTime != nil }
    let untimed = plan.tasks.filter { $0.scheduledTime == nil }
    let sectionTitles = Dictionary(uniqueKeysWithValues: plan.sections.map { ($0.id, $0.title) })
    ScrollView {
      LazyVStack(alignment: .leading, spacing: 12) {
        HStack(alignment: .firstTextBaseline) {
          Text(session.plan.date, format: .dateTime.weekday(.wide).locale(locale))
            .font(DayframeStyle.japaneseHeading(size: 20, relativeTo: .title3))
            .foregroundStyle(DayframeStyle.ink(in: colorScheme))
          Spacer()
          if calendar.isDateInToday(session.plan.date) {
            Image(systemName: "sun.max")
              .font(.system(size: 17, weight: .light))
              .foregroundStyle(DayframeStyle.accent(in: colorScheme))
              .accessibilityHidden(true)
          }
        }
        Text(session.plan.date, format: .dateTime.month(.wide).day().year().locale(locale))
          .font(DayframeStyle.japaneseHeading(size: 34, relativeTo: .largeTitle))
          .foregroundStyle(DayframeStyle.ink(in: colorScheme))
        ProgressView(value: session.plan.progress)
          .progressViewStyle(RailProgressStyle())
          .accessibilityLabel("Completion")
        Text("\(session.plan.completedCount) / \(session.plan.tasks.count) completed")
          .font(.callout).monospacedDigit().foregroundStyle(.secondary)
        if session.plan.tasks.isEmpty {
          ContentUnavailableView("An open day", systemImage: "sun.max", description: Text(""))
        }
        TaskGroup(
          title: String(localized: "Timeline"), collectionID: "timed", tasks: timed,
          sectionTitles: sectionTitles, session: session, edit: edit, openDetail: openDetail)
        if !untimed.isEmpty {
          TaskGroup(
            title: String(localized: "Anytime"), collectionID: "untimed", tasks: untimed,
            sectionTitles: sectionTitles, session: session, edit: edit, openDetail: openDetail)
        }
      }
      .padding(DayframeStyle.margin).frame(maxWidth: 720)
      .frame(maxWidth: .infinity)
      .reorderContainer(for: PlanTask.self, in: String.self, move: moveTasks)
    }
    .swipeActionsContainer()
  }

  /// Applies a same-group reorder difference and rebuilds the full task order.
  /// Cross-group moves are ignored so dragging never adds or removes a time.
  private func moveTasks(_ difference: ReorderDifference<UUID, String>) {
    guard !session.isSelecting else { return }
    let groups = ["timed", "untimed"]
    guard
      let sourceGroup = groups.first(where: { group in
        difference.sources.allSatisfy { id in
          session.plan.tasks.first { $0.id == id }.map { groupOf($0) == group } ?? false
        }
      }),
      sourceGroup == difference.destination.collectionID
    else { return }
    let section = session.plan.tasks.filter { groupOf($0) == sourceGroup }
    var reordered = section
    difference.apply(to: &reordered)
    guard reordered.map(\.id) != section.map(\.id) else { return }
    var order: [PlanTask] = []
    order.reserveCapacity(session.plan.tasks.count)
    var sourceIndex = 0
    for task in session.plan.tasks {
      if groupOf(task) == sourceGroup {
        order.append(reordered[sourceIndex])
        sourceIndex += 1
      } else {
        order.append(task)
      }
    }
    session.reorder(order)
  }

  private func groupOf(_ task: PlanTask) -> String {
    task.scheduledTime == nil ? "untimed" : "timed"
  }
}

/// A flat 2pt line in 藍 over a rail-colored track — the timetable reads time
/// as lines, so progress is a line too, not a capsule.
private struct RailProgressStyle: ProgressViewStyle {
  @Environment(\.colorScheme) private var scheme

  func makeBody(configuration: Configuration) -> some View {
    GeometryReader { proxy in
      ZStack(alignment: .leading) {
        Rectangle()
          .fill(DayframeStyle.rail(in: scheme).opacity(0.45))
          .frame(height: 2)
        Rectangle()
          .fill(DayframeStyle.accent(in: scheme))
          .frame(width: proxy.size.width * (configuration.fractionCompleted ?? 0), height: 2)
      }
    }
    .frame(height: 2)
    .frame(maxWidth: .infinity)
  }
}
