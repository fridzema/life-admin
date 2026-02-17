import Foundation

enum AttachmentService {

    static var documentsDirectory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
    }

    /// Copies a file into the attachment storage directory and returns the relative path.
    static func storeFile(
        from sourceURL: URL,
        for obligationID: UUID,
        baseDirectory: URL? = nil
    ) throws -> String {
        let base = baseDirectory ?? documentsDirectory
        let relativePath = "attachments/\(obligationID.uuidString)/\(sourceURL.lastPathComponent)"
        let destinationURL = base.appendingPathComponent(relativePath)

        try FileManager.default.createDirectory(
            at: destinationURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )

        if FileManager.default.fileExists(atPath: destinationURL.path) {
            try FileManager.default.removeItem(at: destinationURL)
        }
        try FileManager.default.copyItem(at: sourceURL, to: destinationURL)

        return relativePath
    }

    /// Deletes a stored attachment file.
    static func deleteFile(
        at relativePath: String,
        baseDirectory: URL? = nil
    ) throws {
        let base = baseDirectory ?? documentsDirectory
        let fileURL = base.appendingPathComponent(relativePath)
        if FileManager.default.fileExists(atPath: fileURL.path) {
            try FileManager.default.removeItem(at: fileURL)
        }
    }

    /// Returns the full URL for an attachment's relative path.
    static func fileURL(
        for relativePath: String,
        baseDirectory: URL? = nil
    ) -> URL {
        let base = baseDirectory ?? documentsDirectory
        return base.appendingPathComponent(relativePath)
    }

    /// Extracts file extension from a filename, lowercased.
    static func fileType(for fileName: String) -> String {
        let ext = (fileName as NSString).pathExtension.lowercased()
        return ext.isEmpty ? "unknown" : ext
    }
}
