import SwiftUI

struct CowDetailView: View {
    let cow: CowData
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            // Top ID bar
            Text("\(cow.earTagNumber)  \(cow.managementNumber)")
                .font(.title3)
                .fontWeight(.semibold)
                .monospacedDigit()
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            Divider()

            // Scrollable content
            ScrollView {
                VStack(spacing: 20) {
                    headerSection
                    scoreListSection
                }
                .padding(.horizontal)
                .padding(.top, 16)
                .padding(.bottom, 16)
            }

            // Fixed footer
            Button {
                for type in HistoryType.allCases {
                    dismissWindow(value: HistoryRequest(cowID: cow.id, type: type))
                }
                dismiss()
            } label: {
                Text("Close")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .padding(.horizontal)
            .padding(.top, 12)

            Divider()
                .padding(.top, 8)
            if let lastDate = cow.lastCheckupDate {
                Text("Last Checkup: \(lastDate)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 10)
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(cow.imageFileName)
                .resizable()
                .scaledToFill()
                .frame(width: 120, height: 120)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(.secondary.opacity(0.3), lineWidth: 1)
                )

            VStack(spacing: 4) {
                if !cow.name.isEmpty {
                    Text(cow.name)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Text("\(cow.breed) / \(cow.location.barn) \(cow.location.section)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Score List

    private let labelWidth: CGFloat = 130

    private var scoreListSection: some View {
        VStack(spacing: 0) {
            // BCS Score
            if let bcs = cow.latestBCS {
                Button {
                    openWindow(value: HistoryRequest(cowID: cow.id, type: .bcs))
                } label: {
                    scoreRow(title: "BCS") {
                        StatusBadge.forBCS(bcs.value)
                    }
                }
                .buttonStyle(.plain)
                Divider()
            }

            // Lameness Score
            if let lameness = cow.latestLameness {
                Button {
                    openWindow(value: HistoryRequest(cowID: cow.id, type: .lameness))
                } label: {
                    scoreRow(title: "Lameness") {
                        StatusBadge.forLamenessScore(lameness.value)
                    }
                }
                .buttonStyle(.plain)
                Divider()
            }

            // Feeding Info
            if let feeding = cow.latestFeeding {
                Button {
                    openWindow(value: HistoryRequest(cowID: cow.id, type: .feeding))
                } label: {
                    scoreRow(title: "Feeding") {
                        if feeding.type == "Daily" {
                            StatusBadge.forFeedingHours(feeding.amount)
                        } else {
                            StatusBadge.forFeeding(feeding.note)
                        }
                    }
                }
                .buttonStyle(.plain)
                Divider()
            }

            // Health Status
            if let health = cow.latestHealth {
                Button {
                    openWindow(value: HistoryRequest(cowID: cow.id, type: .health))
                } label: {
                    scoreRow(title: "Health") {
                        StatusBadge.forHealthStatus(health.status)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private let badgeWidth: CGFloat = 80

    private func scoreRow<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack {
            Text(title)
                .font(.body)
                .frame(width: labelWidth, alignment: .leading)
            Spacer()
            content()
                .frame(width: badgeWidth)
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
    }
}
