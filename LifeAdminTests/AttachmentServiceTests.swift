import XCTest
@testable import LifeAdmin

final class AttachmentServiceTests: XCTestCase {

    private var testDirectory: URL!

    override func setUp() {
        super.setUp()
        testDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("LifeAdminTest-\(UUID().uuidString)")
        try! FileManager.default.createDirectory(at: testDirectory, withIntermediateDirectories: true)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: testDirectory)
        super.tearDown()
    }

    func testStoreFileCreatesDirectory() throws {
        let obligationID = UUID()
        let sourceData = "test content".data(using: .utf8)!
        let sourceURL = testDirectory.appendingPathComponent("test.pdf")
        try sourceData.write(to: sourceURL)

        let storedPath = try AttachmentService.storeFile(
            from: sourceURL,
            for: obligationID,
            baseDirectory: testDirectory
        )

        XCTAssertTrue(storedPath.contains(obligationID.uuidString))
        let fullPath = testDirectory.appendingPathComponent(storedPath)
        XCTAssertTrue(FileManager.default.fileExists(atPath: fullPath.path))
    }

    func testDeleteFile() throws {
        let obligationID = UUID()
        let dir = testDirectory
            .appendingPathComponent("attachments")
            .appendingPathComponent(obligationID.uuidString)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let file = dir.appendingPathComponent("test.pdf")
        try "content".data(using: .utf8)!.write(to: file)
        let relativePath = "attachments/\(obligationID.uuidString)/test.pdf"

        try AttachmentService.deleteFile(
            at: relativePath,
            baseDirectory: testDirectory
        )

        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    func testFileExtension() {
        XCTAssertEqual(AttachmentService.fileType(for: "document.pdf"), "pdf")
        XCTAssertEqual(AttachmentService.fileType(for: "photo.JPG"), "jpg")
        XCTAssertEqual(AttachmentService.fileType(for: "noextension"), "unknown")
    }
}
