import Foundation

/// Tasks carry attachment references inline in their description as `@image <filename>`
/// lines; the referenced image files live in a per-record directory.
public enum TaskAttachment {
  public static let imageMarker = "@image "

  public static var directory: URL {
    URL.applicationSupportDirectory.appending(
      path: "Dayframe/Attachments", directoryHint: .isDirectory)
  }

  public static func directory(forRecordId recordId: UUID, root: URL = directory) -> URL {
    root.appending(path: recordId.uuidString, directoryHint: .isDirectory)
  }

  /// Image filenames referenced by the description, in order of appearance.
  public static func imageFilenames(in description: String) -> [String] {
    description.components(separatedBy: "\n").compactMap { line in
      let trimmed = line.trimmingCharacters(in: .whitespaces)
      guard trimmed.hasPrefix(imageMarker) else { return nil }
      let filename = trimmed.dropFirst(imageMarker.count).trimmingCharacters(in: .whitespaces)
      return isValidImageFilename(filename) ? filename : nil
    }
  }

  /// The description with image-marker lines removed, leaving the note text.
  public static func strippingImages(_ description: String) -> String {
    description.components(separatedBy: "\n")
      .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix(imageMarker) }
      .joined(separator: "\n")
  }

  public static func url(forImage filename: String, recordId: UUID, root: URL = directory) -> URL {
    directory(forRecordId: recordId, root: root).appending(path: filename)
  }

  @discardableResult
  public static func store(
    _ data: Data, fileExtension: String, recordId: UUID, root: URL = directory
  ) throws -> URL {
    let directory = directory(forRecordId: recordId, root: root)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let ext = fileExtension.trimmingCharacters(in: .whitespacesAndNewlines)
    let url = directory.appending(path: "\(UUID()).\(ext.isEmpty ? "png" : ext)")
    try data.write(to: url, options: .atomic)
    return url
  }

  /// Marker filenames are opaque tokens; anything that could escape the record
  /// directory is ignored rather than resolved.
  public static func isValidImageFilename(_ filename: String) -> Bool {
    !filename.isEmpty && !filename.contains("/") && !filename.contains("\\")
      && filename != "." && filename != ".."
  }
}
