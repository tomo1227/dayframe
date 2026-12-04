import DayframeCore
import SwiftUI

struct WorkspaceActions: View {
  @Environment(\.locale) private var locale
  @AppStorage("newPlanTemplate") private var draftTemplate: PlanDraftTemplate = .blank
  let session: EditorSession
  let addSection: () -> Void
  let editSection: (PlanSection) -> Void
  let showRecovery: () -> Void

  var body: some View {
    Button("New section", systemImage: "text.badge.plus", action: addSection)
    Menu("Edit section", systemImage: "pencil") {
      ForEach(session.plan.sections) { section in
        Button(section.title, action: { editSection(section) })
      }
    }
    Menu("Template", systemImage: "doc.on.doc") {
      ForEach(PlanDraftTemplate.allCases) { template in
        Button {
          session.applyTemplate(template.body(locale: locale))
          draftTemplate = template
        } label: {
          if template == draftTemplate {
            Label {
              Text(template.title)
            } icon: {
              Image(systemName: "checkmark")
            }
          } else {
            Text(template.title)
          }
        }
      }
    }
    Button("Recovered drafts", systemImage: "clock.arrow.circlepath", action: showRecovery)
  }
}
