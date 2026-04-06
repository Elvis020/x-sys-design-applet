import SwiftUI

struct CaptureFormView: View {
    @EnvironmentObject private var appModel: AppModel
    var buttonTitle: String = "capture"
    var showsClipboardHint: Bool = false
    @State private var milestoneHit = false
    @State private var previousCount = 0

    var body: some View {
        VStack(spacing: 0) {
            editorArea
            Rectangle()
                .fill(Color.dsBorderFaint)
                .frame(height: 1)
            footerBar
        }
        // No card — transparent, sits on window background
    }

    // MARK: – Textarea
    private var editorArea: some View {
        ZStack(alignment: .topLeading) {
            CaptureTextEditor(text: $appModel.captureText)
                .padding(.horizontal, 2)
                .padding(.vertical, 8)
                .frame(maxHeight: .infinity)

            if appModel.captureText.isEmpty {
                Text("paste post text here")
                    .font(.dsBody)
                    .foregroundStyle(Color.dsSecondary)
                    .padding(.top, 16)
                    .padding(.leading, 2)
                    .allowsHitTesting(false)
            }
        }
        .frame(maxHeight: .infinity)
    }

    // MARK: – Footer
    private var footerBar: some View {
        HStack(alignment: .center, spacing: 12) {
            counterPill

            Spacer()

            if case .failure(let msg) = appModel.captureState {
                Text(msg)
                    .font(.dsCaption)
                    .foregroundStyle(Color.dsError)
                    .lineLimit(1)
            }

            captureButton
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.dsBg.opacity(0.96))
        .onChange(of: appModel.captureText.count) { _, newCount in
            if newCount == 50 || newCount == 100 {
                milestoneHit = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    milestoneHit = false
                }
            }
            previousCount = newCount
        }
    }

    // MARK: – Button
    @ViewBuilder
    private var captureButton: some View {
        let loading = { if case .loading = appModel.captureState { return true }; return false }()

        Button {
            Task { await appModel.submitCapture() }
        } label: {
            HStack(spacing: 6) {
                if loading {
                    PulsingDots().frame(width: 38)
                } else {
                    Text(buttonTitle)
                        .font(.dsLabel)
                        .foregroundStyle(isDisabled ? Color.dsSecondary.opacity(0.85) : Color.black.opacity(0.9))
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .background(isDisabled ? Color.dsSurface : Color.dsAccent.opacity(0.92))
            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .strokeBorder(isDisabled ? Color.dsBorder : Color.dsAccent.opacity(0.35), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
    }

    private var isDisabled: Bool {
        if case .loading = appModel.captureState { return true }
        return appModel.captureText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    @ViewBuilder
    private var counterPill: some View {
        if !appModel.captureText.isEmpty {
            HStack(spacing: 6) {
                Image(systemName: "textformat")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Color.dsSecondary.opacity(0.8))
                Text("\(appModel.captureText.count)")
                    .font(.dsCaption)
                    .foregroundStyle(Color.dsSecondary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color.dsSurface)
            .clipShape(Capsule())
            .scaleEffect(milestoneHit ? 1.18 : 1.0)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: milestoneHit)
        } else if showsClipboardHint {
            Text("autofills from clipboard")
                .font(.dsCaption)
                .foregroundStyle(Color.dsSecondary)
        }
    }
}
