import SwiftUI

struct InboxView: View {
    @EnvironmentObject private var appModel: AppModel
    @EnvironmentObject private var windowRouter: WindowRouter
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        NavigationStack {
            Group {
                if appModel.inboxItems.isEmpty {
                    emptyState
                } else {
                    List(appModel.inboxItems) { note in
                        NoteRow(note: note)
                            .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
                            .listRowBackground(Color.clear)
                            .listRowSeparatorTint(Color.dsBorder)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                    .background(Color.dsBg)
                }
            }
            .navigationTitle("inbox")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await appModel.refreshInbox() }
                    } label: {
                        Text("refresh")
                            .font(.dsCaption)
                            .foregroundStyle(Color.dsSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .windowRouting(windowRouter: windowRouter, openWindow: openWindow)
    }

    private var emptyState: some View {
        VStack(alignment: .center, spacing: 6) {
            Text("nothing yet")
                .font(.dsTitle)
                .foregroundStyle(Color.dsPrimary)
            Text("capture a post from the menu bar")
                .font(.dsCaption)
                .foregroundStyle(Color.dsSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.dsBg)
    }
}

// MARK: – Row
private struct NoteRow: View {
    let note: NoteSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Title + needs-edit badge
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(note.title)
                    .font(.mono(13, weight: .semibold))
                    .foregroundStyle(Color.dsPrimary)
                if note.needsEdit {
                    Text("needs edit")
                        .font(.dsCaption)
                        .foregroundStyle(Color.black.opacity(0.75))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(Color.yellow.opacity(0.85))
                        .clipShape(Capsule())
                }
                Spacer()
            }

            // Short answer preview
            Text(note.shortAnswer)
                .font(.dsCaption)
                .foregroundStyle(Color.dsSecondary)
                .lineLimit(2)

            // Chain preview
            Text(note.chainExplanation.prefix(4).joined(separator: " → "))
                .font(.dsCaption)
                .foregroundStyle(Color.dsSecondary.opacity(0.55))
                .lineLimit(1)
        }
    }
}
