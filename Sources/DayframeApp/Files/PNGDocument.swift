import SwiftUI
import UniformTypeIdentifiers

struct PNGDocument: FileDocument {
  static var readableContentTypes: [UTType] { [.png] }
  var data: Data
  @concurrent
  nonisolated init(contentsOf url: URL) async throws {
    data = try Data(contentsOf: url)
  }
  init(configuration: ReadConfiguration) throws {
    guard let data = configuration.file.regularFileContents else {
      throw CocoaError(.fileReadCorruptFile)
    }
    self.data = data
  }
  func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
    FileWrapper(regularFileWithContents: data)
  }
}
