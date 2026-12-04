import Foundation
import Testing

@testable import DayframeCore

struct TaskAttachmentTests {
  @Test func imageFilenamesParsesMarkersAndSkipsUnsafeNames() {
    let description = """
      Bring a charger
      @image photo.jpeg
      @image ../escape.png
      @image  sub/dir.png
      \t@image indented.png
      @image
      """
    #expect(TaskAttachment.imageFilenames(in: description) == ["photo.jpeg", "indented.png"])
  }

  @Test func strippingImagesKeepsNoteTextOnly() {
    let description = "First\n@image photo.png\nSecond\n  @image other.png\n@image bad/na me.png"
    #expect(TaskAttachment.strippingImages(description) == "First\nSecond")
  }

  @Test func storeWritesIntoRecordDirectoryAndIsValidated() throws {
    let root = FileManager.default.temporaryDirectory
      .appending(path: "TaskAttachmentTests-\(UUID())", directoryHint: .isDirectory)
    defer { try? FileManager.default.removeItem(at: root) }
    let recordId = UUID()
    let url = try TaskAttachment.store(
      Data([0x89, 0x50]), fileExtension: "png", recordId: recordId, root: root)
    #expect(url.pathExtension == "png")
    #expect(url.deletingLastPathComponent().lastPathComponent == recordId.uuidString)
    #expect(try Data(contentsOf: url) == Data([0x89, 0x50]))

    let valid = TaskAttachment.isValidImageFilename(url.lastPathComponent)
    #expect(valid)
    #expect(!TaskAttachment.isValidImageFilename(""))
    #expect(!TaskAttachment.isValidImageFilename("."))
    #expect(!TaskAttachment.isValidImageFilename(".."))
    #expect(!TaskAttachment.isValidImageFilename("a/b.png"))
    #expect(!TaskAttachment.isValidImageFilename("a\\b.png"))
  }

  @Test func taskImagesRoundTripThroughIndentedDescriptions() throws {
    let source = "- [ ] 09:00 First\n  Bring a charger\n  @image photo.png\n- Second"
    let plan = MarkdownParser.parse(source, date: .now)
    let first = try #require(plan.tasks.first { $0.title == "First" })
    #expect(first.description == "Bring a charger\n@image photo.png")
    let edited = MarkdownEditing.replacingTask(
      first, title: "First", time: "09:00",
      description: "Bring two chargers\n@image second.png", in: source)
    #expect(edited.contains("  Bring two chargers\n  @image second.png"))
    let reparsed = MarkdownParser.parse(edited, date: .now, previous: plan)
    let updated = try #require(reparsed.tasks.first { $0.title == "First" })
    #expect(updated.description == "Bring two chargers\n@image second.png")
  }

  @Test func taskImagesRoundTripThroughTaskNoteStyleDescriptions() throws {
    let source = "- [ ] 09:00 First\n@note Bring a charger\n- Second"
    let plan = MarkdownParser.parse(source, date: .now)
    let first = try #require(plan.tasks.first { $0.title == "First" })
    #expect(first.description == "Bring a charger")
    let edited = MarkdownEditing.replacingTask(
      first, title: "First", time: "09:00",
      description: "Bring two chargers\n@image second.png", in: source)
    #expect(edited.contains("@note Bring two chargers\n@note @image second.png"))
    let reparsed = MarkdownParser.parse(edited, date: .now, previous: plan)
    let updated = try #require(reparsed.tasks.first { $0.title == "First" })
    #expect(updated.description == "Bring two chargers\n@image second.png")
  }
}
