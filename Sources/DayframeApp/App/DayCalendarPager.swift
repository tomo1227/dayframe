#if os(iOS)
  import SwiftUI

  struct DayCalendarPager: View {
    @Environment(\.calendar) private var calendar
    @State private var page: Int? = 0
    let month: DateInterval
    let selectedDate: Date
    let selectDate: @MainActor @Sendable (Date) -> Void
    let moveMonth: (Int) -> Void

    var body: some View {
      ScrollView(.horizontal) {
        HStack(alignment: .top, spacing: 0) {
          ForEach(-1...1, id: \.self) { offset in
            if let date = calendar.date(byAdding: .month, value: offset, to: month.start),
              let pageMonth = calendar.dateInterval(of: .month, for: date)
            {
              DayCalendarMonthGrid(
                month: pageMonth, selectedDate: selectedDate, selectDate: selectDate
              )
              .containerRelativeFrame(.horizontal)
              .accessibilityHidden(offset != 0)
            }
          }
        }
        .scrollTargetLayout()
      }
      .defaultScrollAnchor(.center, for: .initialOffset)
      .scrollPosition(id: $page, anchor: .center)
      .scrollTargetBehavior(.paging)
      .scrollIndicators(.hidden)
      .onScrollPhaseChange { _, phase in
        // Keep both neighbors in place until the native page animation finishes.
        if phase == .idle, let page, page != 0 {
          moveMonth(page)
        }
      }
      .accessibilityIdentifier("calendar-month-grid")
    }
  }
#endif
