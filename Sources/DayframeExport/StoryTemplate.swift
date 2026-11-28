import SwiftUI

public enum StoryTemplate: String, CaseIterable, Identifiable, Sendable {
  case minimal = "Minimal"
  case editorial = "Editorial"
  case dark = "Dark"
  case paper = "Paper"
  case ocean = "Ocean"
  public var id: Self { self }

  /// 額縁 — the printed keepsake carries the app's own palette:
  /// 胡粉 (gofun) grounds, 墨 (ink) letterforms, 藍 (indigo) accents.
  public var background: Color {
    switch self {
    case .minimal, .editorial: Color(red: 0.97, green: 0.96, blue: 0.94)  // 胡粉 paper
    case .dark: Color(red: 0.08, green: 0.09, blue: 0.11)  // 藍掛かった墨 night
    case .paper: Color(red: 0.96, green: 0.93, blue: 0.87)
    case .ocean: Color(red: 0.89, green: 0.96, blue: 0.98)
    }
  }
  public var foreground: Color {
    switch self {
    case .minimal, .editorial: Color(red: 0.13, green: 0.12, blue: 0.11)  // 墨
    case .dark: Color(red: 0.91, green: 0.89, blue: 0.86)  // 生成り
    case .paper: Color(red: 0.25, green: 0.17, blue: 0.10)
    case .ocean: Color(red: 0.08, green: 0.22, blue: 0.31)
    }
  }
  /// A quiet accent for ticks and progress marks; nil keeps the template neutral.
  public var accent: Color? {
    switch self {
    case .minimal: nil
    case .editorial: Color(red: 0.17, green: 0.30, blue: 0.49)  // 藍
    case .dark: Color(red: 0.49, green: 0.61, blue: 0.79)
    case .paper, .ocean: nil
    }
  }
}
