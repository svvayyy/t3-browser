import SwiftUI

enum Trick: String {
    case kickflip, treFlip
    var landed: String { self == .kickflip ? "Landed it." : "Tre flip. Clean." }
}

/// Pops a picture of the page off the ground, spins it, and lands it. The page itself stays put underneath.
struct TrickView: View {
    let trick: Trick
    let page: NSImage
    let done: () -> Void
    private static let length = 0.95
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation) { context in
            let time = min(context.date.timeIntervalSince(start) / Self.length, 1)
            let air = sin(.pi * min(time / 0.86, 1))
            let spin = min(time / 0.82, 1)
            let turn = 360 * (spin < 0.5 ? 2 * spin * spin : 1 - pow(-2 * spin + 2, 2) / 2)
            let squash = time > 0.86 ? sin((time - 0.86) / 0.14 * .pi) * 0.03 : 0
            ZStack {
                Theme.canvas
                Ellipse().fill(.black.opacity(0.35 * (1 - air * 0.6))).blur(radius: 24)
                    .frame(height: 46).padding(.horizontal, 120 + air * 160).frame(maxHeight: .infinity, alignment: .bottom)
                Image(nsImage: page).resizable().scaledToFit().clipShape(.rect(cornerRadius: 10 * air))
                    .rotation3DEffect(.degrees(turn), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
                    .rotationEffect(.degrees(trick == .treFlip ? turn : 0))
                    .scaleEffect(x: 1 - air * 0.42 + squash, y: 1 - air * 0.42 - squash, anchor: .center)
                    .offset(y: -air * 70)
            }
        }
        .clipped()
        .task { try? await Task.sleep(for: .seconds(Self.length)); done() }
        .accessibilityHidden(true)
    }
}
