import DayframeCore
import DayframeExport
import SwiftUI

struct StoryFullscreenPreview: View {
  let plan: DailyPlan
  let page: StoryPage
  let options: StoryOptions
  let close: () -> Void

  var body: some View {
    GeometryReader { geometry in
      StoryPreview(plan: plan, page: page, options: options, sizeLimit: geometry.size)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .safeAreaInset(edge: .top, spacing: 0) {
      Button("Close preview", systemImage: "xmark", action: close)
        .labelStyle(.iconOnly)
        .buttonStyle(.bordered)
        .keyboardShortcut(.cancelAction)
        .accessibilityIdentifier("close-story-preview")
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
    .background(.black, ignoresSafeAreaEdges: .all)
    .preferredColorScheme(.dark)
  }
}
