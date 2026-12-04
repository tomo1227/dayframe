import SwiftUI

extension ReorderDifference.Destination {
  /// Moves the sourced items within `items`, leaving everything else in place.
  /// The destination's collection identifier is ignored: callers validate that
  /// a drag stayed inside one collection before applying the move.
  func apply<Items>(moving sources: [ItemID], to items: inout Items)
  where Items: RangeReplaceableCollection, Items.Element: Identifiable, Items.Element.ID == ItemID {
    let relocated = sources.compactMap { sourceID in items.first { $0.id == sourceID } }
    let sourceIDs = Set(sources)
    items.removeAll { sourceIDs.contains($0.id) }
    switch position {
    case .before(let followingID):
      let insertionPoint = items.firstIndex { $0.id == followingID } ?? items.endIndex
      items.insert(contentsOf: relocated, at: insertionPoint)
    case .end:
      items.append(contentsOf: relocated)
    }
  }
}
