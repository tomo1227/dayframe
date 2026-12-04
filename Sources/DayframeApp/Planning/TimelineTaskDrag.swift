import CoreTransferable
import Foundation
import UniformTypeIdentifiers

struct TimelineTaskDrag: Codable, Identifiable, Transferable {
  let id: UUID

  static var transferRepresentation: some TransferRepresentation {
    CodableRepresentation(contentType: UTType(exportedAs: "app.dayframe.timeline-task"))
      .visibility(.ownProcess)
  }
}
