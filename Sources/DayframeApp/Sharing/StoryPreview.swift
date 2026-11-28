import DayframeCore
import DayframeExport
import SwiftUI

struct StoryPreview: View {
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.locale) private var locale
  let plan: DailyPlan
  let pages: [StoryPage]
  let options: StoryOptions
  @Binding var selectedPage: Int

  var body: some View {
    let canvasSize = options.aspectRatio.canvasSize
    let scale = min(252 / canvasSize.width, 448 / canvasSize.height)
    let previewWidth = canvasSize.width * scale
    let previewHeight = canvasSize.height * scale
    VStack(spacing: 16) {
      if pages.indices.contains(selectedPage) {
        StoryCanvas(plan: plan, page: pages[selectedPage], options: options, locale: locale)
          .scaleEffect(scale, anchor: .topLeading)
          .frame(width: previewWidth, height: previewHeight, alignment: .topLeading)
          .background(
            // 額縁の下敷き — a paper-colored mat behind the framed keepsake.
            DayframeStyle.gofun(in: colorScheme)
              .shadow(.drop(color: .black.opacity(0.18), radius: 18, y: 8))
          )
          .accessibilityLabel("Story preview")
      } else {
        ProgressView().frame(width: previewWidth, height: previewHeight)
      }
      if pages.count > 1 {
        Picker("Page", selection: $selectedPage) {
          ForEach(pages) { page in Text("\(page.id + 1) / \(page.total)").tag(page.id) }
        }
      }
    }
  }
}
