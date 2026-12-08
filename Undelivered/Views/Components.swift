import SwiftUI

/// One card on the table: a typed address label.
struct CardTile: View {
    let text: String
    let selected: Bool
    let blotted: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? Theme.kraft : Theme.card)
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(selected ? Theme.ink : Theme.line, lineWidth: selected ? 2 : 1.5)
                if blotted {
                    InkBlot()
                }
                Text(text)
                    .font(Theme.tile(16))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .padding(.horizontal, 4)
            }
            .frame(height: 64)
            .offset(y: selected ? -2 : 0)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(blotted ? "Ink-blotted card, \(text)" : text)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// A soft ink stain behind a blotted card's letters.
struct InkBlot: View {
    var body: some View {
        ZStack {
            Ellipse()
                .fill(Theme.ink.opacity(0.22))
                .frame(width: 50, height: 38)
                .offset(x: 6, y: 3)
                .blur(radius: 6)
            Circle()
                .fill(Theme.ink.opacity(0.18))
                .frame(width: 16, height: 16)
                .offset(x: -20, y: -13)
                .blur(radius: 3)
        }
        .allowsHitTesting(false)
    }
}

/// Stamps left on this letter: red when unused, dashed outline when spent.
struct StampsRow: View {
    let count: Int
    let total: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<max(total, count), id: \.self) { index in
                let filled = index < count
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(filled ? Theme.postRed : Color.clear)
                    .frame(width: 15, height: 19)
                    .overlay(
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .strokeBorder(filled ? Theme.postRedDark : Theme.kraftDark,
                                          style: StrokeStyle(lineWidth: 1.5, dash: filled ? [] : [2, 2]))
                    )
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) stamps left")
    }
}

/// Wax seal on a solved group; the dots give its difficulty.
struct WaxSeal: View {
    let tier: Int

    var body: some View {
        ZStack {
            Circle().fill(Theme.tier(tier))
            Circle()
                .strokeBorder(Color.white.opacity(0.35), lineWidth: 1.5)
                .padding(4)
            HStack(spacing: 2) {
                ForEach(0..<max(1, min(tier, 4)), id: \.self) { _ in
                    Circle()
                        .fill(Color.white.opacity(0.9))
                        .frame(width: 4, height: 4)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Difficulty \(tier) of 4")
    }
}

/// A solved group under the letter: seal, category, its four words.
struct SolvedStrip: View {
    let group: LetterGroup

    var body: some View {
        HStack(spacing: 10) {
            WaxSeal(tier: group.tier)
                .frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(group.title.uppercased())
                    .font(Theme.label(12))
                    .tracking(1.2)
                    .foregroundStyle(Theme.quiet)
                Text(group.cards.joined(separator: " · "))
                    .font(Theme.ui(15, .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .stroke(Theme.tier(group.tier).opacity(0.6), lineWidth: 1.5)
        )
        .accessibilityElement(children: .combine)
    }
}

/// Round red postmark.
struct Postmark: View {
    let top: String
    let bottom: String

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(Theme.postRed, lineWidth: 2.5)
            Circle()
                .strokeBorder(Theme.postRed.opacity(0.7), lineWidth: 1)
                .padding(6)
            VStack(spacing: 3) {
                Text(top)
                    .font(Theme.label(10))
                Rectangle()
                    .fill(Theme.postRed)
                    .frame(width: 54, height: 1.5)
                Text(bottom)
                    .font(Theme.label(10))
                    .multilineTextAlignment(.center)
            }
            .foregroundStyle(Theme.postRed)
        }
        .frame(width: 100, height: 100)
        .opacity(0.9)
        .accessibilityElement(children: .combine)
    }
}

/// Small envelope glyph for the sack list.
struct EnvelopeIcon: View {
    let delivered: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(delivered ? Theme.card : Theme.kraft)
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .stroke(Theme.kraftDark, lineWidth: 1.2)
            FlapShape()
                .stroke(Theme.kraftDark, lineWidth: 1.2)
            if delivered {
                Circle()
                    .strokeBorder(Theme.postRed, lineWidth: 1.5)
                    .frame(width: 14, height: 14)
                    .offset(x: 9, y: 5)
            }
        }
        .frame(width: 40, height: 28)
        .accessibilityHidden(true)
    }
}

struct FlapShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 2, y: rect.minY + 2))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.midY + 2))
        path.addLine(to: CGPoint(x: rect.maxX - 2, y: rect.minY + 2))
        return path
    }
}

/// Side-to-side shake for a wrong seal.
struct Shake: GeometryEffect {
    var amount: CGFloat = 8
    var shakesPerUnit: CGFloat = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: amount * sin(animatableData * .pi * shakesPerUnit), y: 0))
    }
}
