import Foundation
import SwiftData

@Model
final class Attachment {
    var id: UUID = UUID()
    var fileName: String = ""
    var fileType: String = ""
    var storedPath: String = ""
    var obligation: Obligation?

    init(fileName: String, fileType: String, storedPath: String) {
        self.id = UUID()
        self.fileName = fileName
        self.fileType = fileType
        self.storedPath = storedPath
    }
}
