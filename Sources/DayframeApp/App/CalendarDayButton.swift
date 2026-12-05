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
        .foregroundStyle(
          isToday
            ? AnyShapeStyle(DayframeStyle.citrusInk(in: colorScheme)) : AnyShapeStyle(.primary)
        )
        .minimumScaleFactor(0.6)
        .lineLimit(1)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, minHeight: 44)
        .background {
          // The selected day gets a 藍 wash behind the number; today's
          // number is 蜜柑 text. One round marker, no thin ring.
          RoundedRectangle(cornerRadius: 10)
            .fill(DayframeStyle.accent(in: colorScheme).opacity(0.14))
            .opacity(isSelected ? 1 : 0)
        }
        .overlay(alignment: .bottom) {
          if isToday {
            Circle()
              .fill(DayframeStyle.citrusInk(in: colorScheme))
              .frame(width: 4, height: 4)
              .padding(.bottom, 3)
              .accessibilityHidden(true)
              .allowsHitTesting(false)
          }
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
