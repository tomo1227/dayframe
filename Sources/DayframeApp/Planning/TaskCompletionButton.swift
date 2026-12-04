import DayframeCore
import SwiftUI

/// The completion tick: an unfilled circle that fills with 藍 and pops white
/// when the task is done. One round, solid stamp instead of a thin outline.
struct TaskCompletionButton: View {
  let task: PlanTask
  let session: EditorSession

  var body: some View {
    Button(action: toggle) {
      ZStack {
        Circle()
          .strokeBorder(
            task.isCompleted
              ? DayframeStyle.accent(in: scheme) : DayframeStyle.rail(in: scheme),
            lineWidth: 2
          )
          .opacity(task.isCompleted ? 0 : 1)
        Circle()
          .fill(DayframeStyle.accent(in: scheme))
          .opacity(task.isCompleted ? 1 : 0)
        Image(systemName: "checkmark")
          .font(.system(size: 13, weight: .bold))
          .foregroundStyle(Color.white)
          .opacity(task.isCompleted ? 1 : 0)
      }
      .frame(width: 24, height: 24)
      .padding(14)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(
      Text(
        "\(task.title), \(task.isCompleted ? String(localized: "Completed") : String(localized: "Incomplete"))"
      )
    )
    .accessibilityIdentifier("task-completion-\(task.title)")
  }

  @Environment(\.colorScheme) private var scheme
  private func toggle() { session.toggle(task) }
}
