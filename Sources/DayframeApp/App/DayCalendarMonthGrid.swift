#if os(iOS)
  import SwiftUI

  struct DayCalendarMonthGrid: View {
    @Environment(\.calendar) private var calendar
    @Environment(\.locale) private var locale
    let month: DateInterval
    let selectedDate: Date
    let selectDate: @MainActor @Sendable (Date) -> Void

    private static let columns = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    var body: some View {
      let leading =
        (calendar.component(.weekday, from: month.start) - calendar.firstWeekday + 7) % 7
      LazyVGrid(columns: Self.columns, spacing: 0) {
        ForEach(0..<7) { index in
          if let date = calendar.date(byAdding: .day, value: index - leading, to: month.start) {
            Text(date, format: dateFormat.weekday(.narrow))
              .font(.caption)
              .foregroundStyle(.secondary)
              .accessibilityHidden(true)
          }
        }
        ForEach(0..<leading, id: \.self) { _ in
          Color.clear.accessibilityHidden(true)
        }
        ForEach(days, id: \.self) { date in
          CalendarDayButton(date: date, selectedDate: selectedDate, selectDate: selectDate)
        }
      }
    }

    private var dateFormat: Date.FormatStyle {
      .init(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
    }

    private var days: [Date] {
      guard let range = calendar.range(of: .day, in: .month, for: month.start) else { return [] }
      return (0..<range.count).compactMap { offset in
        calendar.date(byAdding: .day, value: offset, to: month.start)
      }.filter { $0 < month.end }
    }
  }
#endif
