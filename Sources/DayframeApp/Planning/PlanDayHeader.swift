import SwiftUI

struct PlanDayHeader: View {
  @Environment(\.calendar) private var calendar
  @Environment(\.colorScheme) private var scheme
  @Environment(\.locale) private var locale

  let date: Date
  let completedCount: Int
  let taskCount: Int
  let progress: Double

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      if calendar.isDateInToday(date) {
        Label("Today", systemImage: "sun.max.fill")
          .font(DayframeStyle.japaneseHeading(size: 14, relativeTo: .subheadline))
          .foregroundStyle(DayframeStyle.citrusInk(in: scheme))
      }

      Text(
        date,
        format: .dateTime.year().month(.wide).day().weekday(.abbreviated).locale(locale)
      )
      .font(DayframeStyle.japaneseHeading(size: 30, relativeTo: .title))
      .foregroundStyle(DayframeStyle.ink(in: scheme))
      .accessibilityAddTraits(.isHeader)

      VStack(alignment: .leading, spacing: 8) {
        Text("\(completedCount) / \(taskCount) completed")
          .font(.subheadline.monospacedDigit())
          .foregroundStyle(DayframeStyle.ink(in: scheme))
          .accessibilityHidden(true)
        ProgressView(value: progress)
          .progressViewStyle(RailProgressStyle())
          .accessibilityLabel("Completion")
          .accessibilityValue(Text("\(completedCount) / \(taskCount) completed"))
      }
    }
    .padding(DayframeStyle.spacing)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(DayframeStyle.dayPaper(in: scheme), in: .rect(cornerRadius: 20))
  }
}

private struct RailProgressStyle: ProgressViewStyle {
  @Environment(\.colorScheme) private var scheme

  func makeBody(configuration: Configuration) -> some View {
    GeometryReader { proxy in
      let fraction = configuration.fractionCompleted ?? 0
      ZStack(alignment: .leading) {
        Capsule()
          .fill(DayframeStyle.rail(in: scheme).opacity(0.65))
        if fraction > 0 {
          Capsule()
            .fill(DayframeStyle.accent(in: scheme))
            .frame(width: proxy.size.width * fraction)
        }
      }
    }
    .frame(height: 8)
  }
}
