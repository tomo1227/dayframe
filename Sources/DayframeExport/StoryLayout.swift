import CoreText
import DayframeCore
import Foundation

public enum StoryLayout {
  public static func page(
    for plan: DailyPlan, options: StoryOptions, markdown: String = ""
  ) -> StoryPage {
    let excerpts = MarkdownParser.codeExcerpts(in: markdown)
    func rows(at width: Double) -> [(entry: StoryEntry, section: PlanSection?)] {
      entries(for: plan, options: options, excerpts: excerpts, textWidth: width)
    }
    let single = layout(options: options, columnCount: 1, entries: rows(at:))
    if single.bodyScale == 1 { return single }
    let twoColumns = layout(options: options, columnCount: 2, entries: rows(at:))
    return twoColumns.bodyScale > single.bodyScale ? twoColumns : single
  }

  private static func layout(
    options: StoryOptions, columnCount: Int,
    entries: (Double) -> [(entry: StoryEntry, section: PlanSection?)]
  ) -> StoryPage {
    let headingHeight = options.sectionHeadingHeight
    func columns(at scale: Double) -> [[StoryEntry]] {
      let width = options.aspectRatio.columnWidth(count: columnCount) / scale
      let rows = entries(width - StoryAspectRatio.rowMarkerWidth - StoryAspectRatio.rowSpacing)
      var previousSection: UUID?
      var sectionRows: [StoryEntry] = []
      for (var entry, section) in rows {
        if !entry.isCode {
          if let section, section.id != previousSection {
            entry.section = section.title
            entry.height += headingHeight
          }
          previousSection = section?.id
        }
        sectionRows.append(entry)
      }
      guard columnCount == 2 else { return [sectionRows] }
      guard rows.count > 1 else { return [sectionRows, []] }
      let total = height(of: sectionRows)
      var left = 0.0
      var split = 1
      var nextTask = 1
      var repeatedHeadingIndex: Int?
      var shortest = Double.infinity
      for index in 1..<rows.count {
        left += sectionRows[index - 1].height
        nextTask = max(index, nextTask)
        while nextTask < rows.count, rows[nextTask].entry.isCode { nextTask += 1 }
        let repeatsHeading =
          nextTask < rows.count
          && rows[nextTask].section != nil
          && sectionRows[nextTask].section == nil
        let tallest = max(left, total - left + (repeatsHeading ? headingHeight : 0))
        if tallest < shortest {
          shortest = tallest
          split = index
          repeatedHeadingIndex = repeatsHeading ? nextTask : nil
        }
      }
      if let index = repeatedHeadingIndex {
        sectionRows[index].section = rows[index].section?.title
        sectionRows[index].height += headingHeight
      }
      return [Array(sectionRows[..<split]), Array(sectionRows[split...])]
    }

    let availableHeight = options.rowsHeight
    let fullSize = columns(at: 1)
    let tallest = fullSize.map(height(of:)).max() ?? 0
    if tallest <= availableHeight { return StoryPage(columns: fullSize, bodyScale: 1) }

    // At the lower bound even the original wrapping fits. Rewrap into the
    // wider logical space as we search for the largest usable text size.
    var lower = availableHeight / tallest
    var upper = 1.0
    var fitted = columns(at: lower)
    for _ in 0..<8 {
      let scale = (lower + upper) / 2
      let candidate = columns(at: scale)
      if candidate.map(height(of:)).allSatisfy({ $0 * scale <= availableHeight }) {
        lower = scale
        fitted = candidate
      } else {
        upper = scale
      }
    }
    return StoryPage(columns: fitted, bodyScale: lower)
  }

  private static func height(of column: [StoryEntry]) -> Double {
    column.reduce(0) { $0 + $1.height }
  }

  private static func entries(
    for plan: DailyPlan, options: StoryOptions,
    excerpts: [(sourceLine: Int, text: String)], textWidth: Double
  ) -> [(entry: StoryEntry, section: PlanSection?)] {
    var entries: [(StoryEntry, PlanSection?)] = []
    let sections = Dictionary(uniqueKeysWithValues: plan.sections.map { ($0.id, $0) })
    var nextExcerpt = 0
    let titleHeight = options.bodySize(21) + 2
    let descriptionHeight = options.bodySize(15) + 2

    func append(
      id: String, title: String, description: String = "", section: PlanSection? = nil,
      time: String? = nil, completed: Bool = false, isCode: Bool = false,
      isReminder: Bool = false, startsReminderGroup: Bool = false
    ) {
      let font: StoryFont = isCode ? .mono : options.font
      let titleLines = wrap(
        title, width: textWidth, size: options.bodySize(16), font: font, preserveEmptyLines: isCode)
      let descriptionLines = wrap(
        description, width: textWidth, size: options.bodySize(11), font: font)
      let textHeight =
        Double(titleLines.count) * titleHeight
        + Double(descriptionLines.count) * descriptionHeight
        + (descriptionLines.isEmpty ? 0 : 3)
      let markerHeight = isCode ? 0 : options.bodySize(26) + 6
      let groupHeadingHeight =
        startsReminderGroup
        ? options.reminderGroupHeadingHeight + options.reminderGroupHeadingBottomSpacing
        : 0
      entries.append(
        (
          StoryEntry(
            id: id, title: titleLines.joined(separator: "\n"),
            description: descriptionLines.joined(separator: "\n"), section: nil,
            time: time, isReminder: isReminder, startsReminderGroup: startsReminderGroup,
            isCompleted: completed, isCode: isCode,
            height: max(textHeight, markerHeight) + 8 + groupHeadingHeight), section
        ))
    }

    func appendExcerpts(before sourceLine: Int) {
      while nextExcerpt < excerpts.count, excerpts[nextExcerpt].sourceLine < sourceLine {
        let excerpt = excerpts[nextExcerpt]
        append(id: "code-\(excerpt.sourceLine)", title: excerpt.text, isCode: true)
        nextExcerpt += 1
      }
    }

    func isVisible(_ task: PlanTask) -> Bool {
      (options.showCompleted || !task.isCompleted)
        && (task.sectionId.map(options.includedSections.contains) ?? options.showUnsectioned)
    }

    let orderedTasks =
      plan.tasks.filter { $0.scheduledTime != nil }
      + plan.tasks.filter { $0.scheduledTime == nil }
    let hasVisibleScheduledTasks = orderedTasks.contains {
      $0.scheduledTime != nil && isVisible($0)
    }
    var startedReminderGroup = false
    for task in orderedTasks {
      appendExcerpts(before: task.sourceLine)
      guard isVisible(task) else { continue }
      let isReminder = task.scheduledTime == nil && hasVisibleScheduledTasks
      let startsReminderGroup = isReminder && !startedReminderGroup
      append(
        id: task.id.uuidString, title: task.title,
        description: TaskAttachment.strippingImages(task.description),
        section: task.sectionId.flatMap { sections[$0] }, time: task.scheduledTime,
        completed: task.isCompleted, isReminder: isReminder,
        startsReminderGroup: startsReminderGroup)
      if task.scheduledTime == nil { startedReminderGroup = true }
    }
    appendExcerpts(before: .max)
    return entries
  }

  private static func wrap(
    _ text: String, width: Double, size: Double, font: StoryFont, preserveEmptyLines: Bool = false
  ) -> [String] {
    guard !text.isEmpty else { return [] }
    var result: [String] = []
    let attributes: [NSAttributedString.Key: Any] = [
      NSAttributedString.Key(kCTFontAttributeName as String): CTFontCreateWithName(
        font.postScriptName as CFString, size, nil)
    ]
    for paragraph in text.components(separatedBy: "\n") {
      if paragraph.isEmpty && preserveEmptyLines {
        result.append("")
        continue
      }
      let attributed = NSAttributedString(string: paragraph, attributes: attributes)
      let typesetter = CTTypesetterCreateWithAttributedString(attributed)
      let source = paragraph as NSString
      var position = 0
      while position < source.length {
        let suggested = CTTypesetterSuggestLineBreak(typesetter, position, width)
        let count =
          suggested > 0 ? suggested : source.rangeOfComposedCharacterSequence(at: position).length
        result.append(source.substring(with: NSRange(location: position, length: count)))
        position += count
      }
    }
    return result
  }
}
