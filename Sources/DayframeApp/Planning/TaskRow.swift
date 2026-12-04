import DayframeCore
import SwiftUI

struct TaskRow: View {
  /// Position of this row on the group's timetable rail.
  enum RailSegment {
    case none
    case solo
    case start
    case middle
    case end
  }

  static let railLaneWidth: CGFloat = 12

  @Environment(\.dynamicTypeSize) private var typeSize
  @ScaledMetric(relativeTo: .callout) private var timeWidth = 56.0
  @ScaledMetric(relativeTo: .callout) private var tickOffset = 20.0
  let task: PlanTask
  let sectionTitle: String?
  let session: EditorSession
  let edit: (PlanTask) -> Void
  let openDetail: (PlanTask) -> Void
  var rail: RailSegment = .none

  private var isSelected: Bool { session.selection?.contains(task.id) == true }

  var body: some View {
    Group {
      if typeSize.isAccessibilitySize {
        VStack(alignment: .leading, spacing: 12) {
          HStack {
            if session.isSelecting {
              selectionButton
            } else {
              if let time = task.scheduledTime {
                Text(time).font(.callout.monospacedDigit()).foregroundStyle(.secondary)
              }
              Spacer()
              TaskCompletionButton(task: task, session: session)
            }
          }
          TaskContent(task: task, sectionTitle: sectionTitle, recordId: session.record.id)
        }
        .padding(.vertical, 12)
      } else {
        HStack(alignment: .top, spacing: DayframeStyle.spacing) {
          if session.isSelecting {
            selectionButton
          } else {
            Text(task.scheduledTime ?? "")
              .font(.callout.monospacedDigit())
              .foregroundStyle(.secondary)
              .frame(width: timeWidth, alignment: .leading)
              .padding(.top, 12)
            TaskCompletionButton(task: task, session: session)
              .padding(.leading, Self.railLaneWidth)
          }
          TaskContent(task: task, sectionTitle: sectionTitle, recordId: session.record.id)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 12)
        }
        .overlay(alignment: .topLeading) {
          if !session.isSelecting {
            railOverlay
          }
        }
      }
    }
    .contextMenu {
      if !session.isSelecting {
        Button("Edit task", systemImage: "pencil", action: editTask)
        Button("Delete task", systemImage: "trash", role: .destructive, action: delete)
      }
    }
    .swipeActions(edge: .leading, allowsFullSwipe: false) {
      if !session.isSelecting {
        Button("Edit task", systemImage: "pencil", action: editTask)
      }
    }
    .swipeActions {
      if !session.isSelecting {
        Button("Delete task", systemImage: "trash", role: .destructive, action: delete)
      }
    }
    .contentShape(Rectangle())
    .onTapGesture {
      if session.isSelecting {
        session.toggleSelection(task)
      } else {
        openDetail(task)
      }
    }
    .accessibilityAddTraits(session.isSelecting ? [.isButton] : [])
    .accessibilityAction {
      if !session.isSelecting { openDetail(task) }
    }
    .accessibilityLabel(
      session.isSelecting
        ? Text(
          "\(isSelected ? String(localized: "Deselect task") : String(localized: "Select task")), \(task.title)"
        )
        : Text("\(String(localized: "Open task details")), \(task.title)")
    )
  }

  /// Replaces the time and completion controls while selection mode is on.
  private var selectionButton: some View {
    Button(
      isSelected ? "Deselect task" : "Select task",
      systemImage: isSelected ? "checkmark.circle.fill" : "circle",
      action: { session.toggleSelection(task) }
    )
    .labelStyle(.iconOnly).font(.title3)
    .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
    .frame(minWidth: 44, minHeight: 44)
    .buttonStyle(.plain)
    .accessibilityLabel(
      Text(
        "\(isSelected ? String(localized: "Deselect task") : String(localized: "Select task")), \(task.title)"
      ))
  }

  /// The vertical timetable line runs from the first tick to the last; each
  /// row contributes one segment so adjacent rows join into a continuous rail.
  private var railOverlay: some View {
    RailOverlay(
      segment: rail, laneCenterX: timeWidth + DayframeStyle.spacing + Self.railLaneWidth / 2,
      tickOffset: tickOffset)
  }

  private func editTask() { edit(task) }
  private func delete() { session.delete([task]) }
}

private struct RailOverlay: View {
  @Environment(\.colorScheme) private var scheme
  let segment: TaskRow.RailSegment
  let laneCenterX: CGFloat
  let tickOffset: CGFloat

  var body: some View {
    GeometryReader { proxy in
      let stroke = DayframeStyle.rail(in: scheme)
      ZStack(alignment: .topLeading) {
        if let line = lineHeight(in: proxy.size.height) {
          Rectangle().fill(stroke)
            .frame(width: 1.5, height: line)
            .offset(x: laneCenterX - 0.75, y: lineTop(in: proxy.size.height))
        }
        if segment != .none {
          Rectangle().fill(stroke)
            .frame(width: TaskRow.railLaneWidth, height: 1.5)
            .offset(x: laneCenterX - TaskRow.railLaneWidth / 2, y: tickOffset - 0.75)
        }
      }
    }
    .allowsHitTesting(false)
  }

  private func lineHeight(in height: CGFloat) -> CGFloat? {
    switch segment {
    case .none: return nil
    case .solo: return nil
    case .start: return height - tickOffset
    case .middle: return height
    case .end: return tickOffset
    }
  }

  private func lineTop(in height: CGFloat) -> CGFloat {
    segment == .start ? tickOffset : 0
  }
}
