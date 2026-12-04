import DayframeCore
import SwiftUI

struct CompactWorkspace: View {
  let session: EditorSession
  @Binding var mode: EditorMode
  let edit: (PlanTask) -> Void
  let openDetail: (PlanTask) -> Void

  var body: some View {
    content
      #if os(iOS)
        .gesture(TwoFingerTapGesture(action: toggleMode))
      #endif
      .safeAreaBar(edge: .bottom) {
        Picker("View", selection: $mode) {
          Text("Plan").tag(EditorMode.plan)
          Text("Markdown").tag(EditorMode.markdown)
        }
        .pickerStyle(.segmented)
        .padding(.horizontal, DayframeStyle.spacing)
        .padding(.vertical, 8)
        // On iOS the keyboard accessory bar occupies the same edge as this
        // bar while the Markdown editor has focus, so the picker yields.
        .opacity(session.isEditing ? 0 : 1)
        .accessibilityHidden(session.isEditing)
      }
  }

  @ContentBuilder private var content: some View {
    if mode == .plan {
      PlanTimeline(session: session, edit: edit, openDetail: openDetail)
    } else {
      MarkdownEditor(session: session)
    }
  }

  private func toggleMode() {
    mode = mode == .plan ? .markdown : .plan
  }
}
