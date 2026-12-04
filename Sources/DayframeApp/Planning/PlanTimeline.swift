import DayframeCore
import SwiftUI

struct PlanTimeline: View {
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.locale) private var locale
  let session: EditorSession
  let edit: (PlanTask) -> Void
  let openDetail: (PlanTask) -> Void

  var body: some View {
    let plan = session.plan
    let (timed, untimed) = splitTasks(plan.tasks)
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
        if !plan.tasks.isEmpty {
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

  /// Same-group reorders keep their time slots; cross-group moves change timing.
  private func moveTasks(_ difference: ReorderDifference<UUID, String>) {
    guard !session.isSelecting else { return }
    let groups = ["timed", "untimed"]
    guard groups.contains(difference.destination.collectionID) else { return }
    let sources = difference.sources.compactMap { id in session.plan.tasks.first { $0.id == id } }
    guard sources.count == difference.sources.count, let firstSource = sources.first else { return }
    let sourceGroup = groupOf(firstSource)
    guard sources.allSatisfy({ groupOf($0) == sourceGroup }) else { return }
    guard sourceGroup != difference.destination.collectionID else {
      reorderWithinGroup(difference, group: sourceGroup)
      return
    }
    moveAcrossGroups(difference, sources: sources)
  }

  private func reorderWithinGroup(
    _ difference: ReorderDifference<UUID, String>, group: String
  ) {
    let section = session.plan.tasks.filter { groupOf($0) == group }
    var reordered = section
    difference.apply(to: &reordered)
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
    _ difference: ReorderDifference<UUID, String>, sources: [PlanTask]
  ) {
    let destinationGroup = difference.destination.collectionID
    let sourceIDs = Set(sources.map(\.id))
    let isEnd: Bool
    var anchorID: UUID?
    switch difference.destination.position {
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
    for source in sources {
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
      plan = MarkdownParser.parse(markdown, date: plan.date, previous: plan)
      if isEnd { anchorID = task.id }
    }
    session.setMarkdown(markdown)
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
