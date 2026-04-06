import AppKit
import Combine
import Foundation

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    @Published var captureURL = ""
    @Published var captureText = ""
    @Published var captureNote = ""
    @Published var captureState: LoadState = .idle
    @Published var latestGeneratedNote: NoteSummary?
    @Published var inboxItems: [NoteSummary] = []
    @Published var reviewCards: [ReviewCard] = []
    @Published var selectedReviewCardIndex = 0
    @Published var reviewSessionTotal = 0
    @Published var reviewSessionReviewedCount = 0
    @Published var sessionStats: SessionStats?
    @Published var isAnswerRevealed = false
    @Published var currentStreak: Int = 0

    struct SessionStats: Equatable {
        var reviewed: Int = 0
        var byRating: [ReviewRating: Int] = [
            .again: 0, .hard: 0, .good: 0, .easy: 0
        ]

        func summaryText() -> String {
            let easy = byRating[.easy, default: 0]
            let good = byRating[.good, default: 0]
            let hard = byRating[.hard, default: 0]
            let again = byRating[.again, default: 0]
            var parts: [String] = ["\(reviewed) reviewed"]
            if easy > 0 { parts.append("\(easy) easy") }
            if good > 0 { parts.append("\(good) good") }
            if hard > 0 { parts.append("\(hard) hard") }
            if again > 0 { parts.append("\(again) again") }
            return parts.joined(separator: " · ")
        }
    }

    func clearSessionStats() {
        sessionStats = nil
        clearPersistedReviewSession()
    }

    func revealAnswer() {
        isAnswerRevealed = true
    }

    @Published var lastError: String?

    let api = APIClient()

    var pendingReviewCount: Int {
        reviewCards.count
    }

    var currentReviewCard: ReviewCard? {
        guard reviewCards.indices.contains(selectedReviewCardIndex) else { return nil }
        return reviewCards[selectedReviewCardIndex]
    }

    var reviewCardPositionText: String {
        guard !reviewCards.isEmpty else { return "0 / 0" }

        let total = max(reviewSessionTotal, reviewCards.count)
        let position = min(reviewSessionReviewedCount + selectedReviewCardIndex + 1, total)
        return "\(position) / \(total)"
    }

    var canGoToNextReviewCard: Bool {
        selectedReviewCardIndex < reviewCards.count - 1
    }

    var canGoToPreviousReviewCard: Bool {
        selectedReviewCardIndex > 0
    }

    private init() {
        restoreReviewSessionMeta()
        Task {
            await bootstrap()
        }
    }

    func bootstrap() async {
        await autofillFromClipboard()
        await refreshAll()
    }

    func prepareQuickCapture() async {
        captureState = .idle
        latestGeneratedNote = nil
        clearCaptureFields()
        await autofillFromClipboard()
    }

    func refreshAll() async {
        async let notes: Void = refreshInbox()
        async let reviews: Void = refreshReviewCards()
        async let streak: Void = refreshStreak()
        _ = await (notes, reviews, streak)
    }

    func refreshStreak() async {
        do {
            let response = try await api.fetchStreak()
            currentStreak = response.currentStreak
        } catch {
            lastError = error.localizedDescription
        }
    }

    func autofillFromClipboard() async {
        guard let text = NSPasteboard.general.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else {
            return
        }
        if !text.starts(with: "http"), captureText.isEmpty {
            captureText = text
        }
    }

    func clearCaptureFields() {
        captureURL = ""
        captureText = ""
        captureNote = ""
    }

    func submitCapture() async {
        captureState = .loading
        defer {
            if case .loading = captureState {
                captureState = .idle
            }
        }

        do {
            let response = try await api.capture(
                sourceURL: captureURL.nilIfEmpty,
                rawText: captureText.nilIfEmpty,
                userNote: captureNote.nilIfEmpty,
                captureDevice: .mac
            )
            captureState = .success("Saved. Generating answer...")
            latestGeneratedNote = try await waitForGeneratedNote(
                sourceItemId: response.sourceItemId,
                jobId: response.jobId
            )
            captureState = .idle
            await refreshAll()
        } catch {
            captureState = .failure(error.localizedDescription)
            lastError = error.localizedDescription
        }
    }

    func resetCaptureComposer() {
        latestGeneratedNote = nil
        captureState = .idle
        clearCaptureFields()
    }

    // Returns to compose with the typed text still intact
    func backToCompose() {
        latestGeneratedNote = nil
        captureState = .idle
    }

    func refreshInbox() async {
        do {
            inboxItems = try await api.fetchNotes()
        } catch {
            lastError = error.localizedDescription
        }
    }

    func refreshReviewCards() async {
        do {
            let fetchedCards = try await api.fetchReviewCards()
            if let restoredCards = restoredCards(from: fetchedCards) {
                reviewCards = restoredCards
                if let selectedID = persistedSelectedCardID,
                   let restoredIndex = reviewCards.firstIndex(where: { $0.flashcardId == selectedID }) {
                    selectedReviewCardIndex = restoredIndex
                } else {
                    selectedReviewCardIndex = min(selectedReviewCardIndex, max(0, reviewCards.count - 1))
                }
            } else {
                beginNewReviewSession(with: fetchedCards)
            }
        } catch {
            lastError = error.localizedDescription
        }
    }

    func submitReview(_ rating: ReviewRating) async {
        guard let card = currentReviewCard else { return }
        do {
            isAnswerRevealed = false
            _ = try await api.submitReview(flashcardID: card.flashcardId, rating: rating)

            if sessionStats == nil {
                sessionStats = SessionStats()
            }
            sessionStats?.reviewed += 1
            sessionStats?.byRating[rating, default: 0] += 1
            reviewSessionReviewedCount += 1

            if selectedReviewCardIndex < reviewCards.count {
                reviewCards.remove(at: selectedReviewCardIndex)
                if selectedReviewCardIndex >= reviewCards.count {
                    selectedReviewCardIndex = max(0, reviewCards.count - 1)
                }
            }

            if reviewCards.isEmpty {
                clearPersistedReviewSession()
            } else {
                persistReviewSession()
            }
        } catch {
            lastError = error.localizedDescription
        }
    }

    func goToNextReviewCard() {
        guard canGoToNextReviewCard else { return }
        selectedReviewCardIndex += 1
        persistReviewSession()
    }

    func goToPreviousReviewCard() {
        guard canGoToPreviousReviewCard else { return }
        selectedReviewCardIndex -= 1
        persistReviewSession()
    }

    private func waitForGeneratedNote(sourceItemId: String, jobId: String) async throws -> NoteSummary {
        for _ in 0..<15 {
            let job = try await api.fetchJob(jobId: jobId)
            if job.status == "completed" {
                let note = try await api.fetchNote(sourceItemId: sourceItemId)
                clearCaptureFields()
                return note
            }
            if job.status == "failed" {
                throw APIError.server(job.errorMessage ?? "Processing failed.")
            }
            try await Task.sleep(for: .seconds(1))
        }
        throw APIError.server("Generation timed out. Check History in a moment.")
    }
}

private extension AppModel {
    static let reviewSessionPendingIDsKey = "review_session_pending_ids"
    static let reviewSessionReviewedCountKey = "review_session_reviewed_count"
    static let reviewSessionTotalKey = "review_session_total"
    static let reviewSessionSelectedIDKey = "review_session_selected_id"

    var persistedSelectedCardID: String? {
        UserDefaults.standard.string(forKey: Self.reviewSessionSelectedIDKey)
    }

    func beginNewReviewSession(with fetchedCards: [ReviewCard]) {
        reviewCards = fetchedCards
        selectedReviewCardIndex = 0
        reviewSessionReviewedCount = 0
        reviewSessionTotal = fetchedCards.count

        if fetchedCards.isEmpty {
            clearPersistedReviewSession()
        } else {
            persistReviewSession()
        }
    }

    func restoredCards(from fetchedCards: [ReviewCard]) -> [ReviewCard]? {
        let defaults = UserDefaults.standard
        let pendingIDs = defaults.array(forKey: Self.reviewSessionPendingIDsKey) as? [String] ?? []
        guard !pendingIDs.isEmpty else { return nil }

        let byID = Dictionary(uniqueKeysWithValues: fetchedCards.map { ($0.flashcardId, $0) })
        let restored = pendingIDs.compactMap { byID[$0] }
        guard !restored.isEmpty else { return nil }

        reviewSessionReviewedCount = defaults.integer(forKey: Self.reviewSessionReviewedCountKey)
        reviewSessionTotal = max(defaults.integer(forKey: Self.reviewSessionTotalKey), restored.count)
        return restored
    }

    func restoreReviewSessionMeta() {
        let defaults = UserDefaults.standard
        reviewSessionReviewedCount = defaults.integer(forKey: Self.reviewSessionReviewedCountKey)
        reviewSessionTotal = defaults.integer(forKey: Self.reviewSessionTotalKey)
    }

    func persistReviewSession() {
        let defaults = UserDefaults.standard
        defaults.set(reviewCards.map(\.flashcardId), forKey: Self.reviewSessionPendingIDsKey)
        defaults.set(reviewSessionReviewedCount, forKey: Self.reviewSessionReviewedCountKey)
        defaults.set(reviewSessionTotal, forKey: Self.reviewSessionTotalKey)
        if reviewCards.indices.contains(selectedReviewCardIndex) {
            defaults.set(reviewCards[selectedReviewCardIndex].flashcardId, forKey: Self.reviewSessionSelectedIDKey)
        } else {
            defaults.removeObject(forKey: Self.reviewSessionSelectedIDKey)
        }
    }

    func clearPersistedReviewSession() {
        reviewSessionTotal = 0
        reviewSessionReviewedCount = 0
        selectedReviewCardIndex = 0

        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: Self.reviewSessionPendingIDsKey)
        defaults.removeObject(forKey: Self.reviewSessionReviewedCountKey)
        defaults.removeObject(forKey: Self.reviewSessionTotalKey)
        defaults.removeObject(forKey: Self.reviewSessionSelectedIDKey)
    }
}

enum LoadState: Equatable {
    case idle
    case loading
    case success(String)
    case failure(String)
}

private extension String {
    var nilIfEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
