import DayframeCore
import SwiftUI

struct CalendarDayButton: View {
  @Environment(\.calendar) private var calendar
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.locale) private var locale
  let date: Date
  let selectedDate: Date
  let selectDate: @MainActor @Sendable (Date) -> Void

  var body: some View {
    let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
    let isToday = calendar.isDateInToday(date)
    Button(action: openDay) {
      Text(date, format: dateFormat.day())
        .monospacedDigit()
        .fontWeight(isSelected || isToday ? .bold : .regular)
        .foregroundStyle(isToday ? AnyShapeStyle(DayframeStyle.accent(in: colorScheme)) : AnyShapeStyle(.primary))
        .minimumScaleFactor(0.6)
        .lineLimit(1)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, minHeight: 44)
        .overlay {
          // The selected day becomes a clock face: a thin 藍 ring.
          Circle()
            .strokeBorder(
              isSelected ? AnyShapeStyle(DayframeStyle.accent(in: colorScheme)) : AnyShapeStyle(.clear),
              lineWidth: 1.5
            )
        }
        .contentShape(.rect)
    }
    .buttonStyle(.plain)
    .accessibilityLabel(Text(date, format: dateFormat.weekday(.wide).month(.wide).day().year()))
    .accessibilityAddTraits(isSelected ? .isSelected : [])
    .accessibilityIdentifier("calendar-day-\(DayRecord.key(for: date, calendar: calendar))")
  }

  private var dateFormat: Date.FormatStyle {
    .init(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
  }

  private func openDay() { selectDate(date) }
}
