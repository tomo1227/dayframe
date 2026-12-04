import DayframeCore
import SwiftUI

struct WorkspaceLayout: View {
  @Binding var mode: EditorMode
  let session: EditorSession
  let edit: (PlanTask) -> Void
  let openDetail: (PlanTask) -> Void

  init(
    session: EditorSession, mode: Binding<EditorMode>, edit: @escaping (PlanTask) -> Void,
    openDetail: @escaping (PlanTask) -> Void
  ) {
    self.session = session
    _mode = mode
    self.edit = edit
    self.openDetail = openDetail
  }

  var body: some View {
    #if os(macOS)
      ViewThatFits(in: .horizontal) {
        HSplitView {
          MarkdownEditor(session: session).frame(minWidth: 280, idealWidth: 420)
          PlanTimeline(session: session, edit: edit, openDetail: openDetail).frame(minWidth: 360)
        }
        CompactWorkspace(session: session, mode: $mode, edit: edit, openDetail: openDetail)
      }
    #else
      AdaptiveWorkspace(session: session, mode: $mode, edit: edit, openDetail: openDetail)
    #endif
  }
}
