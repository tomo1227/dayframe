import DayframeCore
import DayframeExport
import SwiftUI

struct StoryPreview: View {
  @Environment(\.colorScheme) private var colorScheme
  @Environment(\.locale) private var locale
  let plan: DailyPlan
  let page: StoryPage?
  let options: StoryOptions
  var sizeLimit = CGSize(width: 252, height: 448)

  var body: some View {
    let canvasSize = options.aspectRatio.canvasSize
    let scale = min(sizeLimit.width / canvasSize.width, sizeLimit.height / canvasSize.height)
    let previewWidth = canvasSize.width * scale
    let previewHeight = canvasSize.height * scale
    if let page {
      StoryCanvas(plan: plan, page: page, options: options, locale: locale)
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
  }
}
