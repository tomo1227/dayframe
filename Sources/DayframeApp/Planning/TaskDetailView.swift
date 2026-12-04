import DayframeCore
import PhotosUI
import SwiftUI

struct TaskDetailView: View {
  @Environment(\.dismiss) private var dismiss
  @State private var draft: TaskDraft
  @State private var imageSelection: PhotosPickerItem?
  let session: EditorSession

  init(task: PlanTask, session: EditorSession) {
    _draft = State(initialValue: TaskDraft(task: task))
    self.session = session
  }

  var body: some View {
    NavigationStack {
      Form {
        TextField("Task", text: $draft.title, axis: .vertical)
          .font(DayframeStyle.japaneseBody())
          .accessibilityIdentifier("task-title")
        Toggle("Set time", isOn: $draft.hasScheduledTime)
          .accessibilityIdentifier("task-set-time")
        if draft.hasScheduledTime {
          DatePicker("Time", selection: $draft.pickerTime, displayedComponents: .hourAndMinute)
            #if os(iOS)
              .datePickerStyle(.wheel)
            #else
              .datePickerStyle(.stepperField)
            #endif
            .environment(\.timeZone, .gmt)
        }
        TextField("Notes", text: $draft.description, axis: .vertical)
          .font(DayframeStyle.japaneseBody()).lineLimit(3...8)
        Section("Attachments") {
          ForEach(TaskAttachment.imageFilenames(in: draft.description), id: \.self) { name in
            HStack(spacing: DayframeStyle.spacing / 2) {
              AttachmentThumbnail(
                recordId: session.record.id, filename: name, side: 48
              )
              Text(verbatim: name)
                .font(DayframeStyle.japaneseBody(relativeTo: .callout))
                .foregroundStyle(.secondary)
              Spacer()
              Button("Remove image", systemImage: "minus.circle") {
                removeImage(name)
              }
              .labelStyle(.iconOnly)
              .foregroundStyle(.secondary)
            }
            .padding(.vertical, 2)
          }
          HStack {
            PhotosPicker(selection: $imageSelection, matching: .images) {
              Label("Add image", systemImage: "photo")
            }
            Spacer()
            Button("Add link", systemImage: "link") {
              appendLine("https://")
            }
            .labelStyle(.titleAndIcon)
          }
        }
        Picker("Section", selection: $draft.sectionId) {
          Text("Unsectioned").tag(UUID?.none)
          ForEach(session.plan.sections) { section in
            Text(section.title).tag(Optional(section.id))
          }
        }
        .disabled(draft.task != nil)
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: cancel) }
        ToolbarItem(placement: .confirmationAction) {
          Button("Save", action: save)
            .disabled(draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
      }
    }
    .frame(idealWidth: 440, idealHeight: 480)
    .onChange(of: imageSelection) { loadImage() }
  }

  /// Appends a note line, keeping the description free of a leading blank.
  private func appendLine(_ line: String) {
    draft.description += (draft.description.isEmpty ? "" : "\n") + line
  }

  private func loadImage() {
    guard let item = imageSelection else { return }
    let recordId = session.record.id
    Task { @MainActor in
      if let data = try? await item.loadTransferable(type: Data.self) {
        let ext = item.supportedContentTypes.compactMap(\.preferredFilenameExtension).first ?? "png"
        if let url = try? TaskAttachment.store(data, fileExtension: ext, recordId: recordId) {
          appendLine("\(TaskAttachment.imageMarker)\(url.lastPathComponent)")
        }
      }
      imageSelection = nil
    }
  }

  private func removeImage(_ name: String) {
    let marker = TaskAttachment.imageMarker + name
    let lines = draft.description.components(separatedBy: "\n")
    draft.description = lines.filter { $0.trimmingCharacters(in: .whitespaces) != marker }
      .joined(separator: "\n")
  }

  private func cancel() { dismiss() }
  private func save() {
    session.reparse()
    guard let original = draft.task else { return }
    guard let task = session.plan.tasks.first(where: { $0.id == original.id }) else {
      session.error = String(
        localized: "This item changed on another device. Close the editor and try again.")
      return
    }
    session.setMarkdown(
      MarkdownEditing.replacingTask(
        task, title: draft.title, time: draft.time,
        description: draft.description, in: session.markdown))
    session.save()
    dismiss()
  }
}
