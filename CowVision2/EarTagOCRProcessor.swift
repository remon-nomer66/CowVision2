import Vision
import CoreGraphics

class EarTagOCRProcessor {
    /// 頭部検出領域から耳標番号を読み取る
    /// - Parameters:
    ///   - image: 元画像全体
    ///   - boundingBox: Vision正規化座標 (origin=左下) の頭部領域
    /// - Returns: 候補となる耳標番号の配列
    func recognizeFromRegion(image: CGImage, boundingBox: CGRect) async -> [String] {
        let expandedBox = expandBoundingBox(boundingBox, widthRatio: 1.5, heightRatio: 2.0)

        guard let cropped = cropImage(image, normalizedRect: expandedBox) else {
            return []
        }

        return await performOCR(on: cropped)
    }

    /// 画像全体から耳標番号を読み取る（フォールバック用）
    func recognizeFromFullImage(image: CGImage) async -> [String] {
        await performOCR(on: image)
    }

    // MARK: - Private

    private func performOCR(on image: CGImage) async -> [String] {
        await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: [])
                    return
                }

                var candidates: [String] = []
                for observation in observations {
                    guard let topCandidate = observation.topCandidates(1).first else { continue }
                    let extracted = self.extractEarTagNumbers(from: topCandidate.string)
                    candidates.append(contentsOf: extracted)
                }

                let unique = Array(Set(candidates))
                continuation.resume(returning: unique)
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            request.recognitionLanguages = ["en-US", "ja-JP"]

            let handler = VNImageRequestHandler(cgImage: image)
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: [])
            }
        }
    }

    /// 文字列から耳標IDパターンを抽出
    /// 牛IDは M または J で始まる（例: M84, J18, M101）
    private func extractEarTagNumbers(from text: String) -> [String] {
        // 前処理: 空白・特殊文字を除去
        let cleaned = text
            .replacingOccurrences(of: "[\\s\\-\\.\\,\\_]", with: "", options: .regularExpression)
            .uppercased()

        // M or J + 数字1〜4桁
        guard let regex = try? NSRegularExpression(pattern: "[MJ]\\d{1,4}") else {
            return []
        }

        let range = NSRange(cleaned.startIndex..., in: cleaned)
        let matches = regex.matches(in: cleaned, range: range)

        let results = matches.compactMap { match -> String? in
            guard let r = Range(match.range, in: cleaned) else { return nil }
            return String(cleaned[r])
        }

        return Array(Set(results))
    }

    /// boundingBoxを拡張（耳標は頭の上部/耳付近にあるため）
    private func expandBoundingBox(_ box: CGRect, widthRatio: CGFloat, heightRatio: CGFloat) -> CGRect {
        let newWidth = box.width * widthRatio
        let newHeight = box.height * heightRatio
        let newX = max(0, box.midX - newWidth / 2)
        let newY = max(0, box.midY - newHeight / 2)

        return CGRect(
            x: newX,
            y: newY,
            width: min(newWidth, 1.0 - newX),
            height: min(newHeight, 1.0 - newY)
        )
    }

    /// Vision正規化座標 (origin=左下) からCGImageをクロップ
    private func cropImage(_ image: CGImage, normalizedRect: CGRect) -> CGImage? {
        let imageWidth = CGFloat(image.width)
        let imageHeight = CGFloat(image.height)

        // Vision座標系: 左下原点 → CGImage座標系: 左上原点
        let pixelRect = CGRect(
            x: normalizedRect.origin.x * imageWidth,
            y: (1.0 - normalizedRect.origin.y - normalizedRect.height) * imageHeight,
            width: normalizedRect.width * imageWidth,
            height: normalizedRect.height * imageHeight
        )

        let clampedRect = pixelRect.intersection(CGRect(x: 0, y: 0, width: imageWidth, height: imageHeight))
        guard !clampedRect.isEmpty else { return nil }

        return image.cropping(to: clampedRect)
    }
}
