import Testing

@testable import DayframeCore

struct TaskLinkTests {
  @Test(arguments: [
    ("example.com", "https://example.com"),
    (" https://example.com/path?q=value#section ", "https://example.com/path?q=value#section"),
    ("http://localhost:8080", "http://localhost:8080"),
    ("https://[::1]", "https://[::1]"),
    ("https://例え.jp", "https://xn--r8jz45g.jp"),
  ])
  func normalizesWebAddresses(input: (String, String)) {
    #expect(TaskLink.normalizedURL(input.0)?.absoluteString == input.1)
  }

  @Test(arguments: [
    "", "   ", "not a link", "example", "https://", "ftp://example.com",
    "javascript:alert(1)", "https://example..com", "https://-example.com",
    "https://example.com:99999", "https://exa mple.com", "https://example.com\n@note text",
  ])
  func rejectsInvalidWebAddresses(input: String) {
    #expect(TaskLink.normalizedURL(input) == nil)
  }
}
