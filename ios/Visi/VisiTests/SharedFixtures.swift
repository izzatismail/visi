import Foundation

/// `shared/fixtures`, which both apps run. The simulator can read the repository's files.
nonisolated enum SharedFixtures {
    private static let root = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().appending(path: "shared/fixtures")

    static func data(_ path: String) throws -> Data {
        try Data(contentsOf: root.appending(path: path))
    }

    static func decode<Value: Decodable>(_ type: Value.Type, from path: String) throws -> Value {
        try JSONDecoder().decode(type, from: data(path))
    }
}

/// Swift's `==` calls an accent typed as one character and as two the same, which would hide a missing or an
/// unwanted NFC step. Text is compared by its scalars.
func scalars(_ text: String) -> [UInt32] {
    text.unicodeScalars.map(\.value)
}
