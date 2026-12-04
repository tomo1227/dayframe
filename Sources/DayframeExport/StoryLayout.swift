import CoreText
import DayframeCore
import Foundation

public enum StoryLayout {
  public static func page(
    for plan: DailyPlan, options: StoryOptions, markdown: String = ""
  ) -> StoryPage {
    let excerpts = MarkdownParser.codeExcerpts(in: markdown)
    func rows(at width: Double) -> [StoryEntry] {
      entries(for: plan, options: options, excerpts: excerpts, textWidth: width)
    }
    let single = layout(options: options, columnCount: 1, entries: rows(at:))
    if single.bodyScale == 1 { return single }
    let twoColumns = layout(options: options, columnCount: 2, entries: rows(at:))
    return twoColumns.bodyScale > single.bodyScale ? twoColumns : single
  }

  private static func layout(
    options: StoryOptions, columnCount: Int, entries: (Double) -> [StoryEntry]
  ) -> StoryPage {
    func columns(at scale: Double) -> [[StoryEntry]] {
      let width = options.aspectRatio.columnWidth(count: columnCount) / scale
      let rows = entries(width - StoryAspectRatio.rowMarkerWidth - StoryAspectRatio.rowSpacing)
      guard columnCount == 2 else { return [rows] }
      guard rows.count > 1 else { return [rows, []] }
      let total = height(of: rows)
      var left = 0.0
      var split = 1
      var shortest = Double.infinity
      for index in 1..<rows.count {
        left += rows[index - 1].height
        let tallest = max(left, total - left)
        if tallest < shortest {
          shortest = tallest
          split = index
        }
      }
      return [Array(rows[..<split]), Array(rows[split...])]
    }

    let availableHeight = options.aspectRatio.rowsHeight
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
  ) -> [StoryEntry] {
    var entries: [StoryEntry] = []
    let sections = Dictionary(uniqueKeysWithValues: plan.sections.map { ($0.id, $0.title) })
    var nextExcerpt = 0
    let titleHeight = options.bodySize(21) + 2
    let descriptionHeight = options.bodySize(15) + 2

    func append(
      id: String, title: String, description: String = "", section: String? = nil,
      time: String? = nil, completed: Bool = false, isCode: Bool = false
    ) {
      let font: StoryFont = isCode ? .mono : options.font
      let titleLines = wrap(
        title, width: textWidth, size: options.bodySize(16), font: font, preserveEmptyLines: isCode)
      let descriptionLines = wrap(
        description, width: textWidth, size: options.bodySize(11), font: font)
      let textHeight =
        Double(titleLines.count) * titleHeight
        + Double(descriptionLines.count) * descriptionHeight
        + (section == nil ? 0 : options.bodySize(18))
        + (descriptionLines.isEmpty ? 0 : 3)
      let markerHeight = isCode ? 0 : options.bodySize(26) + 6
      entries.append(
        StoryEntry(
          id: id, title: titleLines.joined(separator: "\n"),
          description: descriptionLines.joined(separator: "\n"), section: section,
          time: time, isCompleted: completed, isCode: isCode,
          height: max(textHeight, markerHeight) + 8))
    }

    func appendExcerpts(before sourceLine: Int) {
      while nextExcerpt < excerpts.count, excerpts[nextExcerpt].sourceLine < sourceLine {
        let excerpt = excerpts[nextExcerpt]
        append(id: "code-\(excerpt.sourceLine)", title: excerpt.text, isCode: true)
        nextExcerpt += 1
      }
    }

    for task in plan.tasks {
      appendExcerpts(before: task.sourceLine)
      guard options.showCompleted || !task.isCompleted,
        task.sectionId.map(options.includedSections.contains) ?? options.showUnsectioned
      else { continue }
      append(
        id: task.id.uuidString, title: task.title,
        description: TaskAttachment.strippingImages(task.description),
        section: task.sectionId.flatMap { sections[$0] }, time: task.scheduledTime,
        completed: task.isCompleted)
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
