import DayframeCore
import SwiftUI

struct PlanTimeline: View {
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.locale) private var locale
  let session: EditorSession
  let edit: (PlanTask) -> Void
  let openDetail: (PlanTask) -> Void
  var onTwoFingerTapHeader: () -> Void = {}

  var body: some View {
    let plan = session.plan
    let timed = plan.tasks.filter { $0.scheduledTime != nil }
    let untimed = plan.tasks.filter { $0.scheduledTime == nil }
    let sectionTitles = Dictionary(uniqueKeysWithValues: plan.sections.map { ($0.id, $0.title) })
    ScrollView {
      LazyVStack(alignment: .leading, spacing: 12) {
        let weekday = plan.date.formatted(
          .dateTime.weekday(.abbreviated).locale(locale))
        let numericDate = plan.date.formatted(
          Date.FormatStyle(date: .numeric).locale(locale))
        Text(verbatim: "\(numericDate)(\(weekday))")
          .font(DayframeStyle.japaneseHeading(size: 34, relativeTo: .largeTitle))
          .foregroundStyle(DayframeStyle.ink(in: colorScheme))
          .frame(maxWidth: .infinity, alignment: .leading)
          .contentShape(Rectangle())
          #if os(iOS)
            .gesture(TwoFingerTapGesture(action: onTwoFingerTapHeader))
          #endif
          .accessibilityIdentifier("plan-date-heading")
        ProgressView(value: plan.progress)
          .progressViewStyle(RailProgressStyle())
          .accessibilityLabel("Completion")
          .padding(.vertical, 4)  // breathing room around the 10pt capsule.
        HStack(spacing: 4) {
          Text("\(plan.completedCount)")
            .font(.callout.weight(.semibold)).monospacedDigit()
            .foregroundStyle(DayframeStyle.accent(in: colorScheme))
          Text("/")
          Text("\(plan.tasks.count)")
            .font(.callout).monospacedDigit()
          Text("completed")
        }
        .font(.callout)
        .foregroundStyle(.secondary)
        if plan.tasks.isEmpty {
          ContentUnavailableView("An open day", systemImage: "sun.max", description: Text(""))
        }
        TaskGroup(
          title: String(localized: "Timeline"), collectionID: "timed", tasks: timed,
          sectionTitles: sectionTitles, session: session, edit: edit, openDetail: openDetail)
        if !untimed.isEmpty {
          TaskGroup(
            title: String(localized: "Remind"), collectionID: "untimed", tasks: untimed,
            sectionTitles: sectionTitles, session: session, edit: edit, openDetail: openDetail)
        }
      }
      .padding(DayframeStyle.margin).frame(maxWidth: 720)
      .frame(maxWidth: .infinity)
      .reorderContainer(
        for: PlanTask.self, in: String.self, isEnabled: !session.isSelecting, move: moveTasks)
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

/// A rounded 10pt capsule of 藍 over a rail-colored track. The capsule is the
/// one loud element of the plan screen — everything else stays quiet around it.
private struct RailProgressStyle: ProgressViewStyle {
  @Environment(\.colorScheme) private var scheme

  func makeBody(configuration: Configuration) -> some View {
    GeometryReader { proxy in
      ZStack(alignment: .leading) {
        Capsule()
          .fill(DayframeStyle.rail(in: scheme).opacity(0.4))
        Capsule()
          .fill(DayframeStyle.accent(in: scheme))
          .frame(width: max(10, proxy.size.width * (configuration.fractionCompleted ?? 0)))
      }
    }
    .frame(height: 10)
    .frame(maxWidth: .infinity)
  }
}
