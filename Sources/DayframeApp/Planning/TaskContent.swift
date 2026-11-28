import DayframeCore
import SwiftUI

struct TaskContent: View {
  @Environment(\.colorScheme) private var colorScheme
  let task: PlanTask
  let sectionTitle: String?
  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      if let sectionTitle {
        Text(sectionTitle).font(DayframeStyle.japaneseBody(relativeTo: .callout))
          .foregroundStyle(.secondary)
      }
      Text(task.title).font(DayframeStyle.japaneseBody()).strikethrough(task.isCompleted)
        .foregroundStyle(
          task.isCompleted
            ? AnyShapeStyle(.secondary)
            : AnyShapeStyle(DayframeStyle.ink(in: colorScheme))
        )
      if !task.description.isEmpty {
        Text(task.description).font(DayframeStyle.japaneseBody(relativeTo: .callout))
          .foregroundStyle(.secondary)
      }
    }
  }
}
