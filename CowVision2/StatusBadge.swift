import SwiftUI

struct StatusBadge: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.callout)
            .fontWeight(.semibold)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.opacity(0.25))
            .foregroundStyle(.white)
            .clipShape(Capsule())
    }

    static func forHealthStatus(_ status: String) -> StatusBadge {
        switch status {
        case "良好":
            return StatusBadge(text: "Good", color: .teal)
        case "注意":
            return StatusBadge(text: "Caution", color: .orange)
        case "要観察":
            return StatusBadge(text: "Monitor", color: .red)
        default:
            return StatusBadge(text: status, color: .secondary)
        }
    }

    static func forLamenessScore(_ score: Int) -> StatusBadge {
        switch score {
        case 1:
            return StatusBadge(text: "Lv.\(score)", color: .teal)
        case 2:
            return StatusBadge(text: "Lv.\(score)", color: .yellow)
        case 3:
            return StatusBadge(text: "Lv.\(score)", color: .orange)
        default:
            return StatusBadge(text: "Lv.\(score)", color: .red)
        }
    }

    static func forBCS(_ value: Double) -> StatusBadge {
        switch value {
        case 3.0...:
            return StatusBadge(text: String(format: "%.2f", value), color: .teal)
        case 2.5..<3.0:
            return StatusBadge(text: String(format: "%.2f", value), color: .yellow)
        default:
            return StatusBadge(text: String(format: "%.2f", value), color: .orange)
        }
    }

    static func forFeeding(_ note: String) -> StatusBadge {
        switch note {
        case "良好":
            return StatusBadge(text: "Good", color: .teal)
        case "やや少ない":
            return StatusBadge(text: "Low", color: .yellow)
        case "食欲低下":
            return StatusBadge(text: "Poor", color: .orange)
        default:
            return StatusBadge(text: note, color: .secondary)
        }
    }

    /// 採食時間（時間単位）からバッジを生成
    static func forFeedingHours(_ hours: Double) -> StatusBadge {
        let display = String(format: "%.1fh", hours)
        if hours >= 6.0 {
            return StatusBadge(text: display, color: .teal)
        } else if hours >= 4.0 {
            return StatusBadge(text: display, color: .yellow)
        } else {
            return StatusBadge(text: display, color: .orange)
        }
    }
}
