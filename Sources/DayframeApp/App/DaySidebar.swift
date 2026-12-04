import DayframeCore
import SwiftUI

struct DaySidebar: View {
  @Environment(\.calendar) private var calendar
  @Environment(\.colorScheme) private var colorScheme
  let selectedDate: Date
  let records: [DayRecord]
  let selectDate: @MainActor @Sendable (Date) -> Void
  let delete: @MainActor @Sendable (DayRecord) -> Void

  var body: some View {
    List {
      Section {
        VStack(alignment: .leading, spacing: 4) {
          #if os(iOS)
            DayCalendar(selectedDate: selectedDate, selectDate: selectDate)
          #else
            DatePicker(
              "Date", selection: Binding(get: { selectedDate }, set: selectDate),
              displayedComponents: .date
            )
            .datePickerStyle(.graphical)
          #endif
          Button(action: today) {
            Label("Today", systemImage: "calendar")
              .labelStyle(.titleAndIcon)
              .font(.subheadline.weight(.semibold))
              .foregroundStyle(DayframeStyle.accent(in: colorScheme))
              .padding(.horizontal, 12)
              .padding(.vertical, 5)
              .background(DayframeStyle.accent(in: colorScheme).opacity(0.12), in: Capsule())
              .frame(minHeight: 44)
              .contentShape(.rect)
          }
          .buttonStyle(.plain)
          .keyboardShortcut("t", modifiers: [.command, .shift])
        }
      }
      Section("Your days") {
        ForEach(uniqueDays) { record in
          Button(action: { select(record) }) {
            HStack {
              Text(
                record.displayDate(calendar: calendar),
                format: .dateTime.month(.abbreviated).day().weekday(.abbreviated))
              Spacer()
              if calendar.isDate(record.displayDate(calendar: calendar), inSameDayAs: selectedDate)
              {
                Image(systemName: "circle.fill").font(.system(size: 6))
                  .foregroundStyle(DayframeStyle.citrus(in: colorScheme))
                  .accessibilityHidden(true)
              }
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(.rect)
          }
          .buttonStyle(.plain)
          .accessibilityIdentifier("saved-day-\(record.dayKey)")
          .contextMenu {
            Button("Delete day", systemImage: "trash", role: .destructive) { delete(record) }
          }
          .swipeActions {
            Button("Delete day", systemImage: "trash", role: .destructive) {
              delete(record)
            }
            .labelStyle(.iconOnly)
            .tint(.red)
          }
        }
      }
    }
    #if os(macOS)
      .navigationTitle("Dayframe")
    #endif
    .navigationSplitViewColumnWidth(min: 240, ideal: 280, max: 340)
  }

  private var uniqueDays: [DayRecord] {
    var seen: Set<String> = []
    return records.filter { $0.hasPlanContent && seen.insert($0.dayKey).inserted }
  }
  private func today() { selectDate(.now) }
  private func select(_ record: DayRecord) { selectDate(record.displayDate(calendar: calendar)) }
}
