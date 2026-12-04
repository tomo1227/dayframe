import Foundation

public enum MarkdownEditing {
  public static let taskNotePrefix = "@note "
  public static let taskLinkPrefix = "@link "

  public static func checklist(_ text: String, following prefix: String) -> String {
    var fenced = prefix.split(whereSeparator: \.isNewline).reduce(false) { open, line in
      if case .fence = MarkdownLine.read(String(line)) { return !open }
      return open
    }
    return text.components(separatedBy: "\n").map { line in
      let kind = MarkdownLine.read(line)
      if case .fence = kind {
        fenced.toggle()
        return line
      }
      if fenced { return line }
      switch kind {
      case .heading, .section, .link, .description: return line
      default: break
      }
      let indent = line.prefix(while: \.isWhitespace)
      var body = line.dropFirst(indent.count)
      if body.isEmpty { return text.contains("\n") ? line : "\(indent)- [ ] " }
      if body.hasPrefix("- ") || body.hasPrefix("+ ") || body.hasPrefix("* ") {
        body = body.dropFirst(2)
      }
      if body == "[ ]" || body.lowercased() == "[x]" || body.hasPrefix("[ ] ")
        || body.lowercased().hasPrefix("[x] ")
      {
        return line
      }
      return "\(indent)- [ ] \(body)"
    }.joined(separator: "\n")
  }

  public static func taskLine(title: String, time: String, completed: Bool) -> String {
    let prefix = time.isEmpty ? "" : "\(time) "
    return
      "- [\(completed ? "x" : " ")] \(prefix)\(title.trimmingCharacters(in: .whitespacesAndNewlines))"
  }

  public static func replacingTask(
    _ task: PlanTask, title: String, time: String,
    description: String, links: [String]? = nil, in markdown: String
  ) -> String {
    var lines = markdown.components(separatedBy: "\n")
    guard
      let replacement = taskReplacement(
        task, title: title, time: time, description: description, links: links ?? task.links,
        lines: lines)
    else { return markdown }
    lines.replaceSubrange(replacement.range, with: replacement.block)
    return lines.joined(separator: "\n")
  }

  public static func replacingTask(
    _ task: PlanTask, title: String, time: String, description: String, links: [String]? = nil,
    section: PlanSection?, plan: DailyPlan, in markdown: String
  ) -> String {
    let lines = markdown.components(separatedBy: "\n")
    guard
      let replacement = taskReplacement(
        task, title: title, time: time, description: description, links: links ?? task.links,
        lines: lines)
    else { return markdown }
    guard task.sectionId != section?.id else {
      var lines = lines
      lines.replaceSubrange(replacement.range, with: replacement.block)
      return lines.joined(separator: "\n")
    }

    let nextSection = plan.sections.first { $0.sourceLine > (section?.sourceLine ?? -1) }
    let insertion = nextSection?.sourceLine ?? lines.count
    return inserting(replacement.block, at: insertion, removing: replacement.range, in: markdown)
  }

  public static func deletingTask(_ task: PlanTask, in markdown: String) -> String {
    deletingTasks([task], in: markdown)
  }

  /// Removes the task blocks in reverse source-line order so the ranges of
  /// the remaining tasks stay valid until they are removed.
  public static func deletingTasks(_ tasks: [PlanTask], in markdown: String) -> String {
    var lines = markdown.components(separatedBy: "\n")
    for task in tasks.sorted(by: { $0.sourceLine > $1.sourceLine }) {
      guard let range = block(for: task, lines: lines) else { continue }
      lines.removeSubrange(range)
    }
    return lines.joined(separator: "\n")
  }

  /// Moves a task's block so it sits before the destination task's block,
  /// or to the end of its sibling group when the destination is nil.
  public static func movingTask(
    _ task: PlanTask, to destination: PlanTask?, plan: DailyPlan, in markdown: String
  ) -> String {
    if let destination, destination.id == task.id { return markdown }
    let lines = markdown.components(separatedBy: "\n")
    guard let range = block(for: task, lines: lines) else { return markdown }
    let blockLines = Array(lines[range])
    let insertion: Int
    if let destination {
      guard let destinationBlock = block(for: destination, lines: lines) else { return markdown }
      insertion = destinationBlock.lowerBound
    } else {
      let siblings = plan.tasks.filter { $0.sectionId == task.sectionId }
      guard let last = siblings.last, let lastBlock = block(for: last, lines: lines) else {
        return markdown
      }
      insertion = lastBlock.upperBound
    }
    return inserting(blockLines, at: insertion, removing: range, in: markdown)
  }

  public static func movingTask(
    _ task: PlanTask, to destination: PlanTask, afterDestination: Bool = false,
    scheduledTime: String?, plan: DailyPlan, in markdown: String
  ) -> String {
    guard
      scheduledTime.map({ !$0.isEmpty && validTime($0) }) ?? true,
      plan.tasks.contains(where: { $0.id == task.id }),
      plan.tasks.contains(where: { $0.id == destination.id })
    else { return markdown }
    var lines = markdown.components(separatedBy: "\n")
    guard let range = block(for: task, lines: lines),
      let header = taskHeader(lines[range.lowerBound], task: task, scheduledTime: scheduledTime)
    else { return markdown }
    var blockLines = Array(lines[range])
    blockLines[0] = header

    guard destination.id != task.id else {
      lines.replaceSubrange(range, with: blockLines)
      return lines.joined(separator: "\n")
    }
    guard let destinationBlock = block(for: destination, lines: lines) else { return markdown }
    let insertion =
      afterDestination ? destinationBlock.upperBound : destinationBlock.lowerBound
    return inserting(blockLines, at: insertion, removing: range, in: markdown)
  }

  /// Replaces task blocks in their existing slots, keeping each slot's scheduled time.
  public static func reorderingTasks(
    _ order: [UUID], plan: DailyPlan, in markdown: String
  ) -> (markdown: String, plan: DailyPlan)? {
    let taskIDs = Set(plan.tasks.map(\.id))
    guard order.count == plan.tasks.count, taskIDs.count == order.count, Set(order) == taskIDs
    else { return nil }
    let tasksByID = Dictionary(uniqueKeysWithValues: plan.tasks.map { ($0.id, $0) })
    let lines = markdown.components(separatedBy: "\n")
    var reorderedLines: [String] = []
    reorderedLines.reserveCapacity(lines.count)
    var previous = plan
    var cursor = 0
    for (index, slot) in plan.tasks.enumerated() {
      guard var task = tasksByID[order[index]],
        let slotBlock = block(for: slot, lines: lines), slotBlock.lowerBound >= cursor,
        let taskBlock = block(for: task, lines: lines),
        case .task(let title, let time, let completed) = MarkdownLine.read(lines[task.sourceLine]),
        title == task.title, time == task.scheduledTime, completed == task.isCompleted,
        (time == nil) == (slot.scheduledTime == nil)
      else { return nil }
      var header = lines[task.sourceLine]
      if let time, let slotTime = slot.scheduledTime, time != slotTime {
        guard let timeRange = header.range(of: time) else { return nil }
        header.replaceSubrange(timeRange, with: slotTime)
      }
      reorderedLines.append(contentsOf: lines[cursor..<slotBlock.lowerBound])
      reorderedLines.append(header)
      reorderedLines.append(contentsOf: lines[taskBlock.dropFirst()])
      cursor = slotBlock.upperBound

      // Match against the destination order and section so duplicate titles keep their IDs.
      task.sectionId = slot.sectionId
      previous.tasks[index] = task
    }
    reorderedLines.append(contentsOf: lines[cursor...])
    let reorderedMarkdown = reorderedLines.joined(separator: "\n")
    let reorderedPlan = MarkdownParser.parse(reorderedMarkdown, date: plan.date, previous: previous)
    return (reorderedMarkdown, reorderedPlan)
  }

  private static func taskHeader(_ header: String, task: PlanTask, scheduledTime: String?)
    -> String?
  {
    guard case .task(let title, let currentTime, let completed) = MarkdownLine.read(header),
      title == task.title, currentTime == task.scheduledTime, completed == task.isCompleted,
      let titleRange = header.range(of: task.title, options: .backwards)
    else { return nil }
    var result = header
    if let currentTime {
      guard
        let timeRange = result.range(
          of: currentTime, range: result.startIndex..<titleRange.lowerBound)
      else { return nil }
      if let scheduledTime {
        result.replaceSubrange(timeRange, with: scheduledTime)
      } else {
        result.removeSubrange(timeRange.lowerBound..<titleRange.lowerBound)
      }
    } else if let scheduledTime {
      result.insert(contentsOf: "\(scheduledTime) ", at: titleRange.lowerBound)
    }
    return result
  }

  public static func addingTask(
    title: String, time: String, description: String,
    section: PlanSection?, plan: DailyPlan, in markdown: String
  ) -> String {
    var lines = markdown.components(separatedBy: "\n")
    let nextSection = plan.sections.first { $0.sourceLine > (section?.sourceLine ?? -1) }
    let insertion = nextSection?.sourceLine ?? lines.count
    var newLines = [taskLine(title: title, time: time, completed: false)]
    if !description.isEmpty {
      newLines += description.components(separatedBy: "\n").map { "  \($0)" }
    }
    lines.insert(contentsOf: newLines, at: insertion)
    return lines.joined(separator: "\n")
  }

  /// Removes `removing` from `lines`, then inserts `blockLines` before
  /// `insertion`, keeping the insertion index valid when it sits after the
  /// removed range.
  private static func inserting(
    _ blockLines: [String], at insertion: Int, removing: Range<Int>, in markdown: String
  ) -> String {
    var lines = markdown.components(separatedBy: "\n")
    lines.removeSubrange(removing)
    let index = insertion > removing.lowerBound ? insertion - removing.count : insertion
    lines.insert(contentsOf: blockLines, at: index)
    return lines.joined(separator: "\n")
  }

  private static func taskReplacement(
    _ task: PlanTask, title: String, time: String, description: String, links: [String],
    lines: [String]
  ) -> (range: Range<Int>, block: [String])? {
    guard let range = block(for: task, lines: lines) else { return nil }
    var replacement = [taskLine(title: title, time: time, completed: task.isCompleted)]
    if !description.isEmpty {
      let usesTaskNotes = lines[range].dropFirst().contains { MarkdownLine.taskNote(in: $0) != nil }
      let prefix = usesTaskNotes ? taskNotePrefix : "  "
      replacement += description.components(separatedBy: "\n").map { prefix + $0 }
    }
    replacement += links.filter { !$0.isEmpty }.map { taskLinkPrefix + $0 }
    return (range, replacement)
  }

  public static func renamingSection(_ section: PlanSection, title: String, in markdown: String)
    -> String
  {
    var lines = markdown.components(separatedBy: "\n")
    guard lines.indices.contains(section.sourceLine) else { return markdown }
    lines[section.sourceLine] = "## \(title.trimmingCharacters(in: .whitespacesAndNewlines))"
    return lines.joined(separator: "\n")
  }

  public static func validTime(_ value: String) -> Bool {
    value.isEmpty
      || value.range(of: #"^(?:[01]\d|2[0-3]):[0-5]\d$"#, options: .regularExpression) != nil
  }

  private static func block(for task: PlanTask, lines: [String]) -> Range<Int>? {
    guard lines.indices.contains(task.sourceLine) else { return nil }
    var end = task.sourceLine + 1
    while lines.indices.contains(end) {
      switch MarkdownLine.read(lines[end]) {
      case .description, .link:
        break
      default:
        return task.sourceLine..<end
      }
      end += 1
    }
    return task.sourceLine..<end
  }
}
