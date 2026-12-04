import Foundation

enum PlanIdentity {
  static func preserve(in plan: inout DailyPlan, previous: DailyPlan) {
    var sectionIds = [UUID?](repeating: nil, count: plan.sections.count)
    var matchedSections: Set<Int> = []
    match(
      old: previous.sections, new: plan.sections, key: \.title,
      matchedOldIndices: &matchedSections, result: &sectionIds)
    match(
      old: previous.sections, new: plan.sections, key: \.sourceLine,
      matchedOldIndices: &matchedSections, result: &sectionIds)
    var sectionMap: [UUID: UUID] = [:]
    for index in plan.sections.indices {
      let original = plan.sections[index].id
      let resolved = sectionIds[index] ?? original
      sectionMap[original] = resolved
      plan.sections[index].id = resolved
    }
    for index in plan.tasks.indices {
      plan.tasks[index].sectionId = plan.tasks[index].sectionId.flatMap { sectionMap[$0] }
    }
    var taskIds = [UUID?](repeating: nil, count: plan.tasks.count)
    var matchedTasks: Set<Int> = []
    match(
      old: previous.tasks, new: plan.tasks,
      key: { TaskTitleSection(title: $0.title, sectionId: $0.sectionId) },
      matchedOldIndices: &matchedTasks, result: &taskIds)
    match(
      old: previous.tasks, new: plan.tasks, key: \.title,
      matchedOldIndices: &matchedTasks, result: &taskIds)
    match(
      old: previous.tasks, new: plan.tasks,
      key: { TaskLineSection(sourceLine: $0.sourceLine, sectionId: $0.sectionId) },
      matchedOldIndices: &matchedTasks, result: &taskIds)
    for index in plan.tasks.indices {
      plan.tasks[index].id = taskIds[index] ?? plan.tasks[index].id
    }
  }

  private static func match<Element: Identifiable, Key: Hashable>(
    old: [Element], new: [Element], key: (Element) -> Key,
    matchedOldIndices: inout Set<Int>, result: inout [UUID?]
  ) where Element.ID == UUID {
    var oldIndicesByKey: [Key: [Int]] = [:]
    for (index, element) in old.enumerated() {
      oldIndicesByKey[key(element), default: []].append(index)
    }

    var nextIndexByKey: [Key: Int] = [:]
    for newIndex in new.indices where result[newIndex] == nil {
      let lookup = key(new[newIndex])
      guard let oldIndices = oldIndicesByKey[lookup] else { continue }
      var cursor = nextIndexByKey[lookup, default: 0]
      while cursor < oldIndices.count, matchedOldIndices.contains(oldIndices[cursor]) {
        cursor += 1
      }
      guard cursor < oldIndices.count else {
        nextIndexByKey[lookup] = cursor
        continue
      }
      let oldIndex = oldIndices[cursor]
      matchedOldIndices.insert(oldIndex)
      result[newIndex] = old[oldIndex].id
      nextIndexByKey[lookup] = cursor + 1
    }
  }

  private struct TaskTitleSection: Hashable {
    let title: String
    let sectionId: UUID?
  }

  private struct TaskLineSection: Hashable {
    let sourceLine: Int
    let sectionId: UUID?
  }
}
