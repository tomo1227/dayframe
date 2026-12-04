import DayframeExport
import SwiftUI

struct ExportTextSizes: View {
  @Binding var options: StoryOptions

  var body: some View {
    VStack(alignment: .leading, spacing: DayframeStyle.spacing) {
      sizeControl(
        "Task text size", value: $options.textScale, in: StoryOptions.textScaleRange,
        identifier: "story-task-text-size")
      sizeControl(
        "Date heading size", value: $options.dateScale, in: StoryOptions.dateScaleRange,
        identifier: "story-date-heading-size")
    }
  }

  private func sizeControl(
    _ title: LocalizedStringKey, value: Binding<Double>, in range: ClosedRange<Double>,
    identifier: String
  ) -> some View {
    let format = FloatingPointFormatStyle<Double>.Percent.percent.precision(.fractionLength(0))
    func reset() { value.wrappedValue = StoryOptions.defaultScale }

    return VStack(alignment: .leading, spacing: DayframeStyle.spacing) {
      LabeledContent {
        Text(value.wrappedValue, format: format)
          .accessibilityIdentifier("\(identifier)-value")
      } label: {
        Text(title)
      }
      .contentShape(Rectangle())
      .onTapGesture(count: 2, perform: reset)
      .help("Double-click the size to reset it")

      Slider(value: value, in: range, step: 0.05) { Text(title) }
        .accessibilityValue(value.wrappedValue.formatted(format))
        .accessibilityIdentifier(identifier)
        .accessibilityAction(named: Text("Reset to default"), reset)
    }
  }
}
