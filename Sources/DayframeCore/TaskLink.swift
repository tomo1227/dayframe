import Foundation

public enum TaskLink {
  public static func normalizedURL(_ value: String) -> URL? {
    let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty, trimmed.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else {
      return nil
    }
    let candidate = URLComponents(string: trimmed)?.scheme == nil ? "https://\(trimmed)" : trimmed
    guard let components = URLComponents(string: candidate),
      ["http", "https"].contains(components.scheme?.lowercased() ?? ""),
      let url = components.url, let host = url.host,
      components.port.map({ (1...65535).contains($0) }) ?? true
    else { return nil }
    let validHost =
      host.lowercased() == "localhost"
      || host.contains(":")
      || host.range(
        of: #"^(?:[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.)+[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.?$"#,
        options: [.regularExpression, .caseInsensitive]) != nil
    return validHost ? url : nil
  }
}
