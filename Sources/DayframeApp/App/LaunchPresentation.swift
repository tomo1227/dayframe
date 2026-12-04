import SwiftUI

struct LaunchPresentation: View {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.colorScheme) private var colorScheme
  @Binding var launchFinished: Bool
  @State private var drawingComplete = false
  @State private var fading = false
  let runtime: ApplicationRuntime

  init(runtime: ApplicationRuntime, launchFinished: Binding<Bool>) {
    self.runtime = runtime
    self._launchFinished = launchFinished
  }

  private var showingLaunch: Bool {
    !launchFinished && !reduceMotion
  }

  var body: some View {
    StartupView(runtime: runtime)
      .allowsHitTesting(!showingLaunch)
      .accessibilityHidden(showingLaunch)
      .overlay {
        if showingLaunch {
          ZStack {
            launchBackground.ignoresSafeArea()
            Text(verbatim: "Dayframe")
              .font(DayframeStyle.japaneseHeading(size: 32, relativeTo: .largeTitle))
              .foregroundStyle(DayframeStyle.ink(in: colorScheme))
              .overlay(alignment: .bottom) {
                LaunchTimeline()
                  .trim(from: 0, to: drawingComplete ? 1 : 0)
                  .stroke(
                    DayframeStyle.accent(in: colorScheme),
                    style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
                  )
                  .frame(width: 56, height: 36)
                  .offset(y: 58)
              }
          }
          .opacity(fading ? 0 : 1)
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("Dayframe")
          .accessibilityIdentifier("launch-overlay")
        }
      }
      .task { await playLaunch() }
      .onChange(of: reduceMotion) {
        if reduceMotion { launchFinished = true }
      }
  }

  private var launchBackground: Color {
    #if os(iOS)
      Color("LaunchBackground")
    #else
      colorScheme == .dark
        ? Color(red: 23 / 255, green: 26 / 255, blue: 32 / 255)
        : Color(red: 248 / 255, green: 246 / 255, blue: 242 / 255)
    #endif
  }

  private func playLaunch() async {
    guard !launchFinished else { return }
    guard !reduceMotion else {
      launchFinished = true
      return
    }

    withAnimation(.easeInOut(duration: 0.8)) {
      drawingComplete = true
    }
    do {
      try await Task.sleep(for: .seconds(1))
    } catch {
      return
    }
    guard !launchFinished else { return }
    withAnimation(.easeOut(duration: 0.3)) {
      fading = true
    } completion: {
      launchFinished = true
    }
  }
}
