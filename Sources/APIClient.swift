import Foundation

struct APIClient {
    var baseURL = URL(string: ProcessInfo.processInfo.environment["XLEARNING_API_BASE_URL"] ?? "http://127.0.0.1:8000")!

    func capture(sourceURL: String?, rawText: String?, userNote: String?, captureDevice: CaptureDevice) async throws -> CaptureResponse {
        let payload = CaptureRequest(
            sourceURL: sourceURL,
            rawText: rawText,
            userNote: userNote,
            captureDevice: captureDevice
        )
        return try await request(path: "/capture", method: "POST", body: payload, responseType: CaptureResponse.self)
    }

    func fetchNotes() async throws -> [NoteSummary] {
        try await request(path: "/notes", method: "GET", responseType: [NoteSummary].self)
    }

    func fetchNote(sourceItemId: String) async throws -> NoteSummary {
        try await request(path: "/notes/source/\(sourceItemId)", method: "GET", responseType: NoteSummary.self)
    }

    func fetchJob(jobId: String) async throws -> JobStatusResponse {
        try await request(path: "/jobs/\(jobId)", method: "GET", responseType: JobStatusResponse.self)
    }

    func fetchReviewCards() async throws -> [ReviewCard] {
        let response = try await request(path: "/review/today", method: "GET", responseType: ReviewTodayResponse.self)
        return response.cards
    }

    func submitReview(flashcardID: String, rating: ReviewRating) async throws -> ReviewSubmissionResponse {
        try await request(
            path: "/review/\(flashcardID)",
            method: "POST",
            body: ReviewSubmissionRequest(rating: rating),
            responseType: ReviewSubmissionResponse.self
        )
    }

    func fetchStreak() async throws -> StreakResponse {
        try await request(path: "/streak", method: "GET", responseType: StreakResponse.self)
    }

    private func request<Response: Decodable>(
        path: String,
        method: String,
        responseType: Response.Type
    ) async throws -> Response {
        try await request(path: path, method: method, body: Optional<String>.none, responseType: responseType)
    }

    private func request<Body: Encodable, Response: Decodable>(
        path: String,
        method: String,
        body: Body?,
        responseType: Response.Type
    ) async throws -> Response {
        var request = URLRequest(url: baseURL.appendingPathComponent(path))
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body {
            request.httpBody = try JSONEncoder.apiEncoder.encode(body)
        }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        guard 200..<300 ~= http.statusCode else {
            let message = String(data: data, encoding: .utf8) ?? "HTTP \(http.statusCode)"
            throw APIError.server(message)
        }
        return try JSONDecoder.apiDecoder.decode(responseType, from: data)
    }
}

enum APIError: LocalizedError {
    case invalidResponse
    case server(String)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "The server returned an invalid response."
        case .server(let message):
            return message
        }
    }
}

extension JSONEncoder {
    static let apiEncoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.keyEncodingStrategy = .convertToSnakeCase
        return encoder
    }()
}

extension JSONDecoder {
    static let apiDecoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }()
}
