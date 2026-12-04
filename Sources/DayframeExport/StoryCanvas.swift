import DayframeCore
import SwiftUI

public struct StoryCanvas: View {
  public let plan: DailyPlan
  public let page: StoryPage
  public let options: StoryOptions
  public let locale: Locale

  public init(plan: DailyPlan, page: StoryPage, options: StoryOptions, locale: Locale) {
    self.plan = plan
    self.page = page
    self.options = options
    self.locale = locale
  }

  public var body: some View {
    let aspectRatio = options.aspectRatio
    VStack(alignment: .leading, spacing: 0) {
      Text(dateLabel)
        .font(
          .custom(
            options.font.postScriptName,
            fixedSize: options.headingSize(options.template == .editorial ? 32 : 24))
        )
        .lineLimit(2).minimumScaleFactor(0.65)
        .padding(.bottom, 8)
      Rectangle().fill(options.template.accent ?? options.foreground)
        .frame(height: options.template == .editorial ? 2 : 0.5)
        .padding(.bottom, 18)
      VStack(alignment: .leading, spacing: 0) {
        ForEach(page.entries) { entry in StoryRow(entry: entry, options: options) }
      }
      Spacer(minLength: 12)
      if options.showProgress {
        HStack {
          Image(systemName: "checkmark.circle").accessibilityHidden(true)
          Text("\(plan.completedCount) / \(plan.tasks.count)")
        }
        .foregroundStyle(options.template.accent ?? options.foreground)
        .font(.custom("HelveticaNeue", fixedSize: 11)).padding(.bottom, 12)
      }
      Spacer()
      if page.total > 1 {
        Text("\(page.id + 1) / \(page.total)").font(.custom("HelveticaNeue", fixedSize: 9))
      }
    }
    .padding(.horizontal, StoryAspectRatio.horizontalInset)
    .padding(.vertical, aspectRatio.verticalInset)
    .frame(width: aspectRatio.canvasSize.width, height: aspectRatio.canvasSize.height)
    .foregroundStyle(options.foreground)
    .background(options.background)
    .environment(\.colorScheme, options.template == .dark ? .dark : .light)
    .environment(\.dynamicTypeSize, .medium)
  }

  private var dateLabel: String {
    let weekday = plan.date.formatted(.dateTime.weekday(.abbreviated).locale(locale))
    let numericDate = plan.date.formatted(Date.FormatStyle(date: .numeric).locale(locale))
    return "\(numericDate)(\(weekday))"
  }
}
