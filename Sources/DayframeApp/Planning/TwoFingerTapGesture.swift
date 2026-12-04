#if os(iOS)
  import SwiftUI
  import UIKit

  struct TwoFingerTapGesture: UIGestureRecognizerRepresentable {
    let action: () -> Void

    func makeUIGestureRecognizer(context: Context) -> UITapGestureRecognizer {
      let recognizer = UITapGestureRecognizer()
      recognizer.numberOfTouchesRequired = 2
      return recognizer
    }

    func handleUIGestureRecognizerAction(
      _ recognizer: UITapGestureRecognizer, context: Context
    ) {
      guard recognizer.state == .ended else { return }
      action()
    }
  }
#endif
