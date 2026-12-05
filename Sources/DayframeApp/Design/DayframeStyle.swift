import SwiftUI

/// Design tokens for the "まんまる手帳" system.
///
/// The timetable rail keeps the app's structure, but everything on it gets
/// rounder, friendlier, and brighter than a study desk: 丸ゴ (round gothic)
/// carries every string, 藍 (indigo) is joined by a warm mandarin for today,
/// and fills are capsules rather than thin lines. The Story export stays in
/// its own serif keepsake world.
enum DayframeStyle {
  static let spacing: Double = 16
  static let margin: Double = 24

  /// 藍 — a brighter indigo accent, but still the one "ink of choice".
  static func accent(in scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.56, green: 0.69, blue: 0.92)  // #8FB0EB
      : Color(red: 0.22, green: 0.42, blue: 0.75)  // #386BBF
  }

  /// 蜜柑 — warm mandarin for the current day's marks, not for small text.
  static func citrus(in scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 1.00, green: 0.66, blue: 0.33)  // #FFA954
      : Color(red: 0.95, green: 0.49, blue: 0.13)  // #F27D21
  }

  static func citrusInk(in scheme: ColorScheme) -> Color {
    scheme == .dark ? citrus(in: scheme) : Color(red: 0.54, green: 0.28, blue: 0.10)
  }

  /// A warmer paper surface reserved for the date and progress.
  static func dayPaper(in scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.15, green: 0.14, blue: 0.12)  // #26241F
      : Color(red: 0.97, green: 0.95, blue: 0.91)  // #F7F2E8
  }

  /// 墨 — a cool soft black, so 藍 and 蜜柑 read as vivid against it.
  static func ink(in scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.93, green: 0.93, blue: 0.96)  // #EDEDF5
      : Color(red: 0.16, green: 0.18, blue: 0.25)  // #292E40
  }

  /// 線 — cool pencil gray for rail strokes, ticks, and quiet dividers.
  static func rail(in scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.28, green: 0.31, blue: 0.40)  // #474F66
      : Color(red: 0.74, green: 0.78, blue: 0.84)  // #BDC7D6
  }

  /// 胡粉 — gofun washi white for the Story export preview frame
  /// (StoryPreview); app backgrounds stay systemDefault so UI tests'
  /// brightness assertions stay near-white/near-black.
  static func gofun(in scheme: ColorScheme) -> Color {
    scheme == .dark
      ? Color(red: 0.08, green: 0.09, blue: 0.11)  // #14161B
      : Color(red: 0.97, green: 0.96, blue: 0.94)  // #F7F5F1
  }

  /// 丸ゴ — round gothic for the whole app; rounded terminals are the pop.
  /// Falls back to Hiragino Sans (W6) on macOS, which lacks Hiragino Maru Gothic.
  static func japaneseBody(relativeTo style: Font.TextStyle = .body) -> Font {
    .custom(Self.maruGoName, size: style == .callout ? 16 : 17, relativeTo: style)
  }

  /// 丸ゴ for headings at display sizes — larger and bolder than body,
  /// instead of switching to a serif face.
  static func japaneseHeading(size: CGFloat, relativeTo style: Font.TextStyle) -> Font {
    .custom(Self.maruGoName, size: size, relativeTo: style).weight(.bold)
  }

  #if os(macOS)
    private static let maruGoName = "HiraginoSans-W6"
  #else
    private static let maruGoName = "HiraMaruProN-W4"
  #endif
}
