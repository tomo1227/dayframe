import SwiftUI

struct StoryRow: View {
  let entry: StoryEntry
  let options: StoryOptions
  let columnWidth: Double
  let columnCount: Int

  private var showsReminderRail: Bool {
    columnCount > 1 && entry.isReminder
  }
  private var rowHeight: Double {
    entry.height - (entry.section == nil ? 0 : options.sectionHeadingHeight)
  }
  private var groupHeadingHeight: Double {
    entry.startsReminderGroup
      ? options.reminderGroupHeadingHeight + options.reminderGroupHeadingBottomSpacing
      : 0
  }
  private var taskHeight: Double { rowHeight - groupHeadingHeight }
  private var taskWidth: Double {
    columnWidth - (showsReminderRail ? 8 : 0)
  }
  private var accent: Color { options.template.accent ?? options.foreground }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      if entry.startsReminderGroup {
        reminderGroupHeading
      }
      HStack(alignment: .top, spacing: 0) {
        if showsReminderRail {
          Capsule()
            .fill(accent.opacity(0.65))
            .frame(width: 2, height: taskHeight)
            .padding(.trailing, 6)
        }
        taskRow.frame(width: taskWidth, alignment: .leading)
      }
    }
    .frame(
      width: columnWidth, height: rowHeight,
      alignment: .topLeading
    )
    .foregroundStyle(options.foreground)
  }

  @ViewBuilder private var reminderGroupHeading: some View {
    if columnCount == 1 {
      HStack(spacing: 7) {
        Image(systemName: "bell")
          .font(.system(size: options.bodySize(10), weight: .semibold))
        Text("Remind")
          .font(
            .custom(StoryFont.sans.postScriptName, fixedSize: options.bodySize(10)).weight(
              .semibold))
      }
      .foregroundStyle(accent)
      .padding(.horizontal, 10)
      .frame(height: options.reminderGroupHeadingHeight)
      .background(accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.bottom, options.reminderGroupHeadingBottomSpacing)
    } else {
      HStack(spacing: 5) {
        Circle().fill(accent).frame(width: 4, height: 4)
        Text("Remind")
          .font(
            .custom(StoryFont.sans.postScriptName, fixedSize: options.bodySize(9)).weight(.semibold)
          )
      }
      .foregroundStyle(accent)
      .frame(height: options.reminderGroupHeadingHeight, alignment: .leading)
      .padding(.bottom, options.reminderGroupHeadingBottomSpacing)
    }
  }

  private var taskRow: some View {
    HStack(alignment: .top, spacing: StoryAspectRatio.rowSpacing) {
      VStack(alignment: .leading, spacing: 6) {
        if !entry.isCode {
          Text(entry.time ?? "—")
            .font(.custom("Menlo-Regular", fixedSize: options.bodySize(10)))
            .foregroundStyle(accent)
            .minimumScaleFactor(0.65)
            .lineLimit(1)
          Image(systemName: entry.isCompleted ? "checkmark.circle.fill" : "circle")
            .font(.system(size: options.bodySize(10)))
            .foregroundStyle(entry.isCompleted ? accent : options.foreground)
            .accessibilityHidden(true)
        }
      }
      .frame(width: StoryAspectRatio.rowMarkerWidth, alignment: .leading)
      VStack(alignment: .leading, spacing: 0) {
        if !entry.title.isEmpty {
          Text(verbatim: entry.title)
            .font(
              .custom(
                (entry.isCode ? StoryFont.mono : options.font).postScriptName,
                fixedSize: options.bodySize(16))
            )
            .lineSpacing(2).strikethrough(entry.isCompleted)
        }
        if !entry.description.isEmpty {
          Text(verbatim: entry.description)
            .font(.custom(options.font.postScriptName, fixedSize: options.bodySize(11)))
            .lineSpacing(2).padding(.top, 3)
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      .frame(
        width: taskWidth - StoryAspectRatio.rowMarkerWidth - StoryAspectRatio.rowSpacing,
        alignment: .leading)
    }
  }
}
