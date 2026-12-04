import DayframeCore
import SwiftUI

/// Renders a task description: note text with tappable links, plus a thumbnail
/// per `@image` attachment line.
struct TaskNoteView: View {
  let description: String
  let recordId: UUID

  private var noteText: String { TaskAttachment.strippingImages(description) }
  private var imageNames: [String] { TaskAttachment.imageFilenames(in: description) }

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      if !noteText.isEmpty {
        Text(linked: noteText)
          .font(DayframeStyle.japaneseBody(relativeTo: .callout))
          .foregroundStyle(.secondary)
      }
      if !imageNames.isEmpty {
        HStack(spacing: DayframeStyle.spacing / 2) {
          ForEach(imageNames, id: \.self) { name in
            AttachmentThumbnail(recordId: recordId, filename: name)
          }
        }
      }
    }
  }
}

extension Text {
  fileprivate init(linked text: String) {
    self.init(Self.attributedString(linkingURLsIn: text))
  }

  private static func attributedString(linkingURLsIn text: String) -> AttributedString {
    var attributed = AttributedString(text)
    guard
      let detector = try? NSDataDetector(
        types: NSTextCheckingResult.CheckingType.link.rawValue)
    else { return attributed }
    let range = NSRange(text.startIndex..., in: text)
    for match in detector.matches(in: text, range: range) {
      guard let url = match.url, match.range.length > 0,
        let range = Range(match.range, in: attributed)
      else { continue }
      attributed[range].link = url
    }
    return attributed
  }
}
