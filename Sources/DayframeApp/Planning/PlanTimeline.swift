import DayframeCore
import SwiftUI

struct PlanTimeline: View {
  @Environment(\.calendar) private var calendar
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.locale) private var locale
  let session: EditorSession
  let edit: (PlanTask) -> Void

  var body: some View {
    let timed = session.plan.tasks.filter { $0.scheduledTime != nil }
    let untimed = session.plan.tasks.filter { $0.scheduledTime == nil }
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
        if !session.plan.title.isEmpty,
          MarkdownParser.parseDate(session.plan.title, relativeTo: session.record.displayDate())
            == nil
        {
          Text(session.plan.title)
            .font(DayframeStyle.japaneseHeading(size: 22, relativeTo: .title2))
        }
        ProgressView(value: session.plan.progress)
          .progressViewStyle(RailProgressStyle())
          .accessibilityLabel("Completion")
        Text("\(session.plan.completedCount) / \(session.plan.tasks.count) completed")
          .font(.callout).monospacedDigit().foregroundStyle(.secondary)
        if session.plan.tasks.isEmpty {
          ContentUnavailableView("An open day", systemImage: "sun.max", description: Text(""))
        }
        TaskGroup(title: String(localized: "Timeline"), tasks: timed, session: session, edit: edit)
        if !untimed.isEmpty {
          TaskGroup(
            title: String(localized: "Anytime"), tasks: untimed, session: session, edit: edit)
        }
      }
      .padding(DayframeStyle.margin).frame(maxWidth: 720)
      .frame(maxWidth: .infinity)
    }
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
