import Foundation

@MainActor
class CowDatabaseLoader {
    static let shared = CowDatabaseLoader()

    private var cows: [CowData] = []
    /// API経由で取得した牛データのキャッシュ
    private var apiCache: [String: CowData] = [:]

    private init() {
        loadDatabase()
    }

    private func loadDatabase() {
        guard let url = Bundle.main.url(forResource: "cow_database", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let database = try? JSONDecoder().decode(CowDatabase.self, from: data) else {
            return
        }
        cows = database.cows
    }

    func allCows() -> [CowData] {
        cows
    }

    func findByEarTag(_ earTagNumber: String) -> CowData? {
        cows.first { $0.earTagNumber == earTagNumber }
            ?? apiCache[earTagNumber]
    }

    func searchByEarTag(_ query: String) -> [CowData] {
        guard !query.isEmpty else { return cows }
        let localMatches = cows.filter {
            $0.earTagNumber.contains(query) || $0.name.contains(query) || $0.managementNumber.contains(query)
        }
        let cacheMatches = apiCache.values.filter {
            $0.earTagNumber.contains(query) || $0.managementNumber.contains(query)
        }
        return localMatches + cacheMatches
    }

    func findById(_ id: String) -> CowData? {
        cows.first { $0.id == id }
            ?? apiCache[id]
    }

    /// API経由で取得した牛データをキャッシュに追加
    func cacheAPIResult(_ cow: CowData) {
        apiCache[cow.id] = cow
    }
}
