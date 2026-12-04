import DayframeCore
import SwiftUI

struct WorkspaceActions: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.locale) private var locale
  @AppStorage("newPlanTemplate") private var draftTemplate: PlanDraftTemplate = .blank
  let session: EditorSession
  let addSection: () -> Void
  let editSection: (PlanSection) -> Void
  @State private var sectionAction: SectionAction?

  private enum SectionAction {
    case add
    case edit(PlanSection)
  }

  var body: some View {
    VStack(alignment: .leading, spacing: DayframeStyle.spacing) {
      Button("New section", systemImage: "text.badge.plus", action: { openSection(.add) })
      Menu("Edit section", systemImage: "pencil") {
        ForEach(session.plan.sections) { section in
          Button(section.title, action: { openSection(.edit(section)) })
        }
      }
      Menu("Template", systemImage: "doc.on.doc") {
        ForEach(PlanDraftTemplate.allCases) { template in
          Button(action: { applyTemplate(template) }) {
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
    }
    .padding(DayframeStyle.margin)
    .presentationCompactAdaptation(.popover)
    .onDisappear(perform: presentSectionEditor)
  }

  private func openSection(_ action: SectionAction) {
    sectionAction = action
    dismiss()
  }

  private func presentSectionEditor() {
    switch sectionAction {
    case .add: addSection()
    case .edit(let section): editSection(section)
    case nil: break
    }
  }

  private func applyTemplate(_ template: PlanDraftTemplate) {
    dismiss()
    session.applyTemplate(template.body(locale: locale))
    draftTemplate = template
  }
}
