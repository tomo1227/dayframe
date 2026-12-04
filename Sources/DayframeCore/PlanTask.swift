import Foundation

public struct PlanTask: Identifiable, Equatable, Sendable, Codable {
  public var id: UUID
  public var dayId: UUID
  public var sectionId: UUID?
  public var title: String
  public var description: String
  public var links: [String] = []
  public var scheduledTime: String?
  public var isCompleted: Bool
  public var sortOrder: Int
  public var sourceLine: Int

  init(
    id: UUID, dayId: UUID, sectionId: UUID?, title: String, description: String,
    links: [String] = [], scheduledTime: String?, isCompleted: Bool, sortOrder: Int,
    sourceLine: Int
  ) {
    self.id = id
    self.dayId = dayId
    self.sectionId = sectionId
    self.title = title
    self.description = description
    self.links = links
    self.scheduledTime = scheduledTime
    self.isCompleted = isCompleted
    self.sortOrder = sortOrder
    self.sourceLine = sourceLine
  }

  private enum CodingKeys: String, CodingKey {
    case id, dayId, sectionId, title, description, links, scheduledTime, isCompleted, sortOrder,
      sourceLine
  }

  public init(from decoder: Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    id = try container.decode(UUID.self, forKey: .id)
    dayId = try container.decode(UUID.self, forKey: .dayId)
    sectionId = try container.decodeIfPresent(UUID.self, forKey: .sectionId)
    title = try container.decode(String.self, forKey: .title)
    description = try container.decode(String.self, forKey: .description)
    links = try container.decodeIfPresent([String].self, forKey: .links) ?? []
    scheduledTime = try container.decodeIfPresent(String.self, forKey: .scheduledTime)
    isCompleted = try container.decode(Bool.self, forKey: .isCompleted)
    sortOrder = try container.decode(Int.self, forKey: .sortOrder)
    sourceLine = try container.decode(Int.self, forKey: .sourceLine)
  }
}
