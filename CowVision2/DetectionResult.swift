import Foundation

struct DetectionResult: Identifiable, Hashable {
    let id = UUID()
    let earTagNumber: String
    let confidence: Double
    let cowData: CowData?

    var confidencePercent: Int {
        Int(confidence * 100)
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: DetectionResult, rhs: DetectionResult) -> Bool {
        lhs.id == rhs.id
    }
}
