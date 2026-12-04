import DayframeCore
import PhotosUI
import SwiftUI

struct TaskDetailView: View {
  @Environment(\.dismiss) private var dismiss
  @State private var draft: TaskDraft
  @State private var imageNames: [String]
  @State private var imageSelection: PhotosPickerItem?
  @State private var imageLoadFailed = false
  let session: EditorSession

  init(task: PlanTask, session: EditorSession) {
    var draft = TaskDraft(task: task)
    draft.description = TaskAttachment.strippingImages(task.description)
    _draft = State(initialValue: draft)
    _imageNames = State(initialValue: TaskAttachment.imageFilenames(in: task.description))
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
        Section {
          TextField("Notes", text: $draft.description, axis: .vertical)
            .font(DayframeStyle.japaneseBody()).lineLimit(3...8)
            .accessibilityIdentifier("task-detail-notes")
          Button("Add link", systemImage: "link", action: addLink)
        }
        Section("Attachments") {
          ForEach(imageNames, id: \.self) { name in
            HStack(spacing: DayframeStyle.spacing / 2) {
              AttachmentThumbnail(
                recordId: session.record.id, filename: name, side: 48
              )
              Text(verbatim: name)
                .font(DayframeStyle.japaneseBody(relativeTo: .callout))
                .foregroundStyle(.secondary)
              Spacer()
              Button("Remove image", systemImage: "minus.circle") {
                imageNames.removeAll { $0 == name }
              }
              .buttonStyle(.borderless)
              .labelStyle(.iconOnly)
              .foregroundStyle(.secondary)
            }
            .padding(.vertical, 2)
          }
          PhotosPicker(selection: $imageSelection, matching: .images) {
            Label("Add image", systemImage: "photo")
          }
        }
        Picker("Section", selection: $draft.sectionId) {
          Text("Unsectioned").tag(UUID?.none)
          ForEach(session.plan.sections) { section in
            Text(section.title).tag(Optional(section.id))
          }
        }
        .accessibilityIdentifier("task-section")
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
    .task(id: imageSelection) { await loadImage() }
    .alert("Unable to add image", isPresented: $imageLoadFailed) {
    }
  }

  private func addLink() {
    draft.description += draft.description.isEmpty ? "https://" : "\nhttps://"
  }

  private func loadImage() async {
    guard let item = imageSelection else { return }
    defer {
      if imageSelection == item { imageSelection = nil }
    }
    do {
      let data = try await item.loadTransferable(type: Data.self)
      try Task.checkCancellation()
      guard imageSelection == item else { return }
      guard let data else {
        imageLoadFailed = true
        return
      }
      let ext = item.supportedContentTypes.compactMap(\.preferredFilenameExtension).first ?? "png"
      let url = try TaskAttachment.store(data, fileExtension: ext, recordId: session.record.id)
      imageNames.append(url.lastPathComponent)
    } catch {
      if !Task.isCancelled, imageSelection == item { imageLoadFailed = true }
    }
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
    let section = session.plan.sections.first { $0.id == draft.sectionId }
    guard draft.sectionId == nil || section != nil else {
      session.error = String(
        localized: "This item changed on another device. Close the editor and try again.")
      return
    }
    let imageLines = imageNames.map { TaskAttachment.imageMarker + $0 }
    let noteLines = draft.description.isEmpty ? [] : [draft.description]
    session.setMarkdown(
      MarkdownEditing.replacingTask(
        task, title: draft.title, time: draft.time,
        description: (noteLines + imageLines).joined(separator: "\n"),
        section: section, plan: session.plan, in: session.markdown))
    session.save()
    dismiss()
  }
}
