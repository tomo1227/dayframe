import DayframeExport
import SwiftUI

/// Design tokens for the "一日を額縁に収める" system.
///
/// The app is the writing desk: quiet, functional. The Story export is the
/// framed keepsake. Structure comes from time itself — a vertical timetable
/// rail — so the palette stays near-monochrome (ink on paper) with a single
/// 藍 (indigo) accent.
enum DayframeStyle {
  static let spacing: Double = 16
  static let margin: Double = 24

  /// 藍 — indigo accent, replacing the previous green.
  static func accent(in scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.49, green: 0.61, blue: 0.79)  // #7E9BC9
      : Color(red: 0.17, green: 0.30, blue: 0.49)  // #2B4C7E
  }

  /// 墨 — warm near-black ink for text; a soft warm gray for faded states.
  static func ink(in scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.91, green: 0.89, blue: 0.86)  // #E8E4DC
      : Color(red: 0.13, green: 0.11, blue: 0.10)  // #201D1A
  }

  /// 線 — washi-warm gray for rail strokes, ticks, and quiet dividers.
  static func rail(in scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.23, green: 0.25, blue: 0.29)  // #3A3F4A
      : Color(red: 0.78, green: 0.76, blue: 0.72)  // #C7C2B8
  }

  /// 胡粉 — gofun washi white. Reserved for the export art (StoryTemplate);
  /// app backgrounds stay systemDefault so screenshots stay near-white.
  static func gofun(in scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.08, green: 0.09, blue: 0.11)  // #14161B
      : Color(red: 0.97, green: 0.96, blue: 0.94)  // #F7F5F1
  }

  static func japaneseBody(relativeTo style: Font.TextStyle = .body) -> Font {
    .custom(StoryFont.sans.postScriptName, size: style == .callout ? 16 : 17, relativeTo: style)
  }

  static func japaneseHeading(size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
    .custom(StoryFont.serif.postScriptName, size: size, relativeTo: style)
  }
}
