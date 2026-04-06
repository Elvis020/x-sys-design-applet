import SwiftUI

struct FlowTagView: View {
    let tags: [String]

    var body: some View {
        HStack(spacing: 5) {
            ForEach(tags, id: \.self) { tag in
                Text(tag.uppercased())
                    .font(.dsCaption)
                    .tracking(0.4)
                    .foregroundStyle(Color.dsSecondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.dsSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(Color.dsBorder, lineWidth: 1)
                    )
            }
        }
    }
}
