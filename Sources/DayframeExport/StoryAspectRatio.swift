import Foundation

public enum StoryAspectRatio: String, CaseIterable, Identifiable, Sendable {
  case portrait = "9:16"
  case portraitTall = "9:19.5"
  case portraitWide = "10:16"
  case threeFour = "3:4"
  case post = "4:5"

  public var id: Self { self }

  public var canvasSize: CGSize {
    switch self {
    case .portrait: CGSize(width: 360, height: 640)
    case .portraitTall: CGSize(width: 360, height: 780)
    case .portraitWide: CGSize(width: 360, height: 576)
    case .threeFour: CGSize(width: 360, height: 480)
    case .post: CGSize(width: 360, height: 450)
    }
  }

  static let horizontalInset = 24.0
  static let rowMarkerWidth = 36.0
  static let rowSpacing = 12.0
  static let columnSpacing = 16.0

  var verticalInset: Double {
    switch self {
    case .portrait, .portraitTall: 36
    case .portraitWide: 32
    case .threeFour, .post: 28
    }
  }

  func columnWidth(count: Int) -> Double {
    (canvasSize.width - 2 * Self.horizontalInset - Double(count - 1) * Self.columnSpacing)
      / Double(count)
  }
}
