import Foundation

struct CowData: Codable, Identifiable, Hashable {
    let id: String
    let earTagNumber: String
    let managementNumber: String
    let name: String
    let breed: String
    let birthDate: String
    let imageFileName: String
    let location: CowLocation
    let cameraID: String
    var bcsScores: [BCSRecord]
    var lamenessScores: [LamenessRecord]
    var feedingRecords: [FeedingRecord]
    var healthRecords: [HealthRecord]

    var latestBCS: BCSRecord? { bcsScores.first }
    var latestLameness: LamenessRecord? { lamenessScores.first }
    var latestFeeding: FeedingRecord? { feedingRecords.first }
    var latestHealth: HealthRecord? { healthRecords.first }

    var lastCheckupDate: String? {
        let dates = [
            latestBCS?.date,
            latestLameness?.date,
            latestFeeding?.date,
            latestHealth?.date
        ].compactMap { $0 }
        return dates.sorted().last
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: CowData, rhs: CowData) -> Bool {
        lhs.id == rhs.id
    }
}

struct CowLocation: Codable, Hashable {
    let barn: String
    let section: String
}

struct BCSRecord: Codable, Identifiable, Hashable {
    var id: String { date }
    let date: String
    let value: Double
}

struct LamenessRecord: Codable, Identifiable, Hashable {
    var id: String { date }
    let date: String
    let value: Int
}

struct FeedingRecord: Codable, Identifiable, Hashable {
    var id: String { date }
    let date: String
    let amount: Double
    let type: String
    let note: String
}

struct HealthRecord: Codable, Identifiable, Hashable {
    var id: String { date }
    let date: String
    let status: String
    let note: String
}

struct CowDatabase: Codable {
    let cows: [CowData]
}

// MARK: - API Response Adapter

extension CowData {
    /// APIレスポンスからCowDataを構築
    static func fromAPI(
        cowID: String,
        bcsLameness: [BCSLamenessRecord],
        feeding: [FeedingInfoRecord]
    ) -> CowData {
        let bcsScores = bcsLameness.map { record in
            BCSRecord(date: Self.formatAPIDate(record.date), value: record.bcs)
        }

        let lamenessScores = bcsLameness.map { record in
            LamenessRecord(date: Self.formatAPIDate(record.date), value: record.lameness)
        }

        let feedingRecords = feeding.map { record in
            let hours = Double(record.DailyFeedingTime) / 3600.0
            let note = Self.feedingTimeNote(seconds: record.DailyFeedingTime)
            return FeedingRecord(
                date: Self.formatAPIDate(record.Date),
                amount: hours,
                type: "Daily",
                note: note
            )
        }

        return CowData(
            id: cowID,
            earTagNumber: cowID,
            managementNumber: cowID,
            name: "",
            breed: "",
            birthDate: "",
            imageFileName: "",
            location: CowLocation(barn: "sumiyoshi", section: ""),
            cameraID: "",
            bcsScores: bcsScores,
            lamenessScores: lamenessScores,
            feedingRecords: feedingRecords,
            healthRecords: []
        )
    }

    /// "YYYYMMDD" → "YYYY-MM-DD"
    private static func formatAPIDate(_ raw: String) -> String {
        guard raw.count == 8 else { return raw }
        let y = raw.prefix(4)
        let m = raw.dropFirst(4).prefix(2)
        let d = raw.dropFirst(6).prefix(2)
        return "\(y)-\(m)-\(d)"
    }

    /// 採食時間(秒)から状態ノートを生成
    private static func feedingTimeNote(seconds: Int) -> String {
        let hours = Double(seconds) / 3600.0
        if hours >= 6.0 {
            return "良好"
        } else if hours >= 4.0 {
            return "やや少ない"
        } else {
            return "食欲低下"
        }
    }
}
