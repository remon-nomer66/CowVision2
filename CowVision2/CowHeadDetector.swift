import Vision
import CoreML
import CoreGraphics

struct CowHeadDetection {
    let boundingBox: CGRect
    let confidence: Float
}

class CowHeadDetector {
    private var visionModel: VNCoreMLModel?
    let confidenceThreshold: Float = 0.7

    init() {
        setupModel()
    }

    private func setupModel() {
        guard let modelURL = Bundle.main.url(forResource: "cow_detector", withExtension: "mlmodelc")
                ?? Bundle.main.url(forResource: "cow_detector", withExtension: "mlpackage") else {
            print("[CowHeadDetector] cow_detector model not found in bundle")
            return
        }
        do {
            let mlModel = try MLModel(contentsOf: modelURL)
            visionModel = try VNCoreMLModel(for: mlModel)
        } catch {
            print("[CowHeadDetector] Failed to load model: \(error)")
        }
    }

    var isModelLoaded: Bool {
        visionModel != nil
    }

    func detect(in image: CGImage) async throws -> [CowHeadDetection] {
        guard let visionModel else {
            print("[CowHeadDetector] Model not loaded")
            return []
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNCoreMLRequest(model: visionModel) { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                let detections = (request.results as? [VNRecognizedObjectObservation] ?? [])
                    .filter { $0.confidence >= self.confidenceThreshold }
                    .map { observation in
                        CowHeadDetection(
                            boundingBox: observation.boundingBox,
                            confidence: observation.confidence
                        )
                    }
                continuation.resume(returning: detections)
            }
            request.imageCropAndScaleOption = .scaleFill

            let handler = VNImageRequestHandler(cgImage: image)
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
