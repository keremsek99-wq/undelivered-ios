import SwiftUI

/// One letter on the table: restore its lines by sealing the four groups.
struct GameView: View {
    let letterID: String
    let preset: GamePreset
    let onDelivered: () -> Void

    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.dismiss) private var dismiss
    @State private var board: Board?
    @State private var toast: LocalizedStringKey?
    @State private var toastID = 0
    @State private var shakes: CGFloat = 0
    @State private var showOutOfStamps = false
    @State private var lastSealed: String?
    @State private var startedAt = Date()

    init(letterID: String, preset: GamePreset = .none, onDelivered: @escaping () -> Void) {
        self.letterID = letterID
        self.preset = preset
        self.onDelivered = onDelivered
    }

    var body: some View {
        ZStack {
            Theme.paper.ignoresSafeArea()
            if let board {
                content(board)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear(perform: start)
        .sheet(isPresented: $showOutOfStamps) {
            OutOfStampsSheet(onStamp: takeSpareStamp, onRestart: restart)
                .presentationDetents([.height(320)])
                .interactiveDismissDisabled()
        }
    }

    // MARK: - Layout

    private func content(_ board: Board) -> some View {
        VStack(spacing: 12) {
            topBar(board)
            ScrollView {
                VStack(spacing: 8) {
                    LetterPaperView(letter: board.letter, revealed: board.revealed, highlight: lastSealed)
                    ForEach(board.solvedGroups) { group in
                        SolvedStrip(group: group)
                            .transition(.scale(scale: 0.9).combined(with: .opacity))
                    }
                }
            }
            .scrollIndicators(.hidden)
            grid(board)
                .modifier(Shake(animatableData: shakes))
                .overlay(alignment: .top) { toastView.offset(y: -22) }
            controls(board)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private func topBar(_ board: Board) -> some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Theme.card, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back to the sack")
            VStack(alignment: .leading, spacing: 1) {
                Text("To \(board.letter.to)")
                    .font(Theme.title(19))
                    .foregroundStyle(Theme.ink)
                Text("From \(board.letter.from) · \(board.letter.date)")
                    .font(Theme.body(13))
                    .foregroundStyle(Theme.quiet)
            }
            Spacer(minLength: 0)
            StampsRow(count: board.stamps, total: Board.startingStamps)
        }
        .padding(.top, 4)
    }

    private func grid(_ board: Board) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
            ForEach(board.order, id: \.self) { card in
                CardTile(text: board.label(for: card),
                         selected: board.selected.contains(card),
                         blotted: board.isBlotted(card)) {
                    tap(card)
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: board.order)
    }

    private func controls(_ board: Board) -> some View {
        HStack(spacing: 10) {
            Button {
                shuffle()
            } label: {
                Image(systemName: "shuffle")
                    .font(.system(size: 18, weight: .semibold))
            }
            .buttonStyle(SecondaryButtonStyle())
            .frame(width: 64)
            .accessibilityLabel("Shuffle")
            Button("Clear") {
                clearSelection()
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(board.selected.isEmpty)
            Button("Seal") {
                seal()
            }
            .buttonStyle(PrimaryButtonStyle(height: 52))
            .disabled(board.selected.count != 4)
        }
    }

    @ViewBuilder
    private var toastView: some View {
        if let toast {
            Text(toast)
                .font(Theme.ui(16))
                .foregroundStyle(Theme.card)
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Theme.ink, in: Capsule())
                .transition(.opacity.combined(with: .scale(scale: 0.9)))
                .accessibilityAddTraits(.isStaticText)
        }
    }

    // MARK: - Actions

    private func start() {
        guard board == nil, let letter = LetterPack.shared.letter(id: letterID) else { return }
        var next: Board
        if let saved = progress.savedRun(for: letterID) {
            next = Board(letter: letter, saved: saved)
        } else {
            next = Board(letter: letter)
            Track.letterStarted(letterID)
        }
        startedAt = Date()
        #if DEBUG
        applyPreset(&next)
        #endif
        board = next
        if next.isOutOfStamps {
            showOutOfStamps = true
        }
    }

    private func tap(_ card: String) {
        guard var next = board else { return }
        guard next.toggle(card) else { return }
        Haptics.pick()
        board = next
    }

    private func clearSelection() {
        guard var next = board else { return }
        next.clearSelection()
        board = next
    }

    private func shuffle() {
        guard var next = board else { return }
        next.shuffle()
        board = next
        progress.save(next.saved)
    }

    private func seal() {
        guard var next = board else { return }
        let picked = next.selected
        switch next.seal() {
        case .correct(let group):
            Haptics.sealed()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) {
                board = next
                lastSealed = group.id
            }
            Track.groupSealed(letter: next.letter.id, group: group.id, tier: group.tier, mistakes: next.mistakes)
            if next.isFinished {
                finish(next)
            } else {
                progress.save(next.saved)
            }
        case .oneAway:
            Haptics.oneAway()
            missed(next, picked: picked, oneAway: true)
        case .wrong:
            Haptics.wrong()
            missed(next, picked: picked, oneAway: false)
        case .alreadyTried:
            showToast("Already tried")
        case .outOfStamps:
            showOutOfStamps = true
        case .needFour, .finished:
            break
        }
    }

    private func missed(_ next: Board, picked: Set<String>, oneAway: Bool) {
        board = next
        withAnimation(.linear(duration: 0.4)) { shakes += 1 }
        if oneAway { showToast("One away…") }
        Track.guessWrong(letter: next.letter.id, cards: picked, oneAway: oneAway)
        progress.save(next.saved)
        if next.isOutOfStamps {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                showOutOfStamps = true
            }
        }
    }

    private func finish(_ finished: Board) {
        let seconds = Int(Date().timeIntervalSince(startedAt))
        progress.deliver(finished.letter.id)
        Track.letterDelivered(letter: finished.letter.id, seconds: seconds, mistakes: finished.mistakes)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            onDelivered()
        }
    }

    /// Placeholder for the rewarded ad that comes after the 05.01.2027 gate.
    private func takeSpareStamp() {
        guard var next = board else { return }
        next.addStamp()
        board = next
        progress.save(next.saved)
        Track.outOfStamps(letter: next.letter.id, choice: "stamp")
        showOutOfStamps = false
    }

    private func restart() {
        guard let letter = board?.letter else { return }
        Track.outOfStamps(letter: letter.id, choice: "restart")
        progress.clearRun(letter.id)
        board = Board(letter: letter)
        lastSealed = nil
        startedAt = Date()
        showOutOfStamps = false
    }

    private func showToast(_ text: LocalizedStringKey, sticky: Bool = false) {
        toastID += 1
        let id = toastID
        withAnimation(.easeOut(duration: 0.2)) { toast = text }
        guard !sticky else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            if toastID == id {
                withAnimation(.easeIn(duration: 0.2)) { toast = nil }
            }
        }
    }

    #if DEBUG
    /// CI screenshot states, driven by launch arguments (see UndeliveredApp).
    private func applyPreset(_ next: inout Board) {
        let groups = next.letter.groups
        switch preset {
        case .none:
            break
        case .midway:
            for group in groups.prefix(2) {
                next.clearSelection()
                group.cards.forEach { next.toggle($0) }
                _ = next.seal()
            }
            lastSealed = groups.dropFirst().first?.id
        case .solved(let ids):
            for id in ids {
                guard let group = next.letter.group(id: id) else { continue }
                next.clearSelection()
                group.cards.forEach { next.toggle($0) }
                _ = next.seal()
            }
            lastSealed = ids.last
        case .oneAway:
            guard groups.count >= 2 else { return }
            next.clearSelection()
            groups[0].cards.prefix(3).forEach { next.toggle($0) }
            next.toggle(groups[1].cards[0])
            _ = next.seal()
            showToast("One away…", sticky: true)
        case .outOfStamps:
            next.debugSetStamps(0)
        }
    }
    #endif
}

private struct OutOfStampsSheet: View {
    let onStamp: () -> Void
    let onRestart: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Text("Out of stamps")
                .font(Theme.title(26))
                .foregroundStyle(Theme.ink)
            Text("Every wrong guess costs a stamp. Your restored lines stay where they are.")
                .font(Theme.body(16))
                .foregroundStyle(Theme.quiet)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("Take a spare stamp") {
                onStamp()
            }
            .buttonStyle(PrimaryButtonStyle(height: 56))
            Button("Start the letter again") {
                onRestart()
            }
            .buttonStyle(SecondaryButtonStyle())
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.paper.ignoresSafeArea())
    }
}
