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
        .font(.custom(options.font.postScriptName, fixedSize: options.dateHeadingSize))
        .lineLimit(1).minimumScaleFactor(0.65)
        .frame(height: options.dateHeadingHeight)
        .padding(.bottom, StoryOptions.dateBottomSpacing)
      Rectangle().fill(options.template.accent ?? options.foreground)
        .frame(height: options.dividerHeight)
        .padding(.bottom, StoryOptions.dividerBottomSpacing)
      let width = aspectRatio.columnWidth(count: page.columns.count)
      HStack(alignment: .top, spacing: StoryAspectRatio.columnSpacing) {
        ForEach(page.columns.indices, id: \.self) { index in
          let column = page.columns[index]
          VStack(alignment: .leading, spacing: 0) {
            ForEach(column) { entry in
              if let section = entry.section {
                Text(verbatim: "【\(section)】")
                  .font(
                    .custom(options.font.postScriptName, fixedSize: options.bodySize(13))
                      .weight(.semibold)
                  )
                  .foregroundStyle(options.template.accent ?? options.foreground)
                  .lineLimit(1)
                  .minimumScaleFactor(0.65)
                  .frame(
                    width: width / page.bodyScale, height: options.sectionHeadingHeight,
                    alignment: .topLeading
                  )
                  .accessibilityLabel(Text(verbatim: section))
                  .accessibilityAddTraits(.isHeader)
              }
              StoryRow(
                entry: entry, options: options, columnWidth: width / page.bodyScale,
                columnCount: page.columns.count)
            }
          }
          .fixedSize()
          .scaleEffect(page.bodyScale, anchor: .topLeading)
          .frame(
            width: width, height: column.reduce(0) { $0 + $1.height } * page.bodyScale,
            alignment: .topLeading)
        }
      }
      if options.showProgress {
        HStack {
          Image(systemName: "checkmark.circle").accessibilityHidden(true)
          Text("\(plan.completedCount) / \(plan.tasks.count)")
        }
        .foregroundStyle(options.template.accent ?? options.foreground)
        .font(.custom("HelveticaNeue", fixedSize: options.bodySize(11)))
        .frame(height: options.progressHeight)
        .padding(.top, StoryOptions.progressTopSpacing)
      }
      Spacer(minLength: 0)
    }
    .padding(.horizontal, StoryAspectRatio.horizontalInset)
    .padding(.vertical, aspectRatio.verticalInset)
    .frame(width: aspectRatio.canvasSize.width, height: aspectRatio.canvasSize.height)
    .foregroundStyle(options.foreground)
    .background(options.background)
    .environment(\.locale, locale)
    .environment(\.colorScheme, options.template == .dark ? .dark : .light)
    .environment(\.dynamicTypeSize, .medium)
  }

  private var dateLabel: String {
    let weekday = plan.date.formatted(.dateTime.weekday(.abbreviated).locale(locale))
    let numericDate = plan.date.formatted(Date.FormatStyle(date: .numeric).locale(locale))
    return "\(numericDate)(\(weekday))"
  }
}
