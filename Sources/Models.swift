import Foundation

enum CaptureDevice: String, Codable, CaseIterable {
    case mac
    case iphone
    case shortcut
    case browser
    case unknown
}

enum ReviewRating: String, Codable, CaseIterable, Identifiable {
    case again
    case hard
    case good
    case easy

    var id: String { rawValue }

    var title: String {
        switch self {
        case .again: "Again"
        case .hard: "Hard"
        case .good: "Good"
        case .easy: "Easy"
        }
    }
}

enum CardType: String, Codable, CaseIterable {
    case concept
    case tradeoff
    case scenario
    case unknown

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = try container.decode(String.self)
        self = CardType(rawValue: rawValue) ?? .unknown
    }
}

struct CaptureRequest: Encodable {
    let sourceURL: String?
    let rawText: String?
    let userNote: String?
    let captureDevice: CaptureDevice
}

struct CaptureResponse: Decodable {
    let sourceItemId: String
    let jobId: String
    let status: String
}

struct NoteSummary: Decodable, Identifiable {
    let id: String
    let sourceItemId: String
    let title: String
    let questionType: String
    let originalQuestion: String?
    let chainExplanation: [String]
    let shortAnswer: String
    let tags: [String]
    let whyItMatters: String
    let confidenceScore: Double
    let needsEdit: Bool
    let createdAt: Date
}

struct JobStatusResponse: Decodable {
    let id: String
    let sourceItemId: String
    let provider: String
    let status: String
    let attemptCount: Int
    let errorMessage: String?
    let queuedAt: Date
    let processedAt: Date?
}

struct StreakResponse: Decodable {
    let currentStreak: Int
}

struct ReviewCard: Decodable, Identifiable {
    let flashcardId: String
    let knowledgeNoteId: String
    let noteTitle: String
    let prompt: String
    let answer: String
    let cardType: CardType
    let dueAt: Date
    let tags: [String]

    var id: String { flashcardId }
}

struct ReviewTodayResponse: Decodable {
    let cards: [ReviewCard]
}

struct ReviewSubmissionRequest: Encodable {
    let rating: ReviewRating
}

struct ReviewSubmissionResponse: Decodable {
    let flashcardId: String
    let rating: ReviewRating
    let nextDueAt: Date
    let interval: Int
    let ease: Double
}
