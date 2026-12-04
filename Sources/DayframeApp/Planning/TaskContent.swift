import DayframeCore
import SwiftUI

struct TaskContent: View {
  @Environment(\.colorScheme) private var colorScheme
  let task: PlanTask
  let sectionTitle: String?
  let recordId: UUID
  let isSelecting: Bool
  let isSelected: Bool
  let activate: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      if let sectionTitle {
        Text(sectionTitle).font(DayframeStyle.japaneseBody(relativeTo: .callout))
          .foregroundStyle(.secondary)
      }
      Button(action: activate) {
        Text(task.title).font(DayframeStyle.japaneseBody()).strikethrough(task.isCompleted)
          .foregroundStyle(
            task.isCompleted
              ? AnyShapeStyle(.secondary)
              : AnyShapeStyle(DayframeStyle.ink(in: colorScheme))
          )
      }
      .buttonStyle(.plain)
      .accessibilityLabel(titleAccessibilityLabel)
      if !task.description.isEmpty {
        TaskNoteView(description: task.description, recordId: recordId)
      }
    }
  }

  private var titleAccessibilityLabel: Text {
    isSelecting
      ? Text(
        "\(isSelected ? String(localized: "Deselect task") : String(localized: "Select task")), \(task.title)"
      )
      : Text("\(String(localized: "Open task details")), \(task.title)")
  }
}
