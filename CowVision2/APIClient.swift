import Foundation

class APIClient {
    static let shared = APIClient()

    private let baseURL = "http://192.168.32.209:8000"
    private let farm = "sumiyoshi"
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 30
        session = URLSession(configuration: config)
    }

    /// サーバーに到達可能かチェック
    func isServerReachable() async -> Bool {
        guard let url = URL(string: "\(baseURL)/docs") else { return false }
        do {
            let (_, response) = try await session.data(from: url)
            return (response as? HTTPURLResponse)?.statusCode == 200
        } catch {
            return false
        }
    }

    /// BCSと跛行スコアを取得
    func fetchBCSLameness(cowID: String) async throws -> BCSLamenessResponse {
        let urlString = "\(baseURL)/get_bcs_lameness_by_cowID/\(cowID)/\(farm)"
        guard let url = URL(string: urlString) else {
            throw APIError.invalidURL
        }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw APIError.serverError
        }
        return try JSONDecoder().decode(BCSLamenessResponse.self, from: data)
    }

    /// 採食情報を取得
    func fetchFeeding(cowID: String) async throws -> FeedingResponse {
        let urlString = "\(baseURL)/get_feeding_info_by_cowID/\(cowID)/\(farm)"
        guard let url = URL(string: urlString) else {
            throw APIError.invalidURL
        }
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw APIError.serverError
        }
        return try JSONDecoder().decode(FeedingResponse.self, from: data)
    }

    /// APIレスポンスからCowDataを構築（順次実行：サーバーのDB接続が単一のため）
    func fetchCowData(cowID: String) async throws -> CowData {
        let bcsResult = try await fetchBCSLameness(cowID: cowID)
        let feedingResult = try await fetchFeeding(cowID: cowID)

        return CowData.fromAPI(
            cowID: cowID,
            bcsLameness: bcsResult.bcs_lameness_daily,
            feeding: feedingResult.feeding_info
        )
    }

    enum APIError: LocalizedError {
        case invalidURL
        case serverError

        var errorDescription: String? {
            switch self {
            case .invalidURL: return "無効なURLです"
            case .serverError: return "サーバーからの応答がありません"
            }
        }
    }
}
