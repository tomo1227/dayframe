import SwiftUI

@main
struct DayframeApp: App {
  @State private var runtime = ApplicationRuntime()
  @State private var launchFinished = false

  var body: some Scene {
    WindowGroup {
      LaunchPresentation(runtime: runtime, launchFinished: $launchFinished)
    }
    .defaultSize(width: 1120, height: 800)
  }
}
