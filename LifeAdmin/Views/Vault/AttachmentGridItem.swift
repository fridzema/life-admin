import SwiftUI

struct AttachmentGridItem: View {
    let attachment: Attachment
    let obligationTitle: String
    let category: ObligationCategory

    var body: some View {
        VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 8)
                .fill(category.color.opacity(0.1))
                .frame(height: 80)
                .overlay {
                    Image(systemName: attachment.fileType == "pdf" ? "doc.fill" : "photo.fill")
                        .font(.title)
                        .foregroundStyle(category.color)
                }

            Text(obligationTitle)
                .font(.caption)
                .fontWeight(.medium)
                .lineLimit(1)

            Text(attachment.fileName)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}
