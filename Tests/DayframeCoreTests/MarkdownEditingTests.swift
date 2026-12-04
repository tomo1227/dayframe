import Foundation
import Testing

@testable import DayframeCore

struct MarkdownEditingTests {
  @Test func checklistConvertsPlainTextAndBulletsWithoutChangingCheckedItemsOrCode() {
    let text = "## Work\nFirst\n* Second\n- [x] Finished\n\n```\n- Sample\n```\nThird"
    let expected =
      "## Work\n- [ ] First\n- [ ] Second\n- [x] Finished\n\n```\n- Sample\n```\n- [ ] Third"
    #expect(MarkdownEditing.checklist(text, following: "") == expected)
    #expect(MarkdownEditing.checklist("- Sample", following: "```swift\n") == "- Sample")
    #expect(MarkdownEditing.checklist("", following: "# 2026-11-27\n\n") == "- [ ] ")
  }

  @Test func identityLookupEditsTheCurrentSourceLine() throws {
    let original = MarkdownParser.parse("## Work\n- First\n- Second", date: .now)
    let changed = "# Today\n\n## Work\n- Inserted\n- First\n- Second"
    let current = MarkdownParser.parse(changed, date: .now, previous: original)
    let task = try #require(current.tasks.first { $0.id == original.tasks[0].id })
    let edited = MarkdownEditing.replacingTask(
      task, title: "Edited first", time: "", description: "", in: changed)
    #expect(edited.contains("- Inserted\n- [ ] Edited first\n- Second"))
  }

  let source =
    "# Today\n## Work\n- [ ] 09:00 First\n  Notes\n- [x] Second\n\n> Keep\n## Evening\n- Dinner\n"

  @Test func editDeleteAndReorderPreserveOtherContent() {
    let plan = MarkdownParser.parse(source, date: .now)
    let first = plan.tasks[0]
    let edited = MarkdownEditing.replacingTask(
      first, title: "Changed", time: "10:00",
      description: "New notes", in: source)
    #expect(edited.contains("- [ ] 10:00 Changed\n  New notes"))
    #expect(edited.contains("> Keep"))
    let deleted = MarkdownEditing.deletingTask(first, in: source)
    #expect(!deleted.contains("Notes"))
    #expect(deleted.contains("- [x] Second"))
    let movedToEnd = MarkdownEditing.movingTask(first, to: nil, plan: plan, in: source)
    #expect(movedToEnd.contains("- [x] Second\n- [ ] 09:00 First\n  Notes"))
    #expect(movedToEnd.contains("> Keep\n## Evening"))
    let second = plan.tasks[1]
    let movedBeforeFirst = MarkdownEditing.movingTask(second, to: first, plan: plan, in: source)
    #expect(movedBeforeFirst.contains("- [x] Second\n- [ ] 09:00 First\n  Notes"))
    #expect(movedBeforeFirst.contains("> Keep\n## Evening"))
  }

  @Test func deletingMultipleTasksRemovesEachBlockOnce() {
    let plan = MarkdownParser.parse(source, date: .now)
    let deleted = MarkdownEditing.deletingTasks([plan.tasks[0], plan.tasks[1]], in: source)
    #expect(!deleted.contains("First"))
    #expect(!deleted.contains("Second"))
    #expect(deleted.contains("> Keep"))
    #expect(deleted.contains("- Dinner"))
  }

  @Test func timedReorderKeepsTimeSlotsAndMovesWholeTaskBlocks() throws {
    let source = """
      ## Morning
      * [X] 09:00 First
      @note @image photo.png
      - Anytime

      > Keep here
      ## Afternoon
      + 13:15 Second
      - [ ] 16:30 Third
        Bring notes
      """
    let plan = MarkdownParser.parse(source, date: .now)
    let order = [plan.tasks[2].id, plan.tasks[1].id, plan.tasks[0].id, plan.tasks[3].id]
    let reordered = try #require(MarkdownEditing.reorderingTasks(order, plan: plan, in: source))
    #expect(
      reordered.markdown == """
        ## Morning
        + 09:00 Second
        - Anytime

        > Keep here
        ## Afternoon
        * [X] 13:15 First
        @note @image photo.png
        - [ ] 16:30 Third
          Bring notes
        """)
    #expect(reordered.plan.tasks.map(\.id) == order)
  }

  @Test func reorderingMatchingTitlesKeepsIdentitiesAndEachDestinationTime() throws {
    let source = "- 09:00 Call\n  First contact\n- 12:00 Lunch\n- 15:00 Call\n@note Second contact"
    let plan = MarkdownParser.parse(source, date: .now)
    let order = [plan.tasks[1].id, plan.tasks[2].id, plan.tasks[0].id]
    let reordered = try #require(MarkdownEditing.reorderingTasks(order, plan: plan, in: source))
    #expect(reordered.plan.tasks.map(\.id) == order)
    #expect(reordered.plan.tasks.map(\.scheduledTime) == ["09:00", "12:00", "15:00"])
    #expect(reordered.plan.tasks.map(\.description) == ["", "Second contact", "First contact"])
  }

  @Test func untimedReorderDoesNotAddTimesOrDisplaceTimedTasks() throws {
    let source = "- First\n- 09:00 Timed\n- [x] Second"
    let plan = MarkdownParser.parse(source, date: .now)
    let order = [plan.tasks[2].id, plan.tasks[1].id, plan.tasks[0].id]
    let reordered = try #require(MarkdownEditing.reorderingTasks(order, plan: plan, in: source))
    #expect(reordered.markdown == "- [x] Second\n- 09:00 Timed\n- First")
    let crossGroupOrder = [plan.tasks[1].id, plan.tasks[0].id, plan.tasks[2].id]
    #expect(MarkdownEditing.reorderingTasks(crossGroupOrder, plan: plan, in: source) == nil)
  }

  @Test func movingTimedTaskToReminderRemovesTimeAndKeepsItsBlock() throws {
    let source = "- Reminder\n- 09:00 Timed\n@note Bring a charger"
    let plan = MarkdownParser.parse(source, date: .now)
    let timed = try #require(plan.tasks.first { $0.title == "Timed" })
    let reminder = try #require(plan.tasks.first { $0.title == "Reminder" })

    let moved = MarkdownEditing.movingTask(
      timed, to: reminder, scheduledTime: nil, plan: plan, in: source)

    #expect(moved == "- Timed\n@note Bring a charger\n- Reminder")
    let result = MarkdownParser.parse(moved, date: .now, previous: plan)
    let movedTask = try #require(result.tasks.first { $0.id == timed.id })
    #expect(movedTask.scheduledTime == nil)
    #expect(movedTask.description == "Bring a charger")
  }

  @Test func movingReminderToTimelineUsesDestinationTimeAndKeepsItsBlock() throws {
    let source = "- Reminder\n@note Bring a charger\n- 09:00 Timed"
    let plan = MarkdownParser.parse(source, date: .now)
    let reminder = try #require(plan.tasks.first { $0.title == "Reminder" })
    let timed = try #require(plan.tasks.first { $0.title == "Timed" })

    let moved = MarkdownEditing.movingTask(
      reminder, to: timed, scheduledTime: timed.scheduledTime, plan: plan, in: source)

    #expect(moved == "- 09:00 Reminder\n@note Bring a charger\n- 09:00 Timed")
    let result = MarkdownParser.parse(moved, date: .now, previous: plan)
    let movedTask = try #require(result.tasks.first { $0.id == reminder.id })
    #expect(movedTask.scheduledTime == "09:00")
    #expect(movedTask.description == "Bring a charger")
  }

  @Test func movingReminderToEndOfTimelineInsertsAfterTheLastTask() throws {
    let source = "- Reminder\n@note Bring a charger\n- 09:00 Timed"
    let plan = MarkdownParser.parse(source, date: .now)
    let reminder = try #require(plan.tasks.first { $0.title == "Reminder" })
    let timed = try #require(plan.tasks.first { $0.title == "Timed" })

    let moved = MarkdownEditing.movingTask(
      reminder, to: timed, afterDestination: true,
      scheduledTime: timed.scheduledTime, plan: plan, in: source)

    #expect(moved == "- 09:00 Timed\n- 09:00 Reminder\n@note Bring a charger")
  }

  @Test func addingToSectionAndValidatingTimes() {
    let plan = MarkdownParser.parse(source, date: .now)
    let added = MarkdownEditing.addingTask(
      title: "Third", time: "", description: "",
      section: plan.sections[0], plan: plan, in: source)
    let parsed = MarkdownParser.parse(added, date: .now, previous: plan)
    #expect(parsed.tasks.first(where: { $0.title == "Third" })?.sectionId == plan.sections[0].id)
    #expect(MarkdownEditing.validTime("23:59"))
    #expect(!MarkdownEditing.validTime("24:00"))
    #expect(!MarkdownEditing.validTime("9:00"))
  }

  @Test func replacingTaskMovesBetweenSectionsAndToUnsectioned() throws {
    let source = """
      ## Morning
      - [x] 09:00 Pack lunch
      @note Bring a charger
      ## Evening
      - Dinner
      """
    let plan = MarkdownParser.parse(source, date: .now)
    let task = try #require(plan.tasks.first { $0.title == "Pack lunch" })
    let evening = try #require(plan.sections.first { $0.title == "Evening" })
    let moved = MarkdownEditing.replacingTask(
      task, title: "Pack lunch", time: "09:00",
      description: "Bring two chargers\nhttps://example.com",
      section: evening, plan: plan, in: source)
    let movedPlan = MarkdownParser.parse(moved, date: .now, previous: plan)
    let movedTask = try #require(movedPlan.tasks.first { $0.id == task.id })
    #expect(movedTask.sectionId == evening.id)
    #expect(movedTask.isCompleted)
    #expect(movedTask.description == "Bring two chargers\nhttps://example.com")
    #expect(moved.contains("## Evening\n- Dinner\n- [x] 09:00 Pack lunch"))
    #expect(moved.contains("@note Bring two chargers\n@note https://example.com"))

    let unsectioned = MarkdownEditing.replacingTask(
      movedTask, title: movedTask.title, time: movedTask.scheduledTime ?? "",
      description: movedTask.description, section: nil, plan: movedPlan, in: moved)
    let unsectionedPlan = MarkdownParser.parse(unsectioned, date: .now, previous: movedPlan)
    let unsectionedTask = try #require(unsectionedPlan.tasks.first { $0.id == task.id })
    #expect(unsectionedTask.sectionId == nil)
    #expect(unsectionedTask.description == movedTask.description)
    #expect(unsectioned.hasPrefix("- [x] 09:00 Pack lunch\n@note Bring two chargers"))
  }

  @Test func linksRemainSeparateFromDescriptionsWhenTaskIsEditedAndMoved() throws {
    let source = """
      ## Morning
      - Pack lunch
      @note Bring a charger
      @link https://example.com
      ## Evening
      - Dinner
      """
    let plan = MarkdownParser.parse(source, date: .now)
    let task = try #require(plan.tasks.first { $0.title == "Pack lunch" })
    let evening = try #require(plan.sections.first { $0.title == "Evening" })
    #expect(task.description == "Bring a charger")
    #expect(task.links == ["https://example.com"])

    let edited = MarkdownEditing.replacingTask(
      task, title: task.title, time: "", description: task.description,
      links: ["https://example.org"], section: evening, plan: plan, in: source)
    let editedPlan = MarkdownParser.parse(edited, date: .now, previous: plan)
    let movedTask = try #require(editedPlan.tasks.first { $0.id == task.id })
    #expect(movedTask.sectionId == evening.id)
    #expect(movedTask.description == "Bring a charger")
    #expect(movedTask.links == ["https://example.org"])
    #expect(edited.contains("@note Bring a charger\n@link https://example.org"))
  }

  @Test func replacingTaskPreservesLinksUnlessExplicitlyRemoved() throws {
    let source = "- First\n@link https://example.com\n- Second"
    let plan = MarkdownParser.parse(source, date: .now)
    let task = plan.tasks[0]
    let edited = MarkdownEditing.replacingTask(
      task, title: "Updated", time: "", description: "Notes", in: source)
    let editedPlan = MarkdownParser.parse(edited, date: .now)
    #expect(editedPlan.tasks[0].links == task.links)

    let moved = MarkdownEditing.replacingTask(
      task, title: "Updated", time: "", description: "Notes",
      section: nil, plan: plan, in: source)
    #expect(MarkdownParser.parse(moved, date: .now).tasks[0].links == task.links)

    let removed = MarkdownEditing.replacingTask(
      task, title: task.title, time: "", description: "", links: [], in: source)
    #expect(MarkdownParser.parse(removed, date: .now).tasks[0].links.isEmpty)
    #expect(!removed.contains("@link"))
  }

  @Test func decodingTasksWithoutLinksDefaultsToAnEmptyList() throws {
    let data = Data(
      """
      {
        "id": "00000000-0000-0000-0000-000000000001",
        "dayId": "00000000-0000-0000-0000-000000000002",
        "sectionId": null,
        "title": "Task",
        "description": "Notes",
        "scheduledTime": null,
        "isCompleted": false,
        "sortOrder": 0,
        "sourceLine": 0
      }
      """.utf8)
    let task = try JSONDecoder().decode(PlanTask.self, from: data)
    #expect(task.links.isEmpty)
    #expect(task.description == "Notes")
  }

  @Test func taskNotesFollowTheirTaskWhenEditedMovedOrDeleted() {
    let source = "@note Standalone\n- First\n@note Bring a charger\n- Second\n@note Check in"
    let plan = MarkdownParser.parse(source, date: .now)
    #expect(plan.tasks.map(\.description) == ["Bring a charger", "Check in"])
    let first = plan.tasks[0]
    let edited = MarkdownEditing.replacingTask(
      first, title: "Updated", time: "", description: "Bring two", in: source)
    #expect(edited == "@note Standalone\n- [ ] Updated\n@note Bring two\n- Second\n@note Check in")
    let moved = MarkdownEditing.movingTask(first, to: nil, plan: plan, in: source)
    #expect(moved == "@note Standalone\n- Second\n@note Check in\n- First\n@note Bring a charger")
    let deleted = MarkdownEditing.deletingTask(first, in: source)
    #expect(deleted == "@note Standalone\n- Second\n@note Check in")
  }
}
