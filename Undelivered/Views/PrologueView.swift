import SwiftUI

/// First launch: four lines set up the sack, then the player opens it.
struct PrologueView: View {
    let onDone: () -> Void
    @State private var step = 0

    /// Written out: private stored properties would make the synthesized init file-private.
    init(onDone: @escaping () -> Void) {
        self.onDone = onDone
    }

    private let lines: [LocalizedStringKey] = [
        "Larkhaven Post Office closed in the winter of 1979.",
        "In 2026, builders found a sack behind the sorting-room wall.",
        "Three hundred letters. Not one was ever delivered.",
        "You're the new postmaster. Better late than never.",
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text("LARKHAVEN, 2026")
                .font(Theme.label(12))
                .tracking(2)
                .foregroundStyle(Theme.postRed)
            Spacer()
            ForEach(lines.indices, id: \.self) { index in
                Text(lines[index])
                    .font(Theme.hand(24))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(step > index ? 1 : 0)
                    .offset(y: step > index ? 0 : 10)
            }
            Spacer()
            Button {
                advance()
            } label: {
                Text(step >= lines.count ? "Open the sack" : "Continue")
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.paper.ignoresSafeArea())
        .onAppear {
            #if DEBUG
            if DebugFlags.screenshotMode {
                step = lines.count
                return
            }
            #endif
            withAnimation(.easeOut(duration: 0.7)) { step = 1 }
        }
    }

    private func advance() {
        if step >= lines.count {
            Track.prologueFinished()
            onDone()
        } else {
            withAnimation(.easeOut(duration: 0.5)) { step += 1 }
        }
    }
}
