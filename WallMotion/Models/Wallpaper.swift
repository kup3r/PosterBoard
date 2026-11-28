import Foundation

struct Wallpaper: Identifiable, Codable, Hashable {
    let id: UUID
    var title: String
    var category: String
    var tags: [String]
    var mediaURL: URL?
    var likes: Int
    var createdAt: Date?

    enum CodingKeys: String, CodingKey {
        case id, title, category, tags, likes
        case mediaURL = "media_url"
        case createdAt = "created_at"
    }

    static let samples: [Wallpaper] = [
        .init(id: UUID(), title: "Neon Rain", category: "Abstract", tags: ["neon", "city"], mediaURL: nil, likes: 128, createdAt: .now),
        .init(id: UUID(), title: "Ocean Drift", category: "Nature", tags: ["ocean", "blue"], mediaURL: nil, likes: 96, createdAt: .now),
        .init(id: UUID(), title: "Midnight Grid", category: "Minimal", tags: ["dark", "minimal"], mediaURL: nil, likes: 74, createdAt: .now),
        .init(id: UUID(), title: "Solar Bloom", category: "Abstract", tags: ["warm", "glow"], mediaURL: nil, likes: 61, createdAt: .now)
    ]
}
