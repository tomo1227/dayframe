import Foundation
import SwiftData
import Testing

@testable import DayframeCore

@MainActor
struct StorageTests {
  @Test func draftTemplateIsUsedOnlyForUnsavedDates() throws {
    let container = try ModelContainer(
      for: DayRecord.self,
      configurations: ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    let context = ModelContext(container)
    let repository = DayRepository(context: context)
    let date = Date.now
    let record = try repository.day(for: date, draftBody: "## Work\n")
    #expect(record.markdown == "# \(record.dayKey)\n\n## Work\n")
    #expect(try context.fetchCount(FetchDescriptor<DayRecord>()) == 0)
    let edited = record.markdown + "- Task"
    try repository.save(record, markdown: edited, plan: MarkdownParser.parse(edited, date: date))
    #expect(try repository.day(for: date, draftBody: "## Evening\n").markdown == edited)
  }

  @Test func editingStripsTheDateHeadingWithoutChangingTheStoredSource() {
    let record = DayRecord(date: .now)
    #expect(record.markdownForEditing.isEmpty)
    #expect(record.markdown.isEmpty)

    let body = "## Work\n- Task\n\n```\n# Example\n```\n"
    record.markdown = body
    #expect(record.markdownForEditing == body)
    #expect(record.markdown == body)

    record.markdown = "# \(record.dayKey)\n\n" + body
    #expect(record.markdownForEditing == body)
    #expect(record.markdown == "# \(record.dayKey)\n\n" + body)
  }

  @Test func openingEmptyDayDoesNotSaveUntilItHasContent() throws {
    let schema = Schema([DayRecord.self])
    let container = try ModelContainer(
      for: schema,
      configurations: ModelConfiguration(
        schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    let context = ModelContext(container)
    let repository = DayRepository(context: context)
    let date = Date.now
    let record = try repository.day(for: date)
    let allDays = FetchDescriptor<DayRecord>()

    #expect(try context.fetchCount(allDays) == 0)
    let template = record.markdown
    for source in [template, " \n\t"] {
      let plan = MarkdownParser.parse(source, date: date, dayId: record.id)
      #expect(try !repository.save(record, markdown: source, plan: plan))
      #expect(try context.fetchCount(allDays) == 0)
    }

    let source = template + "Notes for today\n"
    let plan = MarkdownParser.parse(source, date: date, dayId: record.id)
    #expect(try repository.save(record, markdown: source, plan: plan))
    #expect(try context.fetchCount(allDays) == 1)
    #expect(try repository.day(for: date).id == record.id)
    #expect(record.hasPlanContent)
    try repository.save(record, markdown: template, plan: plan)
    #expect(!record.hasPlanContent)
  }

  @Test func duplicateDaysAreArchivedBeforeRemoval() throws {
    let schema = Schema([DayRecord.self])
    let container = try ModelContainer(
      for: schema,
      configurations: ModelConfiguration(
        schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    let context = ModelContext(container)
    let olderMarkdown = "# Today\n- Older task"
    let older = DayRecord(date: .now, markdown: olderMarkdown)
    let newer = DayRecord(date: .now, markdown: "# Today\n- Newer task")
    let empty = DayRecord(date: newer.displayDate(), markdown: "# \(newer.dayKey)\n\n")
    older.updatedAt = .distantPast
    empty.updatedAt = .distantFuture
    context.insert(older)
    context.insert(newer)
    context.insert(empty)
    try context.save()
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let repository = DayRepository(context: context, recoveryDirectory: folder)
    #expect(try repository.day(for: .now).id == newer.id)
    #expect(try context.fetchCount(FetchDescriptor<DayRecord>()) == 1)
    let drafts = try RecoveryArchive.drafts(directory: folder)
    #expect(
      try drafts.contains { try String(contentsOf: $0.url, encoding: .utf8) == olderMarkdown })
  }

  @Test func deletingADayArchivesItBeforeRemoval() throws {
    let schema = Schema([DayRecord.self])
    let container = try ModelContainer(
      for: schema,
      configurations: ModelConfiguration(
        schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    let context = ModelContext(container)
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
    defer { try? FileManager.default.removeItem(at: folder) }
    let repository = DayRepository(context: context, recoveryDirectory: folder)
    let date = Date.now
    #expect(try !repository.delete(DayRecord(date: date)))

    let record = try repository.day(for: date, draftBody: "## Work\n")
    let edited = record.markdown + "- Task"
    try repository.save(record, markdown: edited, plan: MarkdownParser.parse(edited, date: date))
    #expect(try repository.delete(record))
    #expect(try context.fetchCount(FetchDescriptor<DayRecord>()) == 0)
    let drafts = try RecoveryArchive.drafts(directory: folder)
    #expect(
      try drafts.contains { try String(contentsOf: $0.url, encoding: .utf8) == edited })

    let empty = DayRecord(date: date, markdown: "# \(record.dayKey)\n\n")
    context.insert(empty)
    try context.save()
    #expect(try repository.delete(empty))
    #expect(try context.fetchCount(FetchDescriptor<DayRecord>()) == 0)
    #expect(try RecoveryArchive.drafts(directory: folder).count == 1)
  }

  @Test func movingADayOntoAnotherDayCannotOverwriteIt() throws {
    let schema = Schema([DayRecord.self])
    let container = try ModelContainer(
      for: schema,
      configurations: ModelConfiguration(
        schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    let repository = DayRepository(context: ModelContext(container))
    let today = try repository.day(for: .now)
    let tomorrowDate = try #require(Calendar.current.date(byAdding: .day, value: 1, to: .now))
    let tomorrow = try repository.day(for: tomorrowDate)
    try repository.save(
      tomorrow, markdown: "- Keep this task",
      plan: MarkdownParser.parse("- Keep this task", date: tomorrowDate, dayId: tomorrow.id))
    try repository.save(
      today, markdown: "- Move me",
      plan: MarkdownParser.parse("- Move me", date: .now, dayId: today.id))
    var moved = today.plan
    moved.date = tomorrowDate
    let original = today.markdown
    #expect(throws: DayConflictError.self) {
      try repository.save(today, markdown: today.markdownForEditing, plan: moved)
    }
    #expect(today.markdown == "# \(today.dayKey)\n\n- Move me")
    #expect(tomorrow.markdown == "# \(tomorrow.dayKey)\n\n- Keep this task")
  }
  @Test func civilDateSurvivesTimeZoneChange() throws {
    var tokyo = Calendar(identifier: .gregorian)
    tokyo.timeZone = try #require(TimeZone(identifier: "Asia/Tokyo"))
    var losAngeles = Calendar(identifier: .gregorian)
    losAngeles.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
    let date = try #require(tokyo.date(from: DateComponents(year: 2026, month: 1, day: 3)))
    let record = DayRecord(date: date, calendar: tokyo)
    #expect(record.dayKey == "2026-01-03")
    #expect(
      DayRecord.key(for: record.displayDate(calendar: losAngeles), calendar: losAngeles)
        == "2026-01-03")
  }
  @Test func localStoreSurvivesReopening() throws {
    let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let url = directory.appending(path: "dayframe.store")
    let date = Date.now
    let source = "# \(DayRecord.key(for: date))\n## Work\n- [x] Ship Dayframe\n"
    var identity: UUID?
    do {
      let storage = try StorageBootstrap.open(at: url)
      let repository = DayRepository(context: ModelContext(storage.container))
      let record = try repository.day(for: date)
      let plan = MarkdownParser.parse(source, date: date, dayId: record.id)
      identity = plan.tasks.first?.id
      try repository.save(record, markdown: source, plan: plan)
      #expect(try repository.day(for: date).id == record.id)
    }
    let reopened = try StorageBootstrap.open(at: url)
    let record = try DayRepository(context: ModelContext(reopened.container)).day(for: date)
    #expect(record.markdown == "# \(record.dayKey)\n\n## Work\n- [x] Ship Dayframe\n")
    #expect(record.plan.tasks.first?.id == identity)
    #expect(record.plan.tasks.first?.isCompleted == true)
  }

  @Test func headingLevelOneIsParsedAsSection() {
    let source = "# Custom\n- Task\n"
    let plan = MarkdownParser.parse(source, date: .now)
    #expect(plan.sections.map(\.title) == ["Custom"])
    #expect(plan.tasks.count == 1)
    #expect(plan.tasks[0].sectionId == plan.sections[0].id)
  }

  @Test func dateHeadingIsNotASection() {
    let source = "# \(DayRecord.key(for: .now))\n## Work\n- Task\n"
    let plan = MarkdownParser.parse(source, date: .now)
    #expect(plan.sections.map(\.title) == ["Work"])
  }

  @Test func storingMarkdownPromotesHeadingLevelOneToSection() {
    let dayKey = DayRecord.key(for: .now)
    let source = "# Custom\n- Task\n\n```\n# Not A Heading\n```\n"
    #expect(
      DayRecord.storingMarkdown(source, dayKey: dayKey)
        == "# \(dayKey)\n\n## Custom\n- Task\n\n```\n# Not A Heading\n```\n")
  }
}
