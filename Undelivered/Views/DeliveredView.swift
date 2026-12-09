import SwiftUI

/// The restored letter, postmarked, and what happened on the doorstep in 2026.
struct DeliveredView: View {
    let letterID: String
    let fresh: Bool
    let onDone: () -> Void

    @State private var stamped = false
    @State private var appearedAt = Date()

    init(letterID: String, fresh: Bool, onDone: @escaping () -> Void) {
        self.letterID = letterID
        self.fresh = fresh
        self.onDone = onDone
    }

    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()
            if let letter = LetterPack.shared.letter(id: letterID) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text(fresh ? "DELIVERED" : "FROM THE SACK")
                            .font(Theme.label(13))
                            .tracking(2)
                            .foregroundStyle(Theme.postRed)
                        LetterPaperView(letter: letter, revealed: Set(letter.groups.map(\.id)), showClosing: true)
                            .overlay(alignment: .topTrailing) {
                                Postmark(top: "LARKHAVEN", bottom: "47 YEARS\nLATE")
                                    .rotationEffect(.degrees(-12))
                                    .scaleEffect(stamped ? 1 : 1.8)
                                    .opacity(stamped ? 1 : 0)
                                    // Sits on the header row and the paper's edge, clear of the text.
                                    .offset(x: 10, y: -74)
                            }
                        VStack(alignment: .leading, spacing: 8) {
                            Text("LARKHAVEN, 2026")
                                .font(Theme.label(12))
                                .tracking(1.5)
                                .foregroundStyle(Theme.quiet)
                            Text(letter.delivery)
                                .font(Theme.body(17))
                                .foregroundStyle(Theme.ink)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        Button("Back to the sack") {
                            Track.letterRead(letter: letter.id,
                                             seconds: Int(Date().timeIntervalSince(appearedAt)),
                                             fresh: fresh)
                            onDone()
                        }
                        .buttonStyle(PrimaryButtonStyle())
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 52)
                    .padding(.bottom, 24)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            appearedAt = Date()
            if fresh && !DebugFlags.screenshotMode {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.55).delay(0.4)) { stamped = true }
            } else {
                stamped = true
            }
        }
    }
}
