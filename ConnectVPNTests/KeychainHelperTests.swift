import XCTest
@testable import ConnectVPN

final class KeychainHelperTests: XCTestCase {
    private let testKey = "test_\(UUID().uuidString)"

    override func tearDown() {
        KeychainHelper.delete(key: testKey)
    }

    func testSaveAndLoad() {
        KeychainHelper.save(key: testKey, value: "hello")
        XCTAssertEqual(KeychainHelper.load(key: testKey), "hello")
    }

    func testOverwrite() {
        KeychainHelper.save(key: testKey, value: "first")
        KeychainHelper.save(key: testKey, value: "second")
        XCTAssertEqual(KeychainHelper.load(key: testKey), "second")
    }

    func testDelete() {
        KeychainHelper.save(key: testKey, value: "value")
        KeychainHelper.delete(key: testKey)
        XCTAssertNil(KeychainHelper.load(key: testKey))
    }

    func testLoadMissingKey() {
        let missingKey = "missing_\(UUID().uuidString)"
        XCTAssertNil(KeychainHelper.load(key: missingKey))
    }
}
