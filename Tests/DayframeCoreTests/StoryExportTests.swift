import CoreText
import DayframeExport
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

@testable import DayframeCore
@testable import DayframeExport

struct StoryExportTests {
  @Test(arguments: [StoryFont.sans, .serif])
  func japaneseExportFontsProvideKanaAndKanji(font: StoryFont) {
    let face = CTFontCreateWithName(font.postScriptName as CFString, 17, nil)
    #expect(CTFontCopyPostScriptName(face) as String == font.postScriptName)
    let sample = Array("ひらがなカタカナ漢字".utf16)
    var glyphs = [CGGlyph](repeating: 0, count: sample.count)
    let hasGlyphs = CTFontGetGlyphsForCharacters(face, sample, &glyphs, sample.count)
    #expect(hasGlyphs)
    #expect(glyphs.allSatisfy { $0 != 0 })
  }

  @Test func codeFencesAndInlineBackticksAppearInExportOrder() {
    let markdown =
      "- Run `swift test`\n  Check `status`\n```swift\n  let n = 1\n```\nUse `n`\n- Done"
    let plan = MarkdownParser.parse(markdown, date: .now)
    let page = StoryLayout.page(for: plan, options: StoryOptions(), markdown: markdown)
    let entries = page.columns.flatMap { $0 }
    let titles = ["Run `swift test`", "```swift\n  let n = 1\n```", "Use `n`", "Done"]
    #expect(entries.map(\.title) == titles)
    #expect(entries.first?.description == "Check `status`")
    #expect(entries.filter(\.isCode).count == 2)
    #expect(page.columns.count == 1)
    #expect(page.bodyScale == 1)
  }

  @Test func remindersAppearAfterScheduledTasksInExport() {
    let markdown = """
      - Reminder first
      - 09:00 Morning
      - Another reminder
      - 10:00 Afternoon
      """
    let plan = MarkdownParser.parse(markdown, date: .now)
    let page = StoryLayout.page(for: plan, options: StoryOptions())
    let entries = page.columns.flatMap { $0 }
    let titles = entries.filter { !$0.isCode }.map(\.title)
    let reminders = entries.filter { !$0.isCode && $0.time == nil }

    #expect(titles == ["Morning", "Afternoon", "Reminder first", "Another reminder"])
    #expect(reminders.first?.startsReminderGroup == true)
    #expect(reminders.allSatisfy { $0.isReminder })
    #expect(reminders.dropFirst().allSatisfy { !$0.startsReminderGroup })

    var options = StoryOptions()
    options.showCompleted = false
    let completedPlan = MarkdownParser.parse("- [x] 09:00 Done\n- Reminder", date: .now)
    let reminderOnly = StoryLayout.page(for: completedPlan, options: options)
    let reminderOnlyEntries = reminderOnly.columns.flatMap { $0 }
    #expect(reminderOnlyEntries.allSatisfy { !$0.isReminder && !$0.startsReminderGroup })
  }

  @Test func largerTextFitsWithoutLosingTasksOrCode() {
    let code = "```\n" + (0..<40).map { "line \($0)" }.joined(separator: "\n") + "\n```"
    let markdown = (0..<25).map { "- Task \($0)" }.joined(separator: "\n") + "\n" + code
    let plan = MarkdownParser.parse(markdown, date: .now)
    var options = StoryOptions()
    let normal = StoryLayout.page(for: plan, options: options, markdown: markdown)
    options.textScale = StoryOptions.textScaleRange.upperBound
    let larger = StoryLayout.page(for: plan, options: options, markdown: markdown)
    let entries = larger.columns.flatMap { $0 }
    #expect(larger.bodyScale < normal.bodyScale)
    expectFits(larger, options: options)
    #expect(entries.filter { !$0.isCode }.map(\.title) == plan.tasks.map(\.title))
    #expect(entries.filter(\.isCode).map(\.title).joined(separator: "\n") == code)
  }

  @Test func sectionHeadingsAppearOnlyBeforeTheFirstVisibleTaskInEachSection() throws {
    let markdown = """
      - Inbox
      ## Work
      - [x] Hidden
      - First
      `example`
      - Second
      ## Work
      - Third
      """
    let plan = MarkdownParser.parse(markdown, date: .now)
    var options = StoryOptions()
    options.includedSections = Set(plan.sections.map(\.id))
    options.showCompleted = false
    let page = StoryLayout.page(for: plan, options: options, markdown: markdown)
    let entries = try #require(page.columns.first)
    #expect(page.columns.count == 1)
    #expect(entries.map(\.title) == ["Inbox", "First", "`example`", "Second", "Third"])
    #expect(entries.map(\.section) == [nil, "Work", nil, nil, "Work"])
  }

  @MainActor @Test func longPlansExportBothColumnsInOnePNG() throws {
    let markdown =
      "## Work\n"
      + (0..<60).map { "- [ ] 09:00 Task \($0)\n  A thoughtful description" }.joined(
        separator: "\n")
      + "\n- Reminder"
    let plan = MarkdownParser.parse(markdown, date: .now)
    var options = StoryOptions()
    options.includedSections = Set(plan.sections.map(\.id))
    let page = StoryLayout.page(for: plan, options: options)
    #expect(page.columns.count == 2)
    #expect(page.columns.flatMap { $0 }.map(\.title) == plan.tasks.map(\.title))
    let reminder = try #require(page.columns.flatMap { $0 }.first { $0.isReminder })
    #expect(reminder.startsReminderGroup)
    for column in page.columns {
      #expect(column.first?.section == "Work")
      #expect(column.compactMap(\.section) == ["Work"])
    }
    expectFits(page, options: options)

    let url = try StoryRenderer.export(
      plan: plan, page: page, options: options, locale: Locale(identifier: "en"))
    let directory = url.deletingLastPathComponent()
    defer { try? FileManager.default.removeItem(at: directory) }
    #expect(try FileManager.default.contentsOfDirectory(atPath: directory.path) == ["Dayframe.png"])
    let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    #expect(image.width == 1080 && image.height == 1920)
    let context = try #require(
      CGContext(
        data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
        bytesPerRow: image.width, space: CGColorSpaceCreateDeviceGray(),
        bitmapInfo: CGImageAlphaInfo.none.rawValue))
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    let pixels = try #require(context.data).assumingMemoryBound(to: UInt8.self)
    for range in [130..<510, 570..<950] {
      #expect(
        (450..<950).contains { y in
          range.contains { x in pixels[y * context.bytesPerRow + x] < 128 }
        })
    }
  }

  @Test(arguments: StoryAspectRatio.allCases)
  func longEntriesFitEachAspectRatio(ratio: StoryAspectRatio) throws {
    let title = String(repeating: "Long title ", count: 80) + "end"
    let description = String(repeating: "Long description ", count: 100) + "end"
    let code = "```\n" + (0..<36).map { "line \($0)" }.joined(separator: "\n") + "\n```"
    let markdown = "## Work\n- \(title)\n  \(description)\n\(code)"
    let plan = MarkdownParser.parse(markdown, date: .now)
    let task = try #require(plan.tasks.first)
    var options = StoryOptions()
    options.aspectRatio = ratio
    options.textScale = StoryOptions.textScaleRange.upperBound
    options.includedSections = Set(plan.sections.map(\.id))
    let page = StoryLayout.page(for: plan, options: options, markdown: markdown)
    let entries = page.columns.flatMap { $0 }
    let taskEntries = entries.filter { !$0.isCode }

    #expect(page.bodyScale < 1)
    expectFits(page, options: options)
    #expect(
      taskEntries.map(\.title).joined().replacingOccurrences(of: "\n", with: "") == task.title)
    #expect(
      taskEntries.map(\.description).joined().replacingOccurrences(of: "\n", with: "")
        == task.description)
    #expect(entries.filter(\.isCode).map(\.title).joined(separator: "\n") == code)
  }

  @MainActor
  @Test(arguments: StoryAspectRatio.allCases)
  func aspectRatiosProduceExactPNGDimensions(ratio: StoryAspectRatio) throws {
    let plan = MarkdownParser.parse("- 09:00 Task\n- Reminder", date: .now)
    var options = StoryOptions()
    options.aspectRatio = ratio
    let page = StoryLayout.page(for: plan, options: options)
    #expect(page.columns.count == 1)
    let data = try StoryRenderer.png(
      plan: plan, page: page, options: options, locale: Locale(identifier: "en"))
    let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    switch ratio {
    case .portrait:
      #expect(image.width == 1080 && image.height == 1920)
    case .portraitTall:
      #expect(image.width == 1080 && image.height == 2340)
    case .portraitWide:
      #expect(image.width == 1080 && image.height == 1728)
    case .threeFour:
      #expect(image.width == 1080 && image.height == 1440)
    case .post:
      #expect(image.width == 1080 && image.height == 1350)
    }
  }

  @MainActor
  @Test(arguments: StoryAspectRatio.allCases)
  func photoExportConvertsPNGToHEICWithoutResizing(ratio: StoryAspectRatio) async throws {
    let plan = MarkdownParser.parse("- Task", date: .now)
    var options = StoryOptions()
    options.aspectRatio = ratio
    let page = StoryLayout.page(for: plan, options: options)
    let url = try StoryRenderer.export(
      plan: plan, page: page, options: options, locale: Locale(identifier: "en"))
    defer { try? FileManager.default.removeItem(at: url.deletingLastPathComponent()) }
    let heic = try await StoryRenderer.heic(fromPNG: url)
    let source = try #require(CGImageSourceCreateWithData(heic as CFData, nil))
    #expect(CGImageSourceGetType(source) == UTType.heic.identifier as CFString)
    #expect(CGImageSourceGetCount(source) == 1)
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    let pngSource = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
    let pngImage = try #require(CGImageSourceCreateImageAtIndex(pngSource, 0, nil))
    #expect(image.width == pngImage.width && image.height == pngImage.height)
  }

  @MainActor
  @Test(arguments: StoryAspectRatio.allCases)
  func sharedHEICUsesPhotoEncodingWithoutResizing(ratio: StoryAspectRatio) async throws {
    let plan = MarkdownParser.parse("- Task", date: .now)
    var options = StoryOptions()
    options.aspectRatio = ratio
    let page = StoryLayout.page(for: plan, options: options)
    let pngURL = try StoryRenderer.export(
      plan: plan, page: page, options: options, locale: Locale(identifier: "en"))
    defer { try? FileManager.default.removeItem(at: pngURL.deletingLastPathComponent()) }

    let heicURL = try await StoryRenderer.exportHEIC(fromPNG: pngURL)
    #expect(heicURL.lastPathComponent == "Dayframe.heic")
    let source = try #require(CGImageSourceCreateWithURL(heicURL as CFURL, nil))
    #expect(CGImageSourceGetType(source) == UTType.heic.identifier as CFString)
    #expect(CGImageSourceGetCount(source) == 1)
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    let pngSource = try #require(CGImageSourceCreateWithURL(pngURL as CFURL, nil))
    let pngImage = try #require(CGImageSourceCreateImageAtIndex(pngSource, 0, nil))
    #expect(image.width == pngImage.width && image.height == pngImage.height)
  }

  @Test func photoExportRejectsInvalidPNG() async throws {
    let url = URL.temporaryDirectory.appending(path: "\(UUID()).png")
    try Data().write(to: url)
    defer { try? FileManager.default.removeItem(at: url) }
    await #expect(throws: CocoaError(.fileReadCorruptFile)) {
      try await StoryRenderer.heic(fromPNG: url)
    }
    await #expect(throws: CocoaError(.fileReadCorruptFile)) {
      try await StoryRenderer.exportHEIC(fromPNG: url)
    }
    let heicURL = url.deletingPathExtension().appendingPathExtension("heic")
    #expect(!FileManager.default.fileExists(atPath: heicURL.path))
  }

  @MainActor
  @Test(arguments: [
    StoryOptions.dateScaleRange.lowerBound, StoryOptions.defaultScale,
    StoryOptions.dateScaleRange.upperBound,
  ])
  func portraitExportUsesCompactMarginsAndHeading(scale: Double) throws {
    let date = Date(timeIntervalSince1970: 1_789_992_000)
    let plan = MarkdownParser.parse("- Task", date: date)
    var options = StoryOptions()
    options.dateScale = scale
    let page = StoryLayout.page(for: plan, options: options)
    let data = try StoryRenderer.png(
      plan: plan, page: page, options: options, locale: Locale(identifier: "en"))
    let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
    let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    let context = try #require(
      CGContext(
        data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
        bytesPerRow: image.width, space: CGColorSpaceCreateDeviceGray(),
        bitmapInfo: CGImageAlphaInfo.none.rawValue))
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    let pixels = try #require(context.data).assumingMemoryBound(to: UInt8.self)
    let dividerY = try #require(
      (0..<image.height).first { y in
        (120..<960).allSatisfy { pixels[y * context.bytesPerRow + $0] < 128 }
      })
    let headingBottom = try #require(
      (0..<dividerY).last { y in
        (120..<960).contains { pixels[y * context.bytesPerRow + $0] < 128 }
      })
    let dividerStart = try #require(
      (0..<image.width).first { pixels[dividerY * context.bytesPerRow + $0] < 128 })
    #expect((60...85).contains(dividerStart))
    #expect(dividerY < 340)
    #expect(dividerY - headingBottom <= 65)
  }

  @Test func postFitsTwelveTasksAtFullSizeWithProgressHidden() {
    let markdown = (1...12).map { "- Task \($0)" }.joined(separator: "\n")
    let plan = MarkdownParser.parse(markdown, date: .now)
    var options = StoryOptions()
    options.aspectRatio = .post
    options.showProgress = false
    let page = StoryLayout.page(for: plan, options: options)
    #expect(page.bodyScale == 1)
    #expect(page.columns.flatMap { $0 }.map(\.title) == plan.tasks.map(\.title))
    expectFits(page, options: options)
  }

  @MainActor @Test func templatesProduceFullResolutionPNG() throws {
    let plan = MarkdownParser.parse(
      "# 2026-11-26\n## Morning\n- [x] 07:00 Morning routine\n  Start your day\n## Work\n- [ ] 09:00 Review pull requests\n- [ ] 10:00 Team meeting\n## Evening\n- [ ] 18:00 Bouldering\n- Reminder",
      date: .now)
    for template in StoryTemplate.allCases {
      var options = StoryOptions()
      options.apply(template)
      options.dateScale = StoryOptions.dateScaleRange.upperBound
      options.textScale = StoryOptions.textScaleRange.upperBound
      options.includedSections = Set(plan.sections.map(\.id))
      let page = StoryLayout.page(for: plan, options: options)
      #expect(page.columns.flatMap { $0 }.contains { $0.startsReminderGroup })
      let data = try StoryRenderer.png(
        plan: plan, page: page, options: options, locale: Locale(identifier: "en"))
      let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
      let image = try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
      #expect(image.width == 1080)
      #expect(image.height == 1920)
      #expect(data.count > 20_000)
      try data.write(
        to: URL.temporaryDirectory.appending(path: "dayframe-\(template.rawValue).png"))
    }
  }

  private func expectFits(_ page: StoryPage, options: StoryOptions) {
    #expect(page.bodyScale > 0 && page.bodyScale <= 1)
    for column in page.columns {
      #expect(column.reduce(0) { $0 + $1.height } * page.bodyScale <= options.rowsHeight + 0.001)
    }
  }
}
