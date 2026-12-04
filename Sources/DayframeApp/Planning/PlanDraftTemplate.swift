import Foundation

enum PlanDraftTemplate: String, CaseIterable, Identifiable {
  case blank, daily, work, example

  var id: Self { self }

  var title: LocalizedStringResource {
    switch self {
    case .blank: "Date only"
    case .daily: "Morning, afternoon, evening"
    case .work: "Work priorities"
    case .example: "Example day"
    }
  }

  func body(locale: Locale) -> String {
    let sections: [LocalizedStringResource]
    switch self {
    case .blank: return ""
    case .daily: sections = ["Morning", "Afternoon", "Evening"]
    case .work: sections = ["Priorities", "Meetings", "Follow-up"]
    case .example:
      return """
        ## Morning
        - [x] 07:00 起床
        - [ ] 07:30 朝のストレッチ
          体をほぐして、一日をゆっくり始める
        - [ ] 08:00 読書

        ## Work
        - [ ] 09:00 プルリクエストをレビュー
        - [ ] 10:00 チームミーティング
          今日の優先事項を共有する
        - [ ] 13:00 Dayframeの開発
        - [ ] 16:00 ドキュメントを整理
        - 気になったアイデアをメモする

        ## Evening
        - [ ] 18:00 ボルダリング
        - [ ] 20:00 夕食
        - [ ] 22:00 一日を振り返る
          今日よかったことを3つ書く

        """
    }
    return sections.map { section in
      var section = section
      section.locale = locale
      return "## \(String(localized: section))\n"
    }.joined(separator: "\n")
  }
}
