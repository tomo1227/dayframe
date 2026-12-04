import DayframeCore
import DayframeExport
import SwiftUI

#if os(iOS)
  import Photos
#endif

struct ExportView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.locale) private var locale
  @AppStorage("preferredStoryTemplate") private var preferredTemplate: StoryTemplate = .editorial
  @State private var options: StoryOptions
  @State private var renderedOptions: StoryOptions?
  @State private var page: StoryPage?
  @State private var url: URL?
  #if os(iOS)
    @State private var shareURL: URL?
    @State private var savedToPhotos = false
    @State private var showingFullscreenPreview = false
  #else
    @State private var document: PNGDocument?
    @State private var showingFileExporter = false
    @State private var previewWindow: NSWindow?
  #endif
  @State private var saving = false
  @State private var error: String?
  @State private var showingError = false
  let plan: DailyPlan
  let markdown: String

  init(plan: DailyPlan, markdown: String) {
    self.plan = plan
    self.markdown = markdown
    var initial = StoryOptions()
    initial.includedSections = Set(plan.sections.map(\.id))
    _options = State(initialValue: initial)
  }

  var body: some View {
    NavigationStack {
      ScrollView {
        ViewThatFits(in: .horizontal) {
          HStack(alignment: .top, spacing: 40) {
            preview
            settings.frame(minWidth: 300)
          }.frame(minWidth: 640)
          VStack(spacing: 32) {
            preview
            settings
          }
        }
        .padding(DayframeStyle.margin)
      }
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { Button("Done", action: close) }
        ToolbarItemGroup(placement: .primaryAction) {
          saveButton
            .accessibilityIdentifier("save-story-image")
            .disabled(!canExport || saving)
          ShareLink(items: shareItems) {
            Label("Share", systemImage: "square.and.arrow.up")
          }
          .disabled(!canExport)
        }
      }
      #if os(iOS)
        .fullScreenCover(isPresented: $showingFullscreenPreview) {
          if let page, let renderedOptions {
            StoryFullscreenPreview(plan: plan, page: page, options: renderedOptions) {
              showingFullscreenPreview = false
            }
          }
        }
        .alert("Saved to Photos", isPresented: $savedToPhotos) {
          Button("OK", role: .cancel) {}
        }
      #else
        .fileExporter(
          isPresented: $showingFileExporter, document: document, contentType: .png,
          defaultFilename: "Dayframe.png", onCompletion: receiveSave
        )
      #endif
      .alert("Unable to export", isPresented: $showingError) {
      } message: {
        Text(error ?? "")
      }
      .onAppear { options.apply(preferredTemplate) }
      .onChange(of: options.template) {
        preferredTemplate = options.template
        options.apply(options.template)
      }
      .task(id: options) { await render() }
    }
    .frame(idealWidth: 780, idealHeight: 780)
  }

  private var shareItems: [URL] {
    #if os(iOS)
      shareURL.map { [$0] } ?? []
    #else
      url.map { [$0] } ?? []
    #endif
  }

  private var canExport: Bool {
    renderedOptions == options && url != nil && !shareItems.isEmpty
  }

  private var saveButton: some View {
    #if os(iOS)
      Button(
        saving ? "Saving image…" : "Save to Photos",
        systemImage: "square.and.arrow.down", action: saveToPhotos)
    #else
      Button(
        saving ? "Saving image…" : "Save PNG", systemImage: "square.and.arrow.down", action: savePNG
      )
      .disabled(showingFileExporter)
    #endif
  }

  private var preview: some View {
    let matchesRatio = renderedOptions?.aspectRatio == options.aspectRatio
    return Button(action: openFullscreenPreview) {
      StoryPreview(
        plan: plan, page: matchesRatio ? page : nil,
        options: matchesRatio ? renderedOptions ?? options : options)
    }
    .buttonStyle(.plain)
    .accessibilityLabel("Open full-screen preview")
    .accessibilityIdentifier("open-story-preview")
    .disabled(!canExport)
  }

  private func openFullscreenPreview() {
    guard canExport else { return }
    #if os(iOS)
      showingFullscreenPreview = true
    #else
      guard let page, let renderedOptions else { return }
      let window =
        previewWindow
        ?? NSWindow(
          contentRect: NSRect(x: 0, y: 0, width: 540, height: 720),
          styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
      window.title = String(localized: "Story preview")
      window.collectionBehavior = .fullScreenPrimary
      window.isReleasedWhenClosed = false
      window.contentView = NSHostingView(
        rootView: StoryFullscreenPreview(plan: plan, page: page, options: renderedOptions) {
          [weak window] in window?.close()
        }
        .environment(\.locale, locale))
      previewWindow = window
      if !window.isVisible { window.center() }
      window.makeKeyAndOrderFront(nil)
      if !window.styleMask.contains(.fullScreen) { window.toggleFullScreen(nil) }
    #endif
  }

  private var settings: some View {
    VStack(alignment: .leading, spacing: DayframeStyle.spacing) {
      Picker("Aspect ratio", selection: $options.aspectRatio) {
        ForEach(StoryAspectRatio.allCases) { ratio in
          Text(verbatim: ratio.rawValue).tag(ratio)
        }
      }
      .pickerStyle(.menu)
      .accessibilityIdentifier("story-aspect-ratio")
      ExportTextSizes(options: $options)
      ExportOptions(plan: plan, options: $options)
    }
  }

  private func render() async {
    do { try await Task.sleep(for: .milliseconds(150)) } catch { return }
    do {
      let renderOptions = options
      let newPage = StoryLayout.page(for: plan, options: renderOptions, markdown: markdown)
      let newURL = try StoryRenderer.export(
        plan: plan, page: newPage, options: renderOptions, locale: locale)
      #if os(iOS)
        let newShareURL = try await StoryRenderer.exportHEIC(fromPNG: newURL)
        try Task.checkCancellation()
        shareURL = newShareURL
      #endif
      url = newURL
      page = newPage
      renderedOptions = renderOptions
    } catch {
      if !Task.isCancelled { report(error) }
    }
  }
  #if os(iOS)
    private func saveToPhotos() {
      guard canExport, !saving, let url else { return }
      saving = true
      Task {
        defer { saving = false }
        do {
          let authorization = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
          guard authorization == .authorized else {
            throw CocoaError(
              .fileWriteNoPermission,
              userInfo: [
                NSLocalizedDescriptionKey: String(
                  localized: "Allow Dayframe to add photos in Settings, then try again.")
              ])
          }
          let data = try await StoryRenderer.heic(fromPNG: url)
          try await PHPhotoLibrary.shared().performChanges { @Sendable in
            let resourceOptions = PHAssetResourceCreationOptions()
            resourceOptions.contentType = .heic
            resourceOptions.originalFilename = "Dayframe.heic"
            PHAssetCreationRequest.forAsset()
              .addResource(with: .photo, data: data, options: resourceOptions)
          }
          savedToPhotos = true
        } catch { report(error) }
      }
    }
  #else
    private func savePNG() {
      guard canExport, !saving, !showingFileExporter, let url else { return }
      saving = true
      Task {
        defer { saving = false }
        do {
          document = try await PNGDocument(contentsOf: url)
          showingFileExporter = true
        } catch { report(error) }
      }
    }

    private func receiveSave(_ result: Result<URL, Error>) {
      if case .failure(let error) = result { report(error) }
    }
  #endif

  private func close() { dismiss() }
  private func report(_ error: Error) {
    self.error = error.localizedDescription
    showingError = true
  }
}
