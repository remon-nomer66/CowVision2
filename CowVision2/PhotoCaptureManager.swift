import Photos
import CoreGraphics
import ImageIO

@MainActor
class PhotoCaptureManager {
    enum PhotoError: LocalizedError {
        case notAuthorized
        case noPhotosFound
        case imageLoadFailed

        var errorDescription: String? {
            switch self {
            case .notAuthorized:
                return "写真ライブラリへのアクセスが許可されていません。設定アプリから許可してください。"
            case .noPhotosFound:
                return "写真が見つかりません。スクリーンショットを撮影してからスキャンしてください。"
            case .imageLoadFailed:
                return "写真の読み込みに失敗しました。"
            }
        }
    }

    func requestAuthorizationIfNeeded() async -> Bool {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch status {
        case .authorized, .limited:
            return true
        case .notDetermined:
            let newStatus = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            return newStatus == .authorized || newStatus == .limited
        default:
            return false
        }
    }

    func fetchLatestPhoto() async throws -> CGImage {
        guard await requestAuthorizationIfNeeded() else {
            throw PhotoError.notAuthorized
        }

        let fetchOptions = PHFetchOptions()
        fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        fetchOptions.fetchLimit = 1

        let assets = PHAsset.fetchAssets(with: .image, options: fetchOptions)
        guard let asset = assets.firstObject else {
            throw PhotoError.noPhotosFound
        }

        return try await loadCGImage(from: asset)
    }

    private func loadCGImage(from asset: PHAsset) async throws -> CGImage {
        try await withCheckedThrowingContinuation { continuation in
            let options = PHImageRequestOptions()
            options.deliveryMode = .highQualityFormat
            options.isSynchronous = false
            options.isNetworkAccessAllowed = true

            PHImageManager.default().requestImageDataAndOrientation(
                for: asset,
                options: options
            ) { data, _, _, info in
                guard let data,
                      let source = CGImageSourceCreateWithData(data as CFData, nil),
                      let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
                    continuation.resume(throwing: PhotoError.imageLoadFailed)
                    return
                }
                continuation.resume(returning: cgImage)
            }
        }
    }
}
