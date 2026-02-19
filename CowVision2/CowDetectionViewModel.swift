import SwiftUI

@MainActor
@Observable
class CowDetectionViewModel {
    var detectionResults: [DetectionResult] = []
    var searchText: String = ""
    var isSearching: Bool = false
    var errorMessage: String?

    private let database = CowDatabaseLoader.shared
    private let photoManager = PhotoCaptureManager()
    private let cowDetector = CowHeadDetector()
    private let ocrProcessor = EarTagOCRProcessor()
    private let apiClient = APIClient.shared

    /// 実際の検出パイプライン: 写真取得 → YOLO推論 → OCR → DB/APIマッチング
    func detectFromScreenshot() async {
        detectionResults = []
        isSearching = true
        errorMessage = nil

        do {
            // 1. 最新の写真を取得
            let image = try await photoManager.fetchLatestPhoto()

            // 2. YOLO推論で牛の頭部を検出
            let headDetections = try await cowDetector.detect(in: image)

            var allCandidates: [(earTag: String, confidence: Double)] = []

            if !headDetections.isEmpty {
                // 3A. 頭部が検出された場合: 各領域からOCR
                for detection in headDetections {
                    let earTags = await ocrProcessor.recognizeFromRegion(
                        image: image,
                        boundingBox: detection.boundingBox
                    )
                    for tag in earTags {
                        allCandidates.append((earTag: tag, confidence: Double(detection.confidence)))
                    }
                }

                if allCandidates.isEmpty {
                    errorMessage = "牛を\(headDetections.count)頭検出しましたが、耳標番号を読み取れませんでした。手動検索をお試しください。"
                    isSearching = false
                    return
                }
            } else {
                // 頭部未検出: 牛が写っていない
                errorMessage = "牛を検出できませんでした。牛が写るようにスクリーンショットを撮影してください。"
                isSearching = false
                return
            }

            // 4. マッチング（ローカルDB → API）
            let matched = await lookupCandidates(allCandidates)

            if matched.isEmpty {
                let tagList = allCandidates.map(\.earTag).joined(separator: ", ")
                errorMessage = "登録されていない牛です: \(tagList)"
            } else {
                detectionResults = matched
            }

        } catch let error as PhotoCaptureManager.PhotoError {
            errorMessage = error.errorDescription
        } catch {
            errorMessage = "エラーが発生しました: \(error.localizedDescription)"
        }

        isSearching = false
    }

    func searchByEarTag() async {
        guard !searchText.trimmingCharacters(in: .whitespaces).isEmpty else {
            errorMessage = "耳標番号を入力してください"
            return
        }

        isSearching = true
        errorMessage = nil
        detectionResults = []

        let query = searchText.trimmingCharacters(in: .whitespaces).uppercased()

        // ローカルDB検索
        let localMatches = database.searchByEarTag(query)
        if !localMatches.isEmpty {
            for cow in localMatches {
                detectionResults.append(DetectionResult(
                    earTagNumber: cow.earTagNumber,
                    confidence: 1.0,
                    cowData: cow
                ))
            }
            isSearching = false
            return
        }

        // API検索
        do {
            let cow = try await apiClient.fetchCowData(cowID: query)
            database.cacheAPIResult(cow)
            detectionResults.append(DetectionResult(
                earTagNumber: cow.earTagNumber,
                confidence: 1.0,
                cowData: cow
            ))
        } catch {
            errorMessage = "該当する牛が見つかりません: \(query)"
        }

        isSearching = false
    }

    /// モック検出（デバッグ・テスト用に保持）
    func simulateDetection() {
        detectionResults = []
        isSearching = true
        errorMessage = nil

        let allCows = database.allCows()
        let mockConfidences = [0.95, 0.87, 0.72]

        for (index, cow) in allCows.prefix(3).enumerated() {
            detectionResults.append(DetectionResult(
                earTagNumber: cow.earTagNumber,
                confidence: mockConfidences[index],
                cowData: cow
            ))
        }

        isSearching = false
    }

    func clearResults() {
        detectionResults = []
        errorMessage = nil
    }

    // MARK: - Private

    /// 候補をローカルDB → APIの順でルックアップ
    private func lookupCandidates(_ candidates: [(earTag: String, confidence: Double)]) async -> [DetectionResult] {
        var matched: [DetectionResult] = []
        var seenIDs: Set<String> = []

        for candidate in candidates {
            let tag = candidate.earTag

            // 既に追加済みならスキップ
            if seenIDs.contains(tag) { continue }

            // ローカルDB: 完全一致
            if let cow = database.findByEarTag(tag) {
                seenIDs.insert(tag)
                matched.append(DetectionResult(
                    earTagNumber: cow.earTagNumber,
                    confidence: candidate.confidence,
                    cowData: cow
                ))
                continue
            }

            // ローカルDB: 部分一致
            let partialMatches = database.searchByEarTag(tag)
            if !partialMatches.isEmpty {
                for cow in partialMatches where !seenIDs.contains(cow.earTagNumber) {
                    seenIDs.insert(cow.earTagNumber)
                    matched.append(DetectionResult(
                        earTagNumber: cow.earTagNumber,
                        confidence: candidate.confidence * 0.8,
                        cowData: cow
                    ))
                }
                continue
            }

            // API検索
            do {
                let cow = try await apiClient.fetchCowData(cowID: tag)
                database.cacheAPIResult(cow)
                seenIDs.insert(tag)
                matched.append(DetectionResult(
                    earTagNumber: cow.earTagNumber,
                    confidence: candidate.confidence,
                    cowData: cow
                ))
            } catch {
                // APIでも見つからなければスキップ
            }
        }

        return matched
    }
}
