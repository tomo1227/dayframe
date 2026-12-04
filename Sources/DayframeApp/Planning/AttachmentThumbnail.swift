import CoreGraphics
import DayframeCore
import ImageIO
import SwiftUI

/// Loads an attachment image off the main thread and shows it as a rounded
/// thumbnail, with a placeholder while loading or when the file is missing.
struct AttachmentThumbnail: View {
  let recordId: UUID
  let filename: String
  var side: CGFloat = 48

  @State private var image: CGImage?

  var body: some View {
    Group {
      if let image {
        Image(decorative: image, scale: 2)
          .resizable()
          .aspectRatio(contentMode: .fill)
      } else {
        Rectangle().fill(.quaternary)
      }
    }
    .frame(width: side, height: side)
    .clipShape(.rect(cornerRadius: 8))
    .task(id: filename) {
      image = await Self.loadImage(recordId: recordId, filename: filename)
    }
  }

  /// Runs off the main actor; nonisolated async functions execute on the
  /// global concurrent executor.
  private nonisolated static func loadImage(recordId: UUID, filename: String) async -> CGImage? {
    let url = TaskAttachment.url(forImage: filename, recordId: recordId)
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
    let options =
      [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceThumbnailMaxPixelSize: 320,
        kCGImageSourceCreateThumbnailWithTransform: true,
      ] as CFDictionary
    return CGImageSourceCreateThumbnailAtIndex(
      source, 0, options)
  }
}
