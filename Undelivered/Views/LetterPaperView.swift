import SwiftUI

/// The letter on paper. Each solved group restores its own line, in the letter's order;
/// lines not yet restored are faded smudges.
struct LetterPaperView: View {
    let letter: Letter
    let revealed: Set<String>
    var highlight: String? = nil
    var showClosing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(letter.greeting)
                .font(Theme.hand(20))
                .foregroundStyle(Theme.ink)
            ForEach(letter.groups) { group in
                if revealed.contains(group.id) {
                    Text(group.line)
                        .font(Theme.hand(17))
                        .foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4)
                                .fill(Theme.tier(group.tier).opacity(highlight == group.id ? 0.16 : 0))
                        )
                        .padding(.horizontal, -4)
                        .transition(.opacity)
                } else {
                    Smudge()
                }
            }
            if showClosing {
                Text(letter.closing)
                    .font(Theme.hand(18))
                    .foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.top, 4)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.line, lineWidth: 1.5))
    }
}

/// Placeholder for a line still lost under water damage.
private struct Smudge: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Capsule()
                .fill(Theme.ink.opacity(0.07))
                .frame(height: 9)
            Capsule()
                .fill(Theme.ink.opacity(0.07))
                .frame(width: 150, height: 9)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("A line not restored yet")
    }
}
