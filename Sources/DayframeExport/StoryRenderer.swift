import DayframeCore
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

@MainActor
public enum StoryRenderer {
  public static func png(plan: DailyPlan, page: StoryPage, options: StoryOptions, locale: Locale)
    throws -> Data
  {
    let renderer = ImageRenderer(
      content: StoryCanvas(plan: plan, page: page, options: options, locale: locale))
    renderer.scale = 3
    renderer.isOpaque = true
    guard let image = renderer.cgImage else { throw CocoaError(.coderInvalidValue) }
    return try encode(image, as: .png)
  }

  @concurrent
  public nonisolated static func heic(fromPNG url: URL) async throws -> Data {
    let data = try Data(contentsOf: url)
    guard
      let source = CGImageSourceCreateWithData(data as CFData, nil),
      CGImageSourceGetType(source) == UTType.png.identifier as CFString,
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else {
      throw CocoaError(.fileReadCorruptFile)
    }
    return try encode(image, as: .heic)
  }

  @concurrent
  public nonisolated static func exportHEIC(fromPNG url: URL) async throws -> URL {
    let data = try await heic(fromPNG: url)
    try Task.checkCancellation()
    let heicURL = url.deletingPathExtension().appendingPathExtension("heic")
    try data.write(to: heicURL, options: .atomic)
    return heicURL
  }

  private nonisolated static func encode(_ image: CGImage, as type: UTType) throws -> Data {
    let data = NSMutableData()
    guard
      let destination = CGImageDestinationCreateWithData(
        data, type.identifier as CFString, 1, nil)
    else {
      throw CocoaError(.fileWriteUnknown)
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
    return data as Data
  }

  public static func export(
    plan: DailyPlan, page: StoryPage, options: StoryOptions, locale: Locale
  ) throws -> URL {
    let directory = URL.temporaryDirectory.appending(
      path: "Dayframe-\(UUID())", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    do {
      let url = directory.appending(path: "Dayframe.png")
      try png(plan: plan, page: page, options: options, locale: locale).write(
        to: url, options: .atomic)
      return url
    } catch {
      try? FileManager.default.removeItem(at: directory)
      throw error
    }
  }
}
