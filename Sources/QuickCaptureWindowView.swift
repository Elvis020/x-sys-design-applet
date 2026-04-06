import AppKit
import SwiftUI

// MARK: – Phase
private enum CapturePhase: Equatable {
    case compose
    case generating
    case result(String)
}

struct QuickCaptureWindowView: View {
    @EnvironmentObject private var appModel: AppModel
    @State private var showsHistory = false
    @State private var showsReview = false

    private var phase: CapturePhase {
        if let note = appModel.latestGeneratedNote { return .result(note.id) }
        switch appModel.captureState {
        case .loading, .success: return .generating
        default:                  return .compose
        }
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.dsBg.ignoresSafeArea()

            switch phase {
            case .compose:
                if showsHistory {
                    HistoryView {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            showsHistory = false
                        }
                    }
                    .transition(.opacity)
                } else if showsReview {
                    InlineReviewView {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            showsReview = false
                        }
                    }
                    .transition(.opacity)
                } else {
                    ComposeView(
                        onHistoryTap: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                showsReview = false
                                showsHistory = true
                            }
                        },
                        onReviewTap: {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                showsHistory = false
                                showsReview = true
                            }
                        }
                    )
                    .transition(.opacity)
                }
            case .generating:
                GeneratingView()
                    .transition(.opacity)
            case .result:
                if let note = appModel.latestGeneratedNote {
                    ResultView(initialNote: note)
                        .onAppear {
                            showsHistory = false
                            showsReview = false
                        }
                        .transition(.asymmetric(
                            insertion: .move(edge: .bottom).combined(with: .opacity),
                            removal: .opacity
                        ))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .animation(.spring(response: 0.38, dampingFraction: 0.86), value: phase)
    }
}

// MARK: – Compose (no inner card)
private struct ComposeView: View {
    @EnvironmentObject private var appModel: AppModel
    let onHistoryTap: () -> Void
    let onReviewTap: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("capture")
                        .font(.dsDisplay)
                        .foregroundStyle(Color.dsPrimary)
                    HStack(spacing: 7) {
                        Rectangle()
                            .fill(Color.dsAccent)
                            .frame(width: 14, height: 1)
                        Text("paste a post · learn a concept")
                            .font(.dsCaption)
                            .foregroundStyle(Color.dsSecondary)
                    }
                }

                Spacer()

                HStack(spacing: 8) {
                    if appModel.currentStreak >= 4 {
                        Text("↑\(appModel.currentStreak)")
                            .font(.dsCaption)
                            .foregroundStyle(Color.dsAccent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Color.dsAccent.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                    }

                    Button {
                        onReviewTap()
                    } label: {
                        Image(systemName: "rectangle.stack")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.dsSecondary)
                            .padding(7)
                            .background(Color.dsSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    Button {
                        onHistoryTap()
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color.dsSecondary)
                            .padding(7)
                            .background(Color.dsSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

            CaptureFormView(buttonTitle: "capture")
                .frame(maxHeight: .infinity)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct InlineReviewView: View {
    @EnvironmentObject private var appModel: AppModel
    let onBack: () -> Void
    @State private var showsAnswer = false
    @State private var showSummary = false
    @State private var pendingRating: ReviewRating?

    private let keyHints = ["1", "2", "3", "4"]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button("← back") { onBack() }
                    .font(.dsLabel)
                    .foregroundStyle(Color.dsSecondary)
                    .buttonStyle(.plain)
                Spacer()
                if appModel.currentReviewCard != nil {
                    Text(appModel.reviewCardPositionText)
                        .font(.dsCaption)
                        .foregroundStyle(Color.dsSecondary)
                        .monospacedDigit()
                }
                Spacer()
                Text("review")
                    .font(.dsCaption)
                    .foregroundStyle(Color.dsSecondary)
            }

            if let card = appModel.currentReviewCard {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(card.noteTitle)
                            .font(.mono(24, weight: .semibold))
                            .foregroundStyle(Color.dsPrimary)
                            .lineLimit(2)
                        Spacer()
                        InlineCardTypeBadge(cardType: card.cardType)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("prompt")
                            .font(.dsCaption)
                            .foregroundStyle(Color.dsAccent)
                        Text(card.prompt)
                            .font(.mono(20, weight: .medium))
                            .foregroundStyle(Color.dsPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 10)
                    .background(Color.dsSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.dsBorder, lineWidth: 1)
                    )

                    if showsAnswer {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("answer")
                                .font(.dsCaption)
                                .foregroundStyle(Color.dsSecondary)
                            Text(card.answer)
                                .font(.mono(17))
                                .foregroundStyle(Color.dsSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    Spacer()

                    if showsAnswer {
                        VStack(alignment: .leading, spacing: 8) {
                            if let pendingRating {
                                Text("saving \(pendingRating.title.lowercased())…")
                                    .font(.dsCaption)
                                    .foregroundStyle(Color.dsSecondary)
                            }

                            HStack(spacing: 8) {
                            ratingButton("again", rating: .again, hint: "1")
                            ratingButton("hard", rating: .hard, hint: "2")
                            ratingButton("good", rating: .good, hint: "3")
                            ratingButton("easy", rating: .easy, hint: "4")
                            Spacer()
                            Button {
                                appModel.goToNextReviewCard()
                            } label: {
                                Text("next →")
                                    .font(.dsLabel)
                                    .foregroundStyle(appModel.canGoToNextReviewCard ? Color.black.opacity(0.9) : Color.dsSecondary)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(appModel.canGoToNextReviewCard ? Color.dsAccent : Color.dsSurfaceHigh)
                                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(PressFeedbackButtonStyle())
                            .pointerOnHover()
                            .disabled(!appModel.canGoToNextReviewCard)
                        }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 9)
                        .background(Color.dsSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(Color.dsBorder, lineWidth: 1)
                        )
                    } else {
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                showsAnswer = true
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Text("reveal answer")
                                    .font(.dsLabel)
                                    .foregroundStyle(Color.black.opacity(0.9))
                                Spacer()
                                Text("space")
                                    .font(.dsCaption)
                                    .foregroundStyle(Color.black.opacity(0.5))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.dsAccent)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(PressFeedbackButtonStyle())
                        .pointerOnHover()
                        .keyboardShortcut(.space, modifiers: [])
                    }
                }
            } else {
                Text("no cards due right now")
                    .font(.dsBody)
                    .foregroundStyle(Color.dsSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .task { await appModel.refreshReviewCards() }
        .onChange(of: appModel.currentReviewCard?.flashcardId) { _, _ in
            showsAnswer = false
            pendingRating = nil
        }
        .onChange(of: appModel.reviewCards.count) { _, newCount in
            if newCount == 0 && appModel.sessionStats != nil {
                showSummary = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                    if showSummary {
                        appModel.clearSessionStats()
                        showSummary = false
                    }
                }
            }
        }
        .overlay {
            if showSummary, let stats = appModel.sessionStats {
                Color.dsBg.opacity(0.95)
                    .ignoresSafeArea()
                    .overlay {
                        VStack(spacing: 16) {
                            Text("session complete")
                                .font(.dsTitle)
                                .foregroundStyle(Color.dsPrimary)
                            Text(stats.summaryText())
                                .font(.dsBody)
                                .foregroundStyle(Color.dsSecondary)
                        }
                    }
            }
        }
        .overlay {
            HStack(spacing: 0) {
                Button("") { appModel.goToPreviousReviewCard() }
                    .keyboardShortcut(.leftArrow, modifiers: [])
                Button("") { appModel.goToNextReviewCard() }
                    .keyboardShortcut(.rightArrow, modifiers: [])
            }
            .opacity(0.001)
            .frame(width: 1, height: 1)
        }
        .focusable()
        .focusEffectDisabled()
        .onKeyPress(.space) {
            if !showsAnswer {
                withAnimation(.easeInOut(duration: 0.18)) {
                    showsAnswer = true
                }
            }
            return .handled
        }
        .onKeyPress(keys: ["1", "2", "3", "4"]) { keyPress in
            if let keyChar = keyPress.characters.first,
               let index = Int(String(keyChar)),
               ReviewRating.allCases.indices.contains(index - 1) {
                let rating = ReviewRating.allCases[index - 1]
                Task { await appModel.submitReview(rating) }
            }
            return .handled
        }
    }

    private func ratingButton(_ title: String, rating: ReviewRating, hint: String) -> some View {
        Button {
            guard pendingRating == nil else { return }
            withAnimation(.easeOut(duration: 0.12)) {
                pendingRating = rating
            }
            Task {
                await appModel.submitReview(rating)
                if appModel.lastError != nil {
                    withAnimation(.easeOut(duration: 0.12)) {
                        pendingRating = nil
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(title)
                    .font(.dsCaption)
                    .foregroundStyle(pendingRating == rating ? Color.black.opacity(0.9) : Color.dsPrimary)
                Text(hint)
                    .font(.dsCaption)
                    .foregroundStyle(pendingRating == rating ? Color.black.opacity(0.55) : Color.dsSecondary.opacity(0.5))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(pendingRating == rating ? Color.dsAccent : Color.dsSurface)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(pendingRating == rating ? Color.dsAccent.opacity(0.35) : Color.dsBorder, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressFeedbackButtonStyle())
        .pointerOnHover()
        .disabled(pendingRating != nil)
        .keyboardShortcut(KeyEquivalent(Character(hint)), modifiers: [])
    }
}

private struct PressFeedbackButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .opacity(configuration.isPressed ? 0.92 : 1.0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

private extension View {
    func pointerOnHover() -> some View {
        onHover { hovering in
            if hovering { NSCursor.pointingHand.set() }
            else { NSCursor.arrow.set() }
        }
    }
}

private struct HistoryView: View {
    @EnvironmentObject private var appModel: AppModel
    let onBack: () -> Void
    @State private var expandedNoteID: String?
    @State private var expandedAnswerIDs: Set<String> = []
    @State private var viewportHeight: CGFloat = 1
    @State private var contentHeight: CGFloat = 1
    @State private var scrollOffset: CGFloat = 0
    @State private var expandedDay: Date?
    @State private var didSetInitialExpandedDay = false

    private var scrollableHeight: CGFloat { max(contentHeight - viewportHeight, 1) }
    private var hasScrollableContent: Bool { contentHeight > viewportHeight + 2 }
    private var scrollProgress: CGFloat { min(max(abs(scrollOffset) / scrollableHeight, 0), 1) }
    private var thumbHeight: CGFloat {
        let ratio = viewportHeight / max(contentHeight, viewportHeight)
        return min(52, max(20, (max(40, viewportHeight - 6)) * ratio))
    }
    private var railHeight: CGFloat { max(40, viewportHeight - 6) }
    private var thumbOffset: CGFloat { scrollProgress * max(railHeight - thumbHeight, 0) }

    private var groupedNotes: [HistoryGroup] {
        let calendar = Calendar.autoupdatingCurrent
        let grouped = Dictionary(grouping: appModel.inboxItems) { note in
            calendar.startOfDay(for: note.createdAt)
        }
        return grouped
            .map { HistoryGroup(day: $0.key, notes: $0.value.sorted(by: { $0.createdAt > $1.createdAt })) }
            .sorted(by: { $0.day > $1.day })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button("← back") { onBack() }
                    .font(.dsLabel)
                    .foregroundStyle(Color.dsSecondary)
                    .buttonStyle(.plain)
                Spacer()
                Text("history")
                    .font(.dsCaption)
                    .foregroundStyle(Color.dsSecondary)
            }

            if appModel.inboxItems.isEmpty {
                Text("no saved history yet")
                    .font(.dsBody)
                    .foregroundStyle(Color.dsSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            } else {
                GeometryReader { proxy in
                    HStack(alignment: .top, spacing: 8) {
                        ScrollView(showsIndicators: false) {
                            LazyVStack(alignment: .leading, spacing: 10, pinnedViews: [.sectionHeaders]) {
                                Color.clear
                                    .frame(height: 0)
                                    .background(
                                        GeometryReader { geo in
                                            Color.clear.preference(
                                                key: HistoryOffsetKey.self,
                                                value: geo.frame(in: .named("history-scroll")).minY
                                            )
                                        }
                                    )

                                ForEach(groupedNotes) { section in
                                    Section {
                                        if !isCollapsed(section.day) {
                                            ForEach(section.notes) { note in
                                                let isExpanded = expandedNoteID == note.id
                                                Button {
                                                    withAnimation(.easeInOut(duration: 0.18)) {
                                                        if isExpanded {
                                                            expandedNoteID = nil
                                                            expandedAnswerIDs.remove(note.id)
                                                        } else {
                                                            expandedNoteID = note.id
                                                        }
                                                    }
                                                } label: {
                                                    VStack(alignment: .leading, spacing: 7) {
                                                        Text(questionText(for: note))
                                                            .font(isExpanded ? .mono(20, weight: .medium) : .dsBody)
                                                            .foregroundStyle(Color.dsPrimary)
                                                            .lineLimit(isExpanded ? 14 : 1)
                                                            .multilineTextAlignment(.leading)
                                                            .lineSpacing(isExpanded ? 2 : 0)

                                                        Text(answerText(for: note))
                                                            .font(isExpanded ? .mono(16) : .dsSmall)
                                                            .foregroundStyle(Color.dsSecondary)
                                                            .lineLimit(answerLineLimit(isExpanded: isExpanded, noteID: note.id))
                                                            .multilineTextAlignment(.leading)
                                                            .lineSpacing(isExpanded ? 3 : 0)

                                                        if isExpanded && shouldShowAnswerToggle(for: note) {
                                                            Button {
                                                                withAnimation(.easeInOut(duration: 0.16)) {
                                                                    toggleAnswerExpansion(noteID: note.id)
                                                                }
                                                            } label: {
                                                                Text(isAnswerExpanded(noteID: note.id) ? "read less" : "read more")
                                                                    .font(.dsCaption)
                                                                    .foregroundStyle(Color.dsAccent)
                                                            }
                                                            .buttonStyle(.plain)
                                                            .onHover { hovering in
                                                                if hovering { NSCursor.pointingHand.set() }
                                                                else { NSCursor.arrow.set() }
                                                            }
                                                        }
                                                    }
                                                    .padding(.horizontal, isExpanded ? 14 : 10)
                                                    .padding(.vertical, isExpanded ? 24 : 7)
                                                    .frame(minHeight: isExpanded ? 232 : 60, alignment: .topLeading)
                                                    .frame(maxWidth: .infinity, alignment: .leading)
                                                    .background(isExpanded ? Color.dsSurface.opacity(0.95) : Color.dsSurface)
                                                    .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                                            .strokeBorder(
                                                                isExpanded ? Color.dsAccent.opacity(0.35) : Color.dsBorder,
                                                                lineWidth: 1
                                                            )
                                                    )
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                    } header: {
                                        Button {
                                            withAnimation(.easeInOut(duration: 0.18)) {
                                                toggleSection(section.day)
                                            }
                                        } label: {
                                            HStack(spacing: 10) {
                                                Text(isCollapsed(section.day) ? "+" : "-")
                                                    .font(.dsLabel)
                                                    .foregroundStyle(Color.dsSecondary)
                                                    .frame(width: 14, alignment: .center)

                                                Text(label(for: section.day))
                                                    .font(.dsBody)
                                                    .foregroundStyle(Color.dsPrimary)

                                                Spacer()

                                                Text("\(section.notes.count)")
                                                    .font(.dsCaption)
                                                    .foregroundStyle(Color.dsAccent.opacity(0.95))
                                                    .monospacedDigit()
                                                    .frame(width: 24, height: 18, alignment: .center)
                                                    .background(Color.dsAccent.opacity(0.14))
                                                    .clipShape(Capsule())
                                            }
                                            .frame(height: 30)
                                            .padding(.horizontal, 10)
                                            .background(
                                                ZStack {
                                                    Color.dsBg
                                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                        .fill(Color.dsSurface.opacity(0.30))
                                                }
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                    .strokeBorder(Color.dsBorderFaint, lineWidth: 1)
                                            )
                                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                            .contentShape(Rectangle())
                                        }
                                        .buttonStyle(.plain)
                                        .padding(.horizontal, 1)
                                    }
                                }
                            }
                            .padding(.trailing, 2)
                            .background(
                                GeometryReader { geo in
                                    Color.clear.preference(
                                        key: HistoryContentHeightKey.self,
                                        value: geo.size.height
                                    )
                                }
                            )
                        }
                        .coordinateSpace(name: "history-scroll")
                        .background(
                            GeometryReader { geo in
                                Color.clear.preference(
                                    key: HistoryViewportHeightKey.self,
                                    value: geo.size.height
                                )
                            }
                        )
                        .onPreferenceChange(HistoryViewportHeightKey.self) { viewportHeight = $0 }
                        .onPreferenceChange(HistoryContentHeightKey.self) { contentHeight = $0 }
                        .onPreferenceChange(HistoryOffsetKey.self) { scrollOffset = $0 }

                        RoundedRectangle(cornerRadius: 999, style: .continuous)
                            .fill(Color.white.opacity(hasScrollableContent ? 0.14 : 0.05))
                            .frame(width: 8, height: railHeight)
                            .overlay(alignment: .top) {
                                RoundedRectangle(cornerRadius: 999, style: .continuous)
                                    .fill(Color.white.opacity(hasScrollableContent ? 0.78 : 0.18))
                                    .frame(width: 8, height: thumbHeight)
                                    .offset(y: thumbOffset)
                            }
                            .shadow(color: Color.black.opacity(0.35), radius: 2, x: 0, y: 0)
                            .padding(.top, 1)
                    }
                    .frame(width: proxy.size.width, height: proxy.size.height, alignment: .topLeading)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .task {
            await appModel.refreshInbox()
            ensureExpandedDayIsValid()
        }
        .onChange(of: appModel.inboxItems.count) { _, _ in
            ensureExpandedDayIsValid()
        }
    }

    private func questionText(for note: NoteSummary) -> String {
        let source = note.originalQuestion?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let source, !source.isEmpty {
            return source
        }
        return normalized(note.title)
    }

    private func answerText(for note: NoteSummary) -> String {
        normalized(note.shortAnswer)
    }

    private func normalized(_ text: String) -> String {
        text
            .components(separatedBy: .newlines)
            .joined(separator: " ")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func label(for day: Date) -> String {
        let calendar = Calendar.autoupdatingCurrent
        if calendar.isDateInToday(day) { return "Today" }
        if calendar.isDateInYesterday(day) { return "Yesterday" }
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.locale = Locale.autoupdatingCurrent
        formatter.dateFormat = "EEE, d MMM yyyy"
        return formatter.string(from: day)
    }

    private func isCollapsed(_ day: Date) -> Bool {
        guard let expandedDay else { return true }
        return expandedDay != day
    }

    private func toggleSection(_ day: Date) {
        if expandedDay == day {
            expandedDay = nil
        } else {
            expandedDay = day
        }
    }

    private func ensureExpandedDayIsValid() {
        if groupedNotes.isEmpty {
            expandedDay = nil
            didSetInitialExpandedDay = false
            return
        }
        if let expandedDay, groupedNotes.contains(where: { $0.day == expandedDay }) {
            return
        }

        if expandedDay == nil, didSetInitialExpandedDay {
            return
        }

        expandedDay = groupedNotes.first?.day
        didSetInitialExpandedDay = true
    }

    private func shouldShowAnswerToggle(for note: NoteSummary) -> Bool {
        answerText(for: note).count > 180
    }

    private func answerLineLimit(isExpanded: Bool, noteID: String) -> Int? {
        if !isExpanded { return 1 }
        return isAnswerExpanded(noteID: noteID) ? nil : 5
    }

    private func isAnswerExpanded(noteID: String) -> Bool {
        expandedAnswerIDs.contains(noteID)
    }

    private func toggleAnswerExpansion(noteID: String) {
        if expandedAnswerIDs.contains(noteID) {
            expandedAnswerIDs.remove(noteID)
        } else {
            expandedAnswerIDs.insert(noteID)
        }
    }
}

private struct InlineCardTypeBadge: View {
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

private struct HistoryViewportHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 1
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct HistoryContentHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 1
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct HistoryOffsetKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct HistoryGroup: Identifiable {
    let day: Date
    let notes: [NoteSummary]
    var id: Date { day }
}

// MARK: – Generating
private struct GeneratingView: View {
    @State private var visible = [false, false, false]

    private let steps: [(String, Bool)] = [
        ("saved", true),
        ("analyzing content", false),
        ("building flashcards", false),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            Text("processing")
                .font(.dsDisplay)
                .foregroundStyle(Color.dsPrimary)

            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(steps.enumerated()), id: \.offset) { idx, step in
                    HStack(spacing: 10) {
                        if step.1 {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Color.dsSuccess)
                                .frame(width: 14)
                        } else {
                            PulsingDots().frame(width: 20, alignment: .leading)
                        }
                        Text(step.0)
                            .font(.dsBody)
                            .foregroundStyle(step.1 ? Color.dsSecondary : Color.dsPrimary)
                    }
                    .opacity(visible[idx] ? 1 : 0)
                    .offset(x: visible[idx] ? 0 : -10)
                    .animation(.easeOut(duration: 0.3).delay(Double(idx) * 0.2), value: visible[idx])
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear {
            for i in 0..<3 {
                DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.2) {
                    visible[i] = true
                }
            }
        }
    }
}

// MARK: – Result (answer + history)
private struct ResultView: View {
    @EnvironmentObject private var appModel: AppModel
    let initialNote: NoteSummary

    @State private var notesList: [NoteSummary] = []
    @State private var historyIndex = 0
    @State private var isBrowsingHistory = false
    @State private var showCopyConfirmation = false
    @State private var showsWhy = false

    private var currentNote: NoteSummary? {
        notesList.indices.contains(historyIndex) ? notesList[historyIndex] : nil
    }

    private var canGoLeft: Bool {
        historyIndex > 0
    }

    private var canGoRight: Bool {
        historyIndex < notesList.count - 1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            navBar
                .padding(.bottom, 16)

            if let note = currentNote {
                VStack(alignment: .leading, spacing: 10) {
                    Text(note.title)
                        .font(.mono(19, weight: .semibold))
                        .foregroundStyle(Color.dsPrimary)
                    
                    if note.confidenceScore < 0.65 {
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 10))
                            Text("low confidence")
                                .font(.dsCaption)
                        }
                        .foregroundStyle(Color.dsError)
                    }
                }
                .padding(.bottom, 14)

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        if !questionText(for: note).isEmpty {
                            VStack(alignment: .leading, spacing: 7) {
                                Text("question")
                                    .font(.dsCaption)
                                    .foregroundStyle(Color.dsAccent)
                                Text(questionText(for: note))
                                    .font(.mono(18, weight: .medium))
                                    .foregroundStyle(Color.dsPrimary)
                                    .lineSpacing(6)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(12)
                            .background(Color.dsSurface)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(Color.dsBorder, lineWidth: 1)
                            )
                        }

                        Text("answer")
                            .font(.dsCaption)
                            .foregroundStyle(Color.dsSecondary)

                        ForEach(sentences(note.shortAnswer), id: \.self) { sentence in
                            Text(sentence)
                                .font(.mono(18, weight: .medium))
                                .foregroundStyle(Color.dsPrimary)
                                .lineSpacing(9)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(.bottom, 14)
                .animation(.easeInOut(duration: 0.18), value: historyIndex)

                if !showsWhy {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showsWhy = true
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text("why this matters")
                                .font(.dsLabel)
                                .foregroundStyle(Color.dsPrimary)
                            Image(systemName: "arrow.down")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(Color.dsSecondary)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Color.dsSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(Color.dsBorder, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                } else {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("why this matters")
                                .font(.mono(15, weight: .semibold))
                                .foregroundStyle(Color.dsAccent)
                            Spacer()
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    showsWhy = false
                                }
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(Color.dsSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                        if let note = currentNote {
                            Text(note.whyItMatters)
                                .font(.mono(17, weight: .medium))
                                .foregroundStyle(Color.dsPrimary)
                                .lineSpacing(6)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(14)
                    .background(Color.dsSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.dsBorder, lineWidth: 1)
                    )
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear {
            var list = [initialNote]
            list.append(contentsOf: appModel.inboxItems.filter { $0.id != initialNote.id })
            notesList = list
            historyIndex = 0
            isBrowsingHistory = false
        }
    }

    // MARK: Nav bar
    private var navBar: some View {
        HStack(spacing: 0) {
            Button("← back") { appModel.backToCompose() }
                .font(.mono(14, weight: .medium))
                .foregroundStyle(Color.dsSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Color.dsSurface)
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(Color.dsBorder, lineWidth: 1)
                )
                .buttonStyle(.plain)
                .pointerOnHover()

            Spacer()

            if isBrowsingHistory, notesList.count > 1 {
                HStack(spacing: 14) {
                    Button {
                        guard canGoLeft else { return }
                        withAnimation(.easeInOut(duration: 0.18)) {
                            historyIndex -= 1
                        }
                    } label: {
                        Text("←")
                            .font(.dsLabel)
                            .foregroundStyle(
                                canGoLeft
                                    ? Color.dsSecondary
                                    : Color.dsSecondary.opacity(0.25)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!canGoLeft)

                    Text("\(historyIndex + 1) / \(notesList.count)")
                        .font(.dsCaption)
                        .foregroundStyle(Color.dsSecondary)
                        .monospacedDigit()

                    Button {
                        guard canGoRight else { return }
                        withAnimation(.easeInOut(duration: 0.18)) {
                            historyIndex += 1
                        }
                    } label: {
                        Text("→")
                            .font(.dsLabel)
                            .foregroundStyle(
                                canGoRight
                                    ? Color.dsSecondary
                                    : Color.dsSecondary.opacity(0.25)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!canGoRight)
                }
            }

            Spacer()

            if let note = currentNote {
                Button {
                    NSPasteboard.general.setString(note.shortAnswer, forType: .string)
                    showCopyConfirmation = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                        showCopyConfirmation = false
                    }
                } label: {
                    Image(systemName: showCopyConfirmation ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Color.dsSecondary)
                        .padding(7)
                        .background(Color.dsSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            Spacer()

            Button("done") { appModel.resetCaptureComposer() }
                .font(.dsLabel)
                .foregroundStyle(Color.dsAccent)
                .buttonStyle(.plain)
        }
    }

    // MARK: Sentence splitter
    private func sentences(_ text: String) -> [String] {
        // Honour explicit paragraph breaks from the AI
        let byParagraph = text
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if byParagraph.count > 1 { return byParagraph }

        // Fall back to splitting at sentence boundaries
        var result: [String] = []
        var buffer = ""
        let chars = Array(text)
        var i = 0
        while i < chars.count {
            buffer.append(chars[i])
            if chars[i] == "." && i + 1 < chars.count && chars[i + 1] == " " {
                let s = buffer.trimmingCharacters(in: .whitespaces)
                if !s.isEmpty { result.append(s) }
                buffer = ""
                i += 2
                continue
            }
            i += 1
        }
        let tail = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
        if !tail.isEmpty { result.append(tail) }

        return result.isEmpty ? [text] : result
    }

    private func questionText(for note: NoteSummary) -> String {
        let raw = note.originalQuestion?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !raw.isEmpty { return normalized(raw) }
        return normalized(note.title)
    }

    private func normalized(_ text: String) -> String {
        text
            .components(separatedBy: .newlines)
            .joined(separator: " ")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
