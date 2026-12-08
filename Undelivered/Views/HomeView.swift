import SwiftUI

/// Screen presets for CI screenshots; `.none` in normal play.
enum GamePreset: Hashable {
    case none
    /// The first two groups sealed.
    case midway
    /// These group ids sealed, in order.
    case solved([String])
    case oneAway
    case outOfStamps
}

enum Route: Hashable {
    case letter(String, GamePreset)
    case delivered(String, fresh: Bool)
}

/// The post office: the next letter in the sack, and every letter by chapter.
struct HomeView: View {
    @EnvironmentObject private var progress: ProgressStore
    @State private var path: [Route]
    @State private var showPrologue: Bool
    private let pack = LetterPack.shared

    init(initialRoutes: [Route] = [], forcePrologue: Bool = false) {
        _path = State(initialValue: initialRoutes)
        _showPrologue = State(initialValue: forcePrologue)
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    header
                    nextCard
                    sack
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 24)
            }
            .background(Theme.paper.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .letter(let id, let preset):
                    GameView(letterID: id, preset: preset) {
                        path = [.delivered(id, fresh: true)]
                    }
                case .delivered(let id, let fresh):
                    DeliveredView(letterID: id, fresh: fresh) {
                        path = []
                    }
                }
            }
        }
        .tint(Theme.ink)
        .onAppear {
            if !progress.data.seenPrologue && path.isEmpty && !DebugFlags.screenshotMode {
                showPrologue = true
            }
        }
        .fullScreenCover(isPresented: $showPrologue) {
            PrologueView {
                progress.markPrologueSeen()
                showPrologue = false
            }
        }
    }

    private var deliveredCount: Int {
        pack.letters.filter { progress.isDelivered($0.id) }.count
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("LARKHAVEN POST OFFICE")
                .font(Theme.label(12))
                .tracking(2)
                .foregroundStyle(Theme.postRed)
            Text("Undelivered")
                .font(Theme.title(40))
                .foregroundStyle(Theme.ink)
            Text("\(deliveredCount) of \(pack.letters.count) letters delivered")
                .font(Theme.body(16))
                .foregroundStyle(Theme.quiet)
        }
    }

    @ViewBuilder
    private var nextCard: some View {
        if let next = progress.next(in: pack) {
            let inProgress = progress.savedRun(for: next.id) != nil
            VStack(spacing: 16) {
                EnvelopeCard(letter: next)
                Button(inProgress ? "Keep restoring" : "Open the letter") {
                    path.append(.letter(next.id, .none))
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Text("The sack is empty, for now.")
                    .font(Theme.title(22))
                    .foregroundStyle(Theme.ink)
                Text("More letters turn up with the next chapter.")
                    .font(Theme.body(16))
                    .foregroundStyle(Theme.quiet)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private var sack: some View {
        let nextID = progress.next(in: pack)?.id
        return VStack(alignment: .leading, spacing: 18) {
            Text("THE SACK")
                .font(Theme.label(12))
                .tracking(2)
                .foregroundStyle(Theme.quiet)
            ForEach(pack.chapters, id: \.self) { chapter in
                VStack(alignment: .leading, spacing: 8) {
                    Text("Chapter \(chapter)")
                        .font(Theme.title(20))
                        .foregroundStyle(Theme.ink)
                    ForEach(pack.letters(in: chapter)) { letter in
                        SackRow(letter: letter,
                                delivered: progress.isDelivered(letter.id),
                                isNext: letter.id == nextID) {
                            if progress.isDelivered(letter.id) {
                                path.append(.delivered(letter.id, fresh: false))
                            } else if letter.id == nextID {
                                path.append(.letter(letter.id, .none))
                            }
                        }
                    }
                }
            }
        }
    }
}

/// The next letter, drawn as an envelope.
private struct EnvelopeCard: View {
    let letter: Letter

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.kraft)
            FlapShape()
                .fill(Theme.kraftDark.opacity(0.18))
            FlapShape()
                .stroke(Theme.kraftDark.opacity(0.7), lineWidth: 1.5)
            VStack(alignment: .leading, spacing: 4) {
                Spacer()
                Text("To \(letter.to)")
                    .font(Theme.hand(26))
                    .foregroundStyle(Theme.ink)
                Text("From \(letter.from) · \(letter.date)")
                    .font(Theme.body(15))
                    .foregroundStyle(Theme.ink.opacity(0.75))
            }
            .padding(20)
            stamp
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(16)
        }
        .frame(height: 190)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Letter to \(letter.to) from \(letter.from), \(letter.date)")
    }

    private var stamp: some View {
        ZStack {
            Rectangle()
                .fill(Theme.card)
                .frame(width: 52, height: 64)
            Rectangle()
                .fill(Theme.postRed)
                .frame(width: 40, height: 52)
            Text("1979")
                .font(Theme.label(10))
                .foregroundStyle(Theme.card)
        }
        .rotationEffect(.degrees(4))
    }
}

private struct SackRow: View {
    let letter: Letter
    let delivered: Bool
    let isNext: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                EnvelopeIcon(delivered: delivered)
                VStack(alignment: .leading, spacing: 2) {
                    Text("From \(letter.from) to \(letter.to)")
                        .font(Theme.body(17, .semibold))
                        .foregroundStyle(Theme.ink)
                    Text(letter.date)
                        .font(Theme.body(14))
                        .foregroundStyle(Theme.quiet)
                }
                Spacer(minLength: 0)
                status
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(delivered || isNext ? 1 : 0.55)
        }
        .buttonStyle(.plain)
        .disabled(!delivered && !isNext)
    }

    @ViewBuilder
    private var status: some View {
        if delivered {
            Text("DELIVERED")
                .font(Theme.label(11))
                .foregroundStyle(Theme.postRed)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.postRed, lineWidth: 1.5))
                .rotationEffect(.degrees(-4))
        } else if isNext {
            Text("Next")
                .font(Theme.ui(14))
                .foregroundStyle(Theme.postRed)
        } else {
            Image(systemName: "envelope.fill")
                .foregroundStyle(Theme.kraftDark)
                .accessibilityLabel("Sealed")
        }
    }
}
