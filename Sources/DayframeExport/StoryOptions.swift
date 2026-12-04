import Foundation
import SwiftUI

public struct StoryOptions: Equatable {
  public var template: StoryTemplate = .editorial
  public var aspectRatio: StoryAspectRatio = .portrait
  public var background: Color = .white
  public var foreground: Color = Color(red: 0.12, green: 0.12, blue: 0.12)
  public var font: StoryFont = .serif
  public var showCompleted: Bool = true
  public var showProgress: Bool = true
  public var includedSections: Set<UUID> = []
  public var showUnsectioned: Bool = true
  public var textScale = Self.defaultScale
  public var dateScale = Self.defaultScale

  public static let defaultScale = 0.75
  public static let textScaleRange = 0.50...1.75
  public static let dateScaleRange = 0.50...1.50

  var sectionHeadingHeight: Double { bodySize(24) }

  var dateHeadingSize: Double { headingSize(template == .editorial ? 32 : 24) }
  var dateHeadingHeight: Double { (dateHeadingSize * 1.35).rounded(.up) }
  var dividerHeight: Double { template == .editorial ? 2 : 0.5 }
  static let dateBottomSpacing = 6.0
  static let dividerBottomSpacing = 12.0
  var reminderGroupHeadingHeight: Double { bodySize(24) }
  var reminderGroupHeadingBottomSpacing: Double { bodySize(8) }
  static let progressTopSpacing = 8.0
  var progressHeight: Double { (bodySize(11) * 1.45).rounded(.up) }

  var rowsHeight: Double {
    let header =
      dateHeadingHeight + Self.dateBottomSpacing + dividerHeight + Self.dividerBottomSpacing
    let footer = showProgress ? Self.progressTopSpacing + progressHeight : 0
    return aspectRatio.canvasSize.height - 2 * aspectRatio.verticalInset - header - footer
  }

  func bodySize(_ size: Double) -> Double {
    size * min(max(textScale, Self.textScaleRange.lowerBound), Self.textScaleRange.upperBound)
  }

  func headingSize(_ size: Double) -> Double {
    size * min(max(dateScale, Self.dateScaleRange.lowerBound), Self.dateScaleRange.upperBound)
  }

  public init() {}
  public mutating func apply(_ template: StoryTemplate) {
    self.template = template
    background = template.background
    foreground = template.foreground
    font = template == .minimal || template == .ocean ? .sans : .serif
  }
}
