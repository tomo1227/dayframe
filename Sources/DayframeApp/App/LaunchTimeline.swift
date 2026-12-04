import SwiftUI

struct LaunchTimeline: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    let x = rect.minX + rect.width * 0.16
    let top = rect.minY + rect.height * 0.1
    let bottom = rect.maxY - rect.height * 0.1
    path.move(to: CGPoint(x: x, y: top))
    path.addLine(to: CGPoint(x: x, y: bottom))
    for fraction in [0.1, 0.5, 0.9] {
      let y = rect.minY + rect.height * fraction
      path.addEllipse(in: CGRect(x: x - 2, y: y - 2, width: 4, height: 4))
      path.move(to: CGPoint(x: x + 10, y: y))
      path.addLine(to: CGPoint(x: rect.maxX - 2, y: y))
    }
    return path
  }
}
