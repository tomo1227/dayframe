import XCTest

@MainActor
final class DayframeUITests: XCTestCase {
  private static func planDateLabel(_ date: Date) -> String {
    date.formatted(
      .dateTime.year().month(.wide).day().weekday(.abbreviated)
        .locale(Locale(identifier: "ja_JP")))
  }

  #if os(iOS)
    func testReorderingTimelineWithEmptyRemindKeepsTimeSlots() {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "--timed-tasks-only", "-AppleLanguages", "(ja)"]
      app.launch()

      let firstTime = app.staticTexts["09:00"]
      let secondTime = app.staticTexts["10:00"]
      XCTAssertTrue(secondTime.waitForExistence(timeout: 10), app.debugDescription)
      let start = secondTime.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
      let target = firstTime.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
      start.press(
        forDuration: 0.6, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.5)

      let first = app.buttons["タスクの詳細を開く, Read a book"].firstMatch
      let second = app.buttons["タスクの詳細を開く, Pack lunch"].firstMatch
      XCTAssertTrue(first.exists && second.exists, app.debugDescription)
      XCTAssertLessThan(first.frame.midY, second.frame.midY)
      XCTAssertLessThan(firstTime.frame.midY, secondTime.frame.midY)
    }

    func testDraggingTimedTaskIntoEmptyRemindClearsItsTime() {
      continueAfterFailure = false
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "--timed-tasks-only", "-AppleLanguages", "(ja)"]
      app.launch()

      let time = app.staticTexts["09:00"]
      let remind = app.staticTexts["リマインド"]
      XCTAssertTrue(time.waitForExistence(timeout: 10), app.debugDescription)
      XCTAssertTrue(remind.exists)

      let start = time.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
      let target = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
        .withOffset(CGVector(dx: 0, dy: remind.frame.midY - app.frame.minY + 36))
      start.press(
        forDuration: 0.6, thenDragTo: target, withVelocity: .slow, thenHoldForDuration: 0.5)

      XCTAssertTrue(time.waitForNonExistence(timeout: 5), app.debugDescription)
      let task = app.buttons["タスクの詳細を開く, Pack lunch"].firstMatch
      XCTAssertTrue(task.exists)
      XCTAssertGreaterThan(task.frame.midY, remind.frame.midY)

      let secondTime = app.staticTexts["10:00"]
      let secondStart = secondTime.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
      let existingRow = task.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
      secondStart.press(
        forDuration: 0.6, thenDragTo: existingRow, withVelocity: .slow, thenHoldForDuration: 0.5)

      XCTAssertTrue(secondTime.waitForNonExistence(timeout: 5), app.debugDescription)
      let secondTask = app.buttons["タスクの詳細を開く, Read a book"].firstMatch
      XCTAssertTrue(secondTask.exists)
      XCTAssertGreaterThan(secondTask.frame.midY, remind.frame.midY)
    }

    func testUnsupportedLanguageFallsBackToJapanese() {
      let app = XCUIApplication()
      app.launchArguments = [
        "--ui-testing", "--sample-plan", "-AppleLanguages", "(en)", "-AppleLocale", "en_US",
      ]
      app.launch()

      let progress = app.progressIndicators["完了率"]
      XCTAssertTrue(progress.waitForExistence(timeout: 10))
      XCTAssertTrue((progress.value as? String)?.hasSuffix(" 完了") == true)
      XCTAssertFalse(app.progressIndicators["Completion"].exists)
    }

    func testPlanHeaderReportsCompletionCount() {
      let app = XCUIApplication()
      app.launchArguments = [
        "--ui-testing", "--timed-tasks-only", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP",
      ]
      app.launch()

      let progress = app.progressIndicators["完了率"]
      XCTAssertTrue(progress.waitForExistence(timeout: 10))
      XCTAssertEqual(progress.value as? String, "0 / 2 完了")
      app.buttons["task-completion-Pack lunch"].tap()
      XCTAssertEqual(progress.value as? String, "1 / 2 完了")
    }

    func testLaunchOverlayDisappearsAndDoesNotReplayOnForeground() {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "--sample-plan", "-AppleLanguages", "(ja)"]
      app.launch()

      let overlay = app.otherElements["launch-overlay"]
      XCTAssertTrue(overlay.waitForNonExistence(timeout: 5))
      XCTAssertTrue(app.buttons["select-tasks"].waitForExistence(timeout: 10))

      XCUIDevice.shared.press(.home)
      app.activate()
      XCTAssertFalse(overlay.exists)
      XCTAssertTrue(app.buttons["select-tasks"].waitForExistence(timeout: 5))
    }

    func testSelectionHidesTaskSwipeAndContextActionsUntilDone() {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "--sample-plan", "-AppleLanguages", "(ja)"]
      app.launch()

      let select = app.buttons["select-tasks"]
      XCTAssertTrue(select.waitForExistence(timeout: 10))
      select.tap()
      let task = app.buttons["タスクを選択, Morning routine"].firstMatch
      XCTAssertTrue(task.waitForExistence(timeout: 5))
      let edit = app.descendants(matching: .any)["タスクを編集"].firstMatch
      let delete = app.descendants(matching: .any)["タスクを削除"].firstMatch

      let start = app.coordinate(withNormalizedOffset: .zero)
        .withOffset(CGVector(dx: 100, dy: task.frame.midY - app.frame.minY + 12))
      let end = start.withOffset(CGVector(dx: 160, dy: 0))
      start.press(forDuration: 0, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
      XCTAssertFalse(edit.exists)
      end.press(forDuration: 0, thenDragTo: start, withVelocity: .fast, thenHoldForDuration: 0)
      XCTAssertFalse(delete.exists)
      end.press(forDuration: 1)
      XCTAssertFalse(edit.exists)
      XCTAssertTrue(task.exists || app.buttons["タスクの選択を解除, Morning routine"].exists)

      app.buttons["done-selecting"].tap()
      start.press(forDuration: 0, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
      XCTAssertTrue(edit.waitForExistence(timeout: 5), app.debugDescription)
    }

    func testSingleTaskDeletionRequiresConfirmation() {
      continueAfterFailure = false
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "--timed-tasks-only", "-AppleLanguages", "(ja)"]
      app.launch()

      let task = app.buttons["タスクの詳細を開く, Pack lunch"].firstMatch
      let otherTask = app.buttons["タスクの詳細を開く, Read a book"].firstMatch
      XCTAssertTrue(task.waitForExistence(timeout: 10))
      let confirmation = app.alerts["このタスクを削除しますか？"]
      for shouldDelete in [false, true] {
        task.swipeLeft(velocity: .slow)
        let action = app.buttons["タスクを削除"].firstMatch
        XCTAssertTrue(action.waitForExistence(timeout: 5), app.debugDescription)
        action.tap()
        XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
        XCTAssertTrue(confirmation.staticTexts["Pack lunch"].exists)
        confirmation.buttons[shouldDelete ? "タスクを削除" : "キャンセル"].tap()
        if !shouldDelete {
          XCTAssertTrue(task.wait(for: \.isHittable, toEqual: true, timeout: 5))
        }
      }
      XCTAssertTrue(task.waitForNonExistence(timeout: 5))
      XCTAssertTrue(otherTask.exists)
    }

    func testSelectedTasksDeletionRequiresConfirmation() {
      continueAfterFailure = false
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "--timed-tasks-only", "-AppleLanguages", "(ja)"]
      app.launch()

      let select = app.buttons["select-tasks"]
      XCTAssertTrue(select.waitForExistence(timeout: 10))
      select.tap()
      app.buttons.matching(identifier: "circle").firstMatch.tap()
      app.buttons.matching(identifier: "circle").firstMatch.tap()

      let action = app.buttons["delete-selected-tasks"]
      let confirmation = app.alerts["選択したタスクを削除しますか？"]
      XCTAssertTrue(action.waitForExistence(timeout: 5))
      action.tap()
      XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
      confirmation.buttons["キャンセル"].tap()
      XCTAssertTrue(app.buttons["タスクの選択を解除, Pack lunch"].exists)
      XCTAssertTrue(app.buttons["タスクの選択を解除, Read a book"].exists)

      action.tap()
      XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
      confirmation.buttons["2個のタスクを削除"].tap()
      XCTAssertTrue(select.waitForExistence(timeout: 5))
      XCTAssertFalse(app.buttons["タスクの詳細を開く, Pack lunch"].exists)
      XCTAssertFalse(app.buttons["タスクの詳細を開く, Read a book"].exists)
    }

    func testSavedDayDeletionRequiresConfirmation() {
      continueAfterFailure = false
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "--timed-tasks-only", "-AppleLanguages", "(ja)"]
      app.launch()

      XCTAssertTrue(app.buttons["new-task"].waitForExistence(timeout: 10))
      app.navigationBars.buttons.firstMatch.tap()
      let day = app.buttons.matching(
        NSPredicate(format: "identifier BEGINSWITH 'saved-day-'")
      ).firstMatch
      XCTAssertTrue(day.waitForExistence(timeout: 5))

      day.press(forDuration: 1)
      let action = app.buttons["日を削除"].firstMatch
      XCTAssertTrue(action.waitForExistence(timeout: 5), app.debugDescription)
      action.tap()
      let confirmation = app.alerts["この日のプランを削除しますか？"]
      XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
      confirmation.buttons["キャンセル"].tap()
      XCTAssertTrue(day.wait(for: \.isHittable, toEqual: true, timeout: 5))

      day.swipeLeft(velocity: .slow)
      XCTAssertTrue(action.waitForExistence(timeout: 5), app.debugDescription)
      action.tap()
      XCTAssertTrue(confirmation.waitForExistence(timeout: 5))
      confirmation.buttons["日を削除"].tap()
      XCTAssertTrue(day.waitForNonExistence(timeout: 5))
    }

    func testNewTaskAndMarkdownEndSelection() {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "--sample-plan", "-AppleLanguages", "(ja)"]
      app.launch()

      let select = app.buttons["select-tasks"]
      XCTAssertTrue(select.waitForExistence(timeout: 10))
      select.tap()
      app.buttons["タスクを選択, Morning routine"].firstMatch.tap()
      XCTAssertTrue(app.buttons["delete-selected-tasks"].exists)
      app.buttons["new-task"].tap()
      XCTAssertTrue(app.textFields["task-title"].waitForExistence(timeout: 5))
      app.buttons["キャンセル"].tap()
      XCTAssertTrue(select.waitForExistence(timeout: 5))
      XCTAssertFalse(app.buttons["delete-selected-tasks"].exists)

      select.tap()
      app.segmentedControls.buttons["Markdown"].tap()
      XCTAssertTrue(app.textViews["markdown-editor"].waitForExistence(timeout: 5))
      XCTAssertTrue(select.exists)
    }

    func testTwoFingerTapTogglesBetweenPlanAndMarkdown() {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "--sample-plan", "-AppleLanguages", "(ja)"]
      app.launch()

      let completion = app.progressIndicators["完了率"]
      XCTAssertTrue(completion.waitForExistence(timeout: 10))
      completion.twoFingerTap()
      XCTAssertTrue(app.textViews["markdown-editor"].waitForExistence(timeout: 5))

      let editor = app.textViews["markdown-editor"]
      editor.twoFingerTap()
      XCTAssertTrue(completion.waitForExistence(timeout: 5))
    }

    func testTaskDetailKeepsImageAttachmentsSeparateFromLinks() throws {
      let app = XCUIApplication()
      app.launchArguments = [
        "--ui-testing", "--task-with-attachment",
        "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP",
      ]
      app.launch()

      let task = app.buttons.matching(
        NSPredicate(
          format: "label == %@ AND identifier != %@",
          "タスクの詳細を開く, Pack lunch", "task-completion-Pack lunch")
      ).firstMatch
      XCTAssertTrue(task.waitForExistence(timeout: 10))
      task.tap()

      let notes = app.descendants(matching: .any)["task-detail-notes"].firstMatch
      XCTAssertTrue(notes.waitForExistence(timeout: 5))
      XCTAssertEqual(notes.value as? String, "Bring a charger")
      XCTAssertTrue(app.staticTexts["photo.png"].exists)
      XCTAssertTrue(app.buttons["画像を追加"].exists)

      app.buttons["リンクを追加"].tap()
      let linkField = app.textFields.matching(
        NSPredicate(format: "identifier BEGINSWITH %@", "task-detail-link-")
      ).firstMatch
      XCTAssertTrue(linkField.waitForExistence(timeout: 5))
      XCTAssertEqual(notes.value as? String, "Bring a charger")
      linkField.tap()
      linkField.typeText("example.com")
      XCTAssertEqual(notes.value as? String, "Bring a charger")
      XCTAssertTrue(app.staticTexts["photo.png"].exists)

      app.buttons["保存"].tap()
      XCTAssertTrue(notes.waitForNonExistence(timeout: 5))
      XCTAssertTrue(
        app.links.matching(NSPredicate(format: "label CONTAINS %@", "example.com"))
          .firstMatch.waitForExistence(timeout: 5))
      task.tap()
      XCTAssertTrue(notes.waitForExistence(timeout: 5))
      XCTAssertEqual(notes.value as? String, "Bring a charger")
      XCTAssertTrue(app.staticTexts["photo.png"].exists)

      app.buttons["画像を削除"].tap()
      XCTAssertFalse(app.staticTexts["photo.png"].exists)
      XCTAssertEqual(notes.value as? String, "Bring a charger")
      XCTAssertTrue(
        app.links.matching(NSPredicate(format: "label CONTAINS %@", "example.com"))
          .firstMatch.exists)

      app.buttons["リンクを追加"].tap()
      let secondLink = app.textFields["task-detail-link-1"]
      XCTAssertTrue(secondLink.waitForExistence(timeout: 5))
      secondLink.tap()
      secondLink.typeText("https://example.org")
      app.buttons["リンクを削除"].firstMatch.tap()
      let removal = app.alerts["このリンクを削除しますか？"]
      XCTAssertTrue(removal.waitForExistence(timeout: 5))
      removal.buttons["キャンセル"].tap()
      XCTAssertEqual(linkField.value as? String, "https://example.com")
      XCTAssertEqual(secondLink.value as? String, "https://example.org")
      app.buttons["リンクを削除"].firstMatch.tap()
      XCTAssertTrue(removal.waitForExistence(timeout: 5))
      removal.buttons["リンクを削除"].tap()
      XCTAssertEqual(linkField.value as? String, "https://example.org")
      app.buttons["保存"].tap()
      XCTAssertTrue(notes.waitForNonExistence(timeout: 5))
      XCTAssertTrue(
        app.links.matching(NSPredicate(format: "label CONTAINS %@", "example.org"))
          .firstMatch.waitForExistence(timeout: 5))
      XCTAssertFalse(
        app.links.matching(NSPredicate(format: "label CONTAINS %@", "example.com"))
          .firstMatch.exists)

      task.tap()
      XCTAssertTrue(notes.waitForExistence(timeout: 5))
      XCTAssertEqual(notes.value as? String, "Bring a charger")
      app.buttons["リンクを削除"].tap()
      XCTAssertTrue(removal.waitForExistence(timeout: 5))
      removal.buttons["リンクを削除"].tap()
      app.buttons["保存"].tap()
      XCTAssertTrue(notes.waitForNonExistence(timeout: 5))
      XCTAssertFalse(
        app.links.matching(NSPredicate(format: "label CONTAINS %@", "example.org"))
          .firstMatch.exists)
    }

    func testTaskDetailRejectsInvalidLinksBeforeAddingOrSaving() {
      let app = XCUIApplication()
      app.launchArguments = [
        "--ui-testing", "--task-with-attachment",
        "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP",
      ]
      app.launch()
      let task = app.buttons["タスクの詳細を開く, Pack lunch"]
      XCTAssertTrue(task.waitForExistence(timeout: 10))
      task.tap()
      app.buttons["リンクを追加"].tap()

      let link = app.textFields["task-detail-link-0"]
      XCTAssertTrue(link.waitForExistence(timeout: 5))
      XCTAssertFalse(app.buttons["保存"].isEnabled)
      link.tap()
      link.typeText("not a link")
      let error = app.staticTexts["task-link-error-0"]
      XCTAssertTrue(error.waitForExistence(timeout: 5))
      XCTAssertFalse(app.buttons["保存"].isEnabled)
      app.buttons["リンクを追加"].tap()
      XCTAssertFalse(app.textFields["task-detail-link-1"].exists)

      link.tap()
      link.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: "not a link".count))
      link.typeText("example.com")
      XCTAssertTrue(error.waitForNonExistence(timeout: 5))
      XCTAssertTrue(app.buttons["保存"].isEnabled)
      app.buttons["保存"].tap()
      XCTAssertTrue(link.waitForNonExistence(timeout: 5))
      XCTAssertTrue(
        app.links.matching(NSPredicate(format: "label CONTAINS %@", "https://example.com"))
          .firstMatch.waitForExistence(timeout: 5))
    }

    func testTaskDetailCanChangeSection() {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "--sample-plan", "-AppleLanguages", "(ja)"]
      app.launch()

      let task = app.buttons.matching(
        NSPredicate(
          format: "label == %@ AND identifier != %@",
          "タスクの詳細を開く, Morning routine", "task-completion-Morning routine")
      ).firstMatch
      XCTAssertTrue(task.waitForExistence(timeout: 10))
      task.tap()

      let sectionPicker = app.buttons["task-section"]
      for _ in 0..<4 where !sectionPicker.isHittable { app.swipeUp() }
      XCTAssertTrue(sectionPicker.waitForExistence(timeout: 5))
      XCTAssertTrue(sectionPicker.isEnabled)
      sectionPicker.tap()
      let workOption = app.buttons["Work"]
      XCTAssertTrue(workOption.waitForExistence(timeout: 5))
      workOption.tap()
      XCTAssertTrue(sectionPicker.label.contains("Work"))

      app.buttons["保存"].tap()
      XCTAssertTrue(sectionPicker.waitForNonExistence(timeout: 5))

      let updatedTask = app.buttons["タスクの詳細を開く, Morning routine"]
      for _ in 0..<4 where !updatedTask.isHittable { app.swipeUp() }
      XCTAssertTrue(updatedTask.waitForExistence(timeout: 5))
      updatedTask.tap()
      let updatedSectionPicker = app.buttons["task-section"]
      for _ in 0..<4 where !updatedSectionPicker.isHittable { app.swipeUp() }
      XCTAssertTrue(updatedSectionPicker.waitForExistence(timeout: 5))
      XCTAssertTrue(updatedSectionPicker.label.contains("Work"))
    }

    func testPlanActionsOmitRemovedItems() {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
      app.launch()
      XCTAssertTrue(app.buttons["new-task"].waitForExistence(timeout: 10))

      app.buttons["plan-actions"].tap()
      XCTAssertTrue(app.buttons["テンプレート"].waitForExistence(timeout: 5))
      for label in ["Import Markdown", "Export Markdown", "保存", "Appearance", "Recovered drafts"] {
        XCTAssertFalse(app.buttons[label].exists, label)
      }
    }

    func testOpeningPlanActionsEndsSelectionWithoutChoosingAnAction() {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "--sample-plan", "-AppleLanguages", "(ja)"]
      app.launch()

      let select = app.buttons["select-tasks"]
      XCTAssertTrue(select.waitForExistence(timeout: 10))
      select.tap()
      app.buttons["タスクを選択, Morning routine"].firstMatch.tap()
      XCTAssertTrue(app.buttons["delete-selected-tasks"].exists)

      app.buttons["plan-actions"].tap()
      let newSection = app.buttons["セクションを追加"]
      XCTAssertTrue(newSection.waitForExistence(timeout: 5))
      app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).tap()
      XCTAssertTrue(newSection.waitForNonExistence(timeout: 5))
      XCTAssertTrue(select.exists)
      XCTAssertFalse(app.buttons["delete-selected-tasks"].exists)

      app.buttons["plan-actions"].tap()
      XCTAssertTrue(newSection.waitForExistence(timeout: 5))
      newSection.tap()
      XCTAssertTrue(app.textFields["セクション名"].waitForExistence(timeout: 5))
    }

    func testMarkdownOmitsDateHeadingFromEditableMarkdown() throws {
      let app = XCUIApplication()
      app.launchArguments = [
        "--ui-testing", "--headerless-plan", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP",
      ]
      app.launch()

      let markdown = app.segmentedControls.buttons["Markdown"]
      XCTAssertTrue(markdown.waitForExistence(timeout: 10))
      markdown.tap()
      let editor = app.textViews["markdown-editor"]
      XCTAssertTrue(editor.waitForExistence(timeout: 5))
      let value = try XCTUnwrap(editor.value as? String)
      XCTAssertTrue(value.hasPrefix("- [ ] Pack lunch"), value)
      XCTAssertFalse(
        value.contains(
          "# \(Date.now.formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day()))"
        ), value)

      app.segmentedControls.buttons["プラン"].tap()
      XCTAssertTrue(app.buttons["task-completion-Pack lunch"].waitForExistence(timeout: 5))
    }

    func testMarkdownKeyboardInsertsSingleFenceAndSymbolsAtCursor() throws {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
      app.launch()

      let markdown = app.segmentedControls.buttons["Markdown"]
      XCTAssertTrue(markdown.waitForExistence(timeout: 10))
      markdown.tap()
      let editor = app.textViews["markdown-editor"]
      XCTAssertTrue(editor.waitForExistence(timeout: 5))
      let heading = app.buttons["markdown-insert-heading"]
      XCTAssertFalse(heading.exists)

      editor.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.75)).tap()
      XCTAssertTrue(heading.waitForExistence(timeout: 5))
      editor.typeText("\n")
      heading.tap()
      editor.typeText("Notes\n")
      app.buttons["markdown-insert-subheading"].tap()
      editor.typeText("Example\n")
      editor.typeText("Pack lunch")
      app.buttons["markdown-make-checklist"].tap()
      editor.typeText("\n")
      app.buttons["markdown-insert-backtick"].tap()
      editor.typeText("inline")
      app.buttons["markdown-insert-backtick"].tap()
      editor.typeText("\n")
      app.buttons["markdown-insert-fence"].tap()
      app.buttons["markdown-insert-asterisk"].tap()
      editor.typeText("続き")

      let value = try XCTUnwrap(editor.value as? String)
      let expected = "\n# Notes\n## Example\n- [ ] Pack lunch\n`inline`\n```*続き"
      XCTAssertTrue(value.hasPrefix("# "), value)
      XCTAssertTrue(value.contains(expected), value)
      XCTAssertEqual(value.components(separatedBy: "```").count, 2)
      app.segmentedControls.buttons["プラン"].tap()
      XCTAssertTrue(heading.waitForNonExistence(timeout: 5))
    }

    func testNewPlanUsesPreferredTemplateAndExportHasIndependentSizeControls() {
      let app = XCUIApplication()
      app.launchArguments = [
        "--ui-testing", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP",
        "-newPlanTemplate", "daily",
      ]
      app.launch()
      let markdown = app.segmentedControls.buttons["Markdown"]
      XCTAssertTrue(markdown.waitForExistence(timeout: 10))
      markdown.tap()
      let editor = app.textViews["markdown-editor"]
      XCTAssertTrue(editor.waitForExistence(timeout: 5))
      let templateBody = "## 朝\n\n## 昼\n\n## 夜"
      XCTAssertTrue((editor.value as? String)?.contains(templateBody) == true)
      app.buttons["export-image"].tap()
      let taskSize = app.sliders["story-task-text-size"]
      let dateSize = app.sliders["story-date-heading-size"]
      XCTAssertTrue(taskSize.waitForExistence(timeout: 5))
      for _ in 0..<5 where !dateSize.isHittable { app.swipeUp() }
      XCTAssertTrue(taskSize.isHittable)
      XCTAssertTrue(dateSize.isHittable)
      XCTAssertEqual(taskSize.value as? String, "75%")
      XCTAssertEqual(dateSize.value as? String, "75%")
      taskSize.adjust(toNormalizedSliderPosition: 0)
      XCTAssertEqual(taskSize.value as? String, "50%")
      app.staticTexts["story-task-text-size-value"].doubleTap()
      XCTAssertEqual(taskSize.value as? String, "75%")
      XCTAssertEqual(dateSize.value as? String, "75%")
      taskSize.adjust(toNormalizedSliderPosition: 1)
      XCTAssertEqual(taskSize.value as? String, "175%")
      dateSize.adjust(toNormalizedSliderPosition: 0)
      XCTAssertEqual(dateSize.value as? String, "50%")
      app.staticTexts["story-date-heading-size-value"].doubleTap()
      XCTAssertEqual(dateSize.value as? String, "75%")
      XCTAssertEqual(taskSize.value as? String, "175%")
    }

    func testSelectingPreferredTemplateReplacesSavedPlan() throws {
      let app = XCUIApplication()
      app.launchArguments = [
        "--ui-testing", "--headerless-plan", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP",
        "-newPlanTemplate", "daily",
      ]
      app.launch()

      let markdown = app.segmentedControls.buttons["Markdown"]
      XCTAssertTrue(markdown.waitForExistence(timeout: 10))
      markdown.tap()
      let editor = app.textViews["markdown-editor"]
      XCTAssertTrue(editor.waitForExistence(timeout: 5))
      XCTAssertTrue((editor.value as? String)?.contains("Pack lunch") == true)

      app.buttons["plan-actions"].tap()
      let templates = app.buttons["テンプレート"]
      XCTAssertTrue(templates.waitForExistence(timeout: 5))
      templates.tap()
      let daily = app.buttons["朝・昼・夜"]
      XCTAssertTrue(daily.waitForExistence(timeout: 5))
      daily.tap()
      XCTAssertEqual(
        try XCTUnwrap(editor.value as? String),
        "## 朝\n\n## 昼\n\n## 夜\n")

      app.buttons["plan-actions"].tap()
      app.buttons["テンプレート"].tap()
      app.buttons["一日のサンプル"].tap()
      let example = try XCTUnwrap(editor.value as? String)
      XCTAssertTrue(example.contains("## 朝"))
      XCTAssertTrue(example.contains("## 仕事"))
      XCTAssertTrue(example.contains("## 夜"))
    }

    func testMarkdownShortcutsInsertDatesAndTaskSyntax() throws {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
      app.launch()
      let markdown = app.segmentedControls.buttons["Markdown"]
      XCTAssertTrue(markdown.waitForExistence(timeout: 10))
      markdown.tap()

      let editor = app.textViews["markdown-editor"]
      XCTAssertTrue(editor.waitForExistence(timeout: 5))
      let original = try XCTUnwrap(editor.value as? String)
      let heading = try XCTUnwrap(original.split(separator: "\n").first)
      let planDate = heading.dropFirst(2)
      let today = Date.now.formatted(
        Date.ISO8601FormatStyle(timeZone: .current).year().month().day())

      editor.tap()
      editor.typeText("\nDates: ")
      let shortcuts = app.descendants(matching: .any).matching(
        identifier: "markdown-shortcuts"
      ).firstMatch
      tapMarkdownShortcut("markdown-insert-today", in: app, menu: shortcuts)
      editor.typeText(" / ")
      tapMarkdownShortcut("markdown-insert-plan-date", in: app, menu: shortcuts)
      editor.typeText("\n")
      tapMarkdownShortcut("markdown-insert-task", in: app, menu: shortcuts)
      editor.typeText("Pack lunch\n")
      tapMarkdownShortcut("markdown-insert-note", in: app, menu: shortcuts)
      editor.typeText("Use the small bag")

      let value = try XCTUnwrap(editor.value as? String)
      let expected = "Dates: \(today) / \(planDate)\n- [ ] Pack lunch\n@note Use the small bag"
      XCTAssertTrue(value.contains(expected), value)
    }

    private func tapMarkdownShortcut(_ id: String, in app: XCUIApplication, menu: XCUIElement) {
      XCTAssertTrue(menu.wait(for: \.isHittable, toEqual: true, timeout: 5))
      menu.tap()
      let item = app.buttons[id]
      XCTAssertTrue(item.wait(for: \.isHittable, toEqual: true, timeout: 5))
      item.tap()
      XCTAssertTrue(item.waitForNonExistence(timeout: 5))
    }

    func testCalendarWheelBrowsesWithoutOpeningPlan() throws {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
      app.launch()
      let newTask = app.buttons["new-task"]
      XCTAssertTrue(newTask.waitForExistence(timeout: 10))
      app.navigationBars.buttons.firstMatch.tap()
      let monthPicker = app.buttons["calendar-month-picker"]
      XCTAssertTrue(monthPicker.waitForExistence(timeout: 5))
      monthPicker.tap()
      XCTAssertTrue(app.pickerWheels.firstMatch.waitForExistence(timeout: 5))
      let calendar = Calendar(identifier: .gregorian)
      let targetDate = try XCTUnwrap(calendar.date(byAdding: .year, value: 1, to: .now))
      let targetYear = "\(calendar.component(.year, from: targetDate))年"
      let yearWheel = app.pickerWheels.matching(
        NSPredicate(format: "value ENDSWITH %@", "年")
      ).firstMatch
      XCTAssertTrue(yearWheel.waitForExistence(timeout: 5))
      yearWheel.adjust(toPickerWheelValue: targetYear)
      XCTAssertTrue(yearWheel.exists)
      XCTAssertFalse(newTask.exists)
      monthPicker.tap()
      let dayID = targetDate.formatted(
        Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
      let day = app.buttons["calendar-day-\(dayID)"]
      XCTAssertTrue(day.waitForExistence(timeout: 5))
      day.tap()
      XCTAssertTrue(newTask.waitForExistence(timeout: 5))
      let dateLabel = Self.planDateLabel(targetDate)
      XCTAssertTrue(app.staticTexts[dateLabel].exists, app.debugDescription)
    }

    func testCalendarSwipesBrowseOneMonthWithoutOpeningPlan() throws {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
      app.launch()
      let newTask = app.buttons["new-task"]
      XCTAssertTrue(newTask.waitForExistence(timeout: 10))
      app.navigationBars.buttons.firstMatch.tap()

      let grid = app.scrollViews["calendar-month-grid"]
      XCTAssertTrue(grid.waitForExistence(timeout: 5))
      let calendar = Calendar(identifier: .gregorian)
      let currentMonth = try XCTUnwrap(calendar.dateInterval(of: .month, for: .now)?.start)
      let nextMonth = try XCTUnwrap(calendar.date(byAdding: .month, value: 1, to: currentMonth))
      let format = Date.ISO8601FormatStyle(timeZone: .current).year().month().day()
      let currentDay = app.buttons["calendar-day-\(currentMonth.formatted(format))"]
      let nextDay = app.buttons["calendar-day-\(nextMonth.formatted(format))"]
      XCTAssertTrue(currentDay.isHittable)

      grid.swipeLeft()
      XCTAssertTrue(nextDay.wait(for: \.isHittable, toEqual: true, timeout: 5))
      XCTAssertFalse(currentDay.exists)
      XCTAssertFalse(newTask.exists)

      grid.swipeRight()
      XCTAssertTrue(currentDay.wait(for: \.isHittable, toEqual: true, timeout: 5))
      XCTAssertFalse(nextDay.exists)
      XCTAssertFalse(newTask.exists)
      currentDay.tap()
      XCTAssertTrue(newTask.waitForExistence(timeout: 5))
      XCTAssertTrue(app.staticTexts[Self.planDateLabel(currentMonth)].exists, app.debugDescription)
    }

    func testCalendarSelectionOpensPlanWithoutListingEmptyDays() throws {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
      app.launch()
      XCTAssertTrue(app.buttons["new-task"].waitForExistence(timeout: 10))
      let back = app.navigationBars.buttons.firstMatch
      back.tap()
      let todayButton = app.buttons["今日"]
      XCTAssertTrue(todayButton.waitForExistence(timeout: 5))
      XCTAssertLessThan(todayButton.frame.width, app.frame.width / 2)
      XCTAssertLessThanOrEqual(todayButton.frame.height, 44)
      let today = Date.now
      let calendar = Calendar(identifier: .gregorian)
      let offset = calendar.component(.day, from: today) > 1 ? -1 : 1
      let otherDay = try XCTUnwrap(calendar.date(byAdding: .day, value: offset, to: today))
      let dayID = otherDay.formatted(
        Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
      let dayButton = app.buttons["calendar-day-\(dayID)"]
      XCTAssertTrue(dayButton.waitForExistence(timeout: 5))
      app.buttons["次の月"].tap()
      XCTAssertFalse(dayButton.exists)
      app.buttons["前の月"].tap()
      XCTAssertTrue(dayButton.waitForExistence(timeout: 5))
      dayButton.tap()
      XCTAssertTrue(app.buttons["new-task"].waitForExistence(timeout: 5))
      let dateLabel = Self.planDateLabel(otherDay)
      XCTAssertTrue(app.staticTexts[dateLabel].exists, app.debugDescription)
      back.tap()
      XCTAssertTrue(app.buttons["今日"].waitForExistence(timeout: 5))
      let savedRows = app.buttons.matching(
        NSPredicate(format: "identifier BEGINSWITH 'saved-day-'"))
      XCTAssertEqual(savedRows.count, 0)
      XCTAssertFalse(app.buttons["Open selected day"].exists)
      XCTAssertTrue(dayButton.isSelected)
      dayButton.tap()
      XCTAssertTrue(app.buttons["new-task"].waitForExistence(timeout: 5))
      XCTAssertTrue(app.staticTexts[dateLabel].exists, app.debugDescription)
      back.tap()
      todayButton.tap()
      XCTAssertTrue(app.buttons["new-task"].waitForExistence(timeout: 5))
      back.tap()
      todayButton.tap()
      XCTAssertTrue(app.buttons["new-task"].waitForExistence(timeout: 5))

      app.buttons["new-task"].tap()
      let field = app.descendants(matching: .any).matching(identifier: "task-title").firstMatch
      XCTAssertTrue(field.waitForExistence(timeout: 5))
      field.tap()
      field.typeText("Saved plan")
      app.buttons["保存"].tap()
      back.tap()
      XCTAssertTrue(savedRows.firstMatch.waitForExistence(timeout: 5))
      XCTAssertEqual(savedRows.count, 1)
    }
  #endif

  #if os(iOS)
    func testAddTaskWithTimeWheel() {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
      app.launch()
      let addButton = app.buttons["new-task"]
      XCTAssertTrue(addButton.waitForExistence(timeout: 10))
      addButton.tap()
      let title = app.descendants(matching: .any).matching(identifier: "task-title").firstMatch
      XCTAssertTrue(title.waitForExistence(timeout: 5))
      XCTAssertFalse(app.pickerWheels.firstMatch.exists)
      app.switches["task-set-time"].switches.firstMatch.tap()
      let minutes = app.pickerWheels.matching(
        NSPredicate(format: "value ENDSWITH %@", "分")
      ).firstMatch
      XCTAssertTrue(minutes.waitForExistence(timeout: 5))
      minutes.swipeUp(velocity: .slow)

      title.tap()
      title.typeText("Timed task")
      app.buttons["保存"].tap()
      if app.segmentedControls.buttons["Markdown"].exists {
        app.segmentedControls.buttons["Markdown"].tap()
      }
      let editor = app.textViews["markdown-editor"]
      XCTAssertTrue(editor.waitForExistence(timeout: 5))
      let markdown = editor.value as? String ?? ""
      XCTAssertNotNil(
        markdown.range(of: #"09:(?!00)[0-5][0-9] Timed task"#, options: .regularExpression),
        markdown)
    }
  #endif

  func testAddCompleteAndPreviewExport() {
    let app = XCUIApplication()
    app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
    app.launch()
    #if os(macOS)
      if !app.windows.firstMatch.waitForExistence(timeout: 2) {
        app.menuBars.menuBarItems["File"].click()
        app.menuItems["New Window"].click()
      }
    #endif
    let addButton = app.buttons["new-task"]
    XCTAssertTrue(addButton.waitForExistence(timeout: 10))
    activate(addButton)
    let field = app.descendants(matching: .any).matching(identifier: "task-title").firstMatch
    XCTAssertTrue(field.waitForExistence(timeout: 5))
    activate(field)
    field.typeText("Read a book")
    activate(app.buttons["保存"])
    let completion = app.buttons["task-completion-Read a book"]
    XCTAssertTrue(completion.waitForExistence(timeout: 5))
    XCTAssertGreaterThanOrEqual(completion.frame.width, 52)
    XCTAssertGreaterThanOrEqual(completion.frame.height, 52)
    let completionCorner = completion.coordinate(
      withNormalizedOffset: CGVector(dx: 0.9, dy: 0.9))
    #if os(macOS)
      completionCorner.click()
    #else
      completionCorner.tap()
    #endif
    XCTAssertFalse(
      app.descendants(matching: .any).matching(identifier: "task-title").firstMatch.exists)
    activate(app.buttons["export-image"])
    let saveImage = app.buttons["save-story-image"]
    XCTAssertTrue(saveImage.waitForExistence(timeout: 5))
    let enabled = NSPredicate(format: "enabled == true")
    expectation(for: enabled, evaluatedWith: saveImage)
    waitForExpectations(timeout: 10)
    let attachment = XCTAttachment(screenshot: app.screenshot())
    attachment.name = "Dayframe export"
    attachment.lifetime = .keepAlways
    add(attachment)
    #if os(iOS)
      verifyFullscreenPreview(in: app)
      let aspectRatio = app.buttons["story-aspect-ratio"]
      XCTAssertTrue(aspectRatio.waitForExistence(timeout: 5))
      if !aspectRatio.isHittable { app.swipeUp() }
      aspectRatio.tap()
      XCTAssertTrue(app.buttons["9:16"].exists)
      XCTAssertTrue(app.buttons["10:16"].exists)
      XCTAssertTrue(app.buttons["4:5"].exists)
      XCTAssertFalse(app.buttons["16:9"].exists)
      XCTAssertFalse(app.buttons["16:10"].exists)
      XCTAssertTrue(app.buttons["3:4"].exists)
      app.buttons["9:19.5"].tap()
      expectation(for: enabled, evaluatedWith: saveImage)
      waitForExpectations(timeout: 5)
      saveImage.tap()
      let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
      let allow = springboard.alerts.buttons["kTCCServicePhotosAdd-allow-button"].firstMatch
      if allow.waitForExistence(timeout: 3) { allow.tap() }
      let saved = app.alerts["写真に保存しました"]
      guard saved.waitForExistence(timeout: 10) else {
        let alerts = app.alerts.allElementsBoundByIndex.map(\.label)
        XCTFail("Expected photo save to finish. Alerts: \(alerts)")
        return
      }
      saved.buttons["OK"].tap()
      expectation(for: enabled, evaluatedWith: saveImage)
      waitForExpectations(timeout: 5)
    #endif
  }

  #if os(macOS)
    func testMacNewTaskSheetHasUsableSize() {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "-AppleLanguages", "(ja)"]
      app.launch()

      let add = app.buttons["new-task"]
      XCTAssertTrue(add.waitForExistence(timeout: 10))
      add.click()
      let sheet = app.sheets.firstMatch
      XCTAssertTrue(sheet.waitForExistence(timeout: 5))
      XCTAssertGreaterThanOrEqual(sheet.frame.width, 440)
      XCTAssertGreaterThanOrEqual(sheet.frame.height, 380)
      XCTAssertTrue(app.buttons["保存"].exists)
    }

    func testMacFullscreenPreviewAndTextSizeReset() {
      let app = XCUIApplication()
      app.launchArguments = ["--ui-testing", "--sample-plan", "-AppleLanguages", "(ja)"]
      app.launch()
      let export = app.buttons["export-image"]
      XCTAssertTrue(export.waitForExistence(timeout: 10))
      export.click()
      verifyFullscreenPreview(in: app)
      let taskSize = app.sliders["story-task-text-size"]
      XCTAssertTrue(taskSize.waitForExistence(timeout: 5))
      let sizeValue = app.staticTexts["story-task-text-size-value"]
      func displayedSize() -> String { sizeValue.value as? String ?? sizeValue.label }
      XCTAssertEqual(displayedSize(), "75%")
      taskSize.adjust(toNormalizedSliderPosition: 0)
      XCTAssertEqual(displayedSize(), "50%")
      sizeValue.doubleClick()
      XCTAssertEqual(displayedSize(), "75%")
    }
  #endif

  func testSamplePlanWithLargeText() {
    let app = XCUIApplication()
    app.launchArguments = [
      "--ui-testing", "--sample-plan", "-AppleLanguages", "(ja)",
      "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
    ]
    app.launch()
    XCTAssertTrue(app.buttons["new-task"].waitForExistence(timeout: 10))
    let completion = app.buttons["task-completion-Morning routine"]
    XCTAssertTrue(completion.waitForExistence(timeout: 5))
    #if os(iOS)
      for _ in 0..<4 where !completion.isHittable { app.swipeUp() }
    #endif
    XCTAssertTrue(completion.isHittable)
    activate(completion)
    let attachment = XCTAttachment(screenshot: app.screenshot())
    attachment.name = "Dayframe Japanese Dynamic Type"
    attachment.lifetime = .keepAlways
    add(attachment)
  }

  private func activate(_ element: XCUIElement) {
    #if os(macOS)
      element.click()
    #else
      element.tap()
    #endif
  }

  private func verifyFullscreenPreview(in app: XCUIApplication) {
    let openPreview = app.buttons["open-story-preview"]
    XCTAssertTrue(openPreview.waitForExistence(timeout: 5))
    let ready = NSPredicate(format: "enabled == true AND hittable == true")
    expectation(for: ready, evaluatedWith: openPreview)
    waitForExpectations(timeout: 5)
    activate(openPreview)
    let closePreview = app.buttons["close-story-preview"]
    XCTAssertTrue(closePreview.waitForExistence(timeout: 5))
    activate(closePreview)
    XCTAssertTrue(closePreview.waitForNonExistence(timeout: 5))
  }
}
