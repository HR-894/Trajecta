import Foundation
public struct LayoutDocument: Codable, Sendable {
    public var schemaVersion = 1
    public var layout: Layout
    public init(layout: Layout) { self.layout = layout }
}
public enum Persistence {
    public static func encodeLayout(_ layout: Layout) throws -> Data {
        try layout.validate(); return try encoder().encode(LayoutDocument(layout: layout))
    }
    public static func decodeLayout(_ data: Data) throws -> Layout {
        guard data.count < 5_000_000 else { throw ModelError.oversizedFile }
        let document = try JSONDecoder().decode(LayoutDocument.self, from: data)
        guard document.schemaVersion == 1 else { throw ModelError.unsupportedSchema }
        try document.layout.validate(); return document.layout
    }
    public static func load(from url: URL) throws -> AppSettings {
        let data = try Data(contentsOf: url)
        guard data.count < 20_000_000 else { throw ModelError.oversizedFile }
        let value = try JSONDecoder().decode(AppSettings.self, from: data)
        try value.validate(); return value
    }
    public static func save(_ value: AppSettings, to url: URL) throws {
        try value.validate()
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try encoder().encode(value).write(to: url, options: .atomic)
    }
    private static func encoder() -> JSONEncoder { let e = JSONEncoder(); e.outputFormatting = [.prettyPrinted,.sortedKeys]; return e }
}
