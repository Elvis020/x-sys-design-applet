import SwiftUI

struct ReviewView: View {
    @EnvironmentObject private var appModel: AppModel
    @EnvironmentObject private var windowRouter: WindowRouter
    @Environment(\.openWindow) private var openWindow

    @State private var showSummary = false

    var body: some View {
        ZStack {
            Color.dsBg.ignoresSafeArea()

            if let card = appModel.currentReviewCard {
                FlashcardView(card: card)
                    .id(card.flashcardId)
                    .transition(.asymmetric(
                        insertion: .move(edge: .trailing).combined(with: .opacity),
                        removal:   .move(edge: .leading).combined(with: .opacity)
                    ))
            } else if showSummary, let stats = appModel.sessionStats {
                SessionSummaryView(stats: stats) {
                    appModel.clearSessionStats()
                    showSummary = false
                }
            } else {
                EmptyDeckView()
            }
        }
        .padding(24)
        .animation(.spring(response: 0.36, dampingFraction: 0.84), value: appModel.currentReviewCard?.flashcardId)
        .task { await appModel.refreshReviewCards() }
        .onChange(of: appModel.reviewCards.count) { _, newCount in
            if newCount == 0 && appModel.sessionStats != nil {
                showSummary = true
            }
        }
        .windowRouting(windowRouter: windowRouter, openWindow: openWindow)
        .focusable()
        .onKeyPress(.space) {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                appModel.revealAnswer()
            }
            return .handled
        }
        .onKeyPress(keys: ["1", "2", "3", "4"]) { keyPress in
            guard appModel.isAnswerRevealed else { return .ignored }
            if let keyChar = keyPress.characters.first,
               let index = Int(String(keyChar)) {
                let rating = ReviewRating.allCases[index - 1]
                Task { await appModel.submitReview(rating) }
            }
            return .handled
        }
    }
}

private struct SessionSummaryView: View {
    let stats: AppModel.SessionStats
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Text("session complete")
                .font(.dsDisplay)
                .foregroundStyle(Color.dsPrimary)
            Text(stats.summaryText())
                .font(.dsBody)
                .foregroundStyle(Color.dsSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                onDismiss()
            }
        }
    }
}


// MARK: – Flashcard
private struct FlashcardView: View {
    @EnvironmentObject private var appModel: AppModel
    let card: ReviewCard

    private var showsAnswer: Bool { appModel.isAnswerRevealed }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Deck counter
            HStack(alignment: .center) {
                Text("\(appModel.reviewCards.count) remaining")
                    .font(.dsCaption)
                    .foregroundStyle(Color.dsSecondary)
                
                Spacer()
                
                CardTypeBadge(cardType: card.cardType)
            }

            // Note title
            Text(card.noteTitle)
                .font(.dsTitle)
                .foregroundStyle(Color.dsPrimary)

            // Prompt card
            VStack(alignment: .leading, spacing: 8) {
                Text("prompt")
                    .font(.dsLabel)
                    .foregroundStyle(Color.dsAccent)
                Text(card.prompt)
                    .font(.dsBody)
                    .foregroundStyle(Color.dsPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .dsCard()

            // Answer card (slides in on reveal)
            if showsAnswer {
                VStack(alignment: .leading, spacing: 8) {
                    Text("answer")
                        .font(.dsLabel)
                        .foregroundStyle(Color.dsSuccess)
                    Text(card.answer)
                        .font(.dsBody)
                        .foregroundStyle(Color.dsPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .dsCard()
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            Spacer()

            // Action area
            if showsAnswer {
                RatingButtons()
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                revealButton
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: showsAnswer)
    }

    private var revealButton: some View {
        Button {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.82)) {
                appModel.revealAnswer()
            }
        } label: {
            HStack {
                Text("reveal answer")
                    .font(.dsLabel)
                    .foregroundStyle(Color.dsAccent)
                Spacer()
                Text("space")
                    .font(.dsCaption)
                    .foregroundStyle(Color.dsSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(Color.dsAccent.opacity(0.10))
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(Color.dsAccent.opacity(0.22), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: – Rating buttons
private struct RatingButtons: View {
    @EnvironmentObject private var appModel: AppModel

    private let keyHints = ["1", "2", "3", "4"]

    var body: some View {
        HStack(spacing: 7) {
            ForEach(Array(ReviewRating.allCases.enumerated()), id: \.element) { index, rating in
                Button {
                    Task { await appModel.submitReview(rating) }
                } label: {
                    VStack(spacing: 4) {
                        Text(rating.title.lowercased())
                            .font(.dsLabel)
                            .foregroundStyle(rating.accentColor)
                        Text(keyHints[index])
                            .font(.dsCaption)
                            .foregroundStyle(Color.dsSecondary.opacity(0.6))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(rating.accentColor.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: – Empty state
private struct EmptyDeckView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("all clear")
                .font(.dsDisplay)
                .foregroundStyle(Color.dsPrimary)
            Text("no cards due · check back later")
                .font(.dsCaption)
                .foregroundStyle(Color.dsSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
    }
}

// MARK: – Rating colors
private extension ReviewRating {
    var accentColor: Color {
        switch self {
        case .again: return Color.dsError
        case .hard:  return Color.dsSecondary
        case .good:  return Color.dsSuccess
        case .easy:  return Color.dsAccent
        }
    }
}

// MARK: – Card type badge
private struct CardTypeBadge: View {
    let cardType: CardType
    
    private var color: Color {
        switch cardType {
        case .concept: return Color.dsSecondary
        case .tradeoff: return Color.dsAccent
        case .scenario: return Color.dsSuccess
        case .unknown: return Color.dsSecondary
        }
    }
    
    var body: some View {
        Text(cardType.rawValue.uppercased())
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(color.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
    }
}
