import Foundation

// MARK: - Cow ID List Response

struct CowIDListResponse: Codable {
    let cowIds: [String]
}

// MARK: - BCS & Lameness Response

struct BCSLamenessResponse: Codable {
    let bcs_lameness_daily: [BCSLamenessRecord]
}

struct BCSLamenessRecord: Codable {
    let date: String      // "YYYYMMDD"
    let bcs: Double
    let lameness: Int
}

// MARK: - Feeding Response

struct FeedingResponse: Codable {
    let feeding_info: [FeedingInfoRecord]
}

struct FeedingInfoRecord: Codable {
    let cowID: String
    let Date: String              // "YYYYMMDD"
    let DailyFeedingTime: Int     // 秒単位
}
