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
      let width = aspectRatio.columnWidth(count: page.columns.count)
      HStack(alignment: .top, spacing: StoryAspectRatio.columnSpacing) {
        ForEach(page.columns.indices, id: \.self) { index in
          let column = page.columns[index]
          VStack(alignment: .leading, spacing: 0) {
            ForEach(column) { entry in
              StoryRow(entry: entry, options: options, columnWidth: width / page.bodyScale)
            }
          }
          .fixedSize()
          .scaleEffect(page.bodyScale, anchor: .topLeading)
          .frame(
            width: width, height: column.reduce(0) { $0 + $1.height } * page.bodyScale,
            alignment: .topLeading)
        }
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
      Spacer(minLength: 0)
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
