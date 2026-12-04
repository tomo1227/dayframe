import Foundation

public struct StoryEntry: Identifiable, Equatable, Sendable {
  public let id: String
  public let title: String
  public let description: String
  public internal(set) var section: String?
  public let time: String?
  public let isReminder: Bool
  public let startsReminderGroup: Bool
  public let isCompleted: Bool
  public let isCode: Bool
  public internal(set) var height: Double
}
