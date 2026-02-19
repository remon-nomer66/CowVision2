import SwiftUI
import Charts

enum HistoryType: String, Codable, Hashable, CaseIterable {
    case bcs
    case lameness
    case feeding
    case health
}

struct HistoryRequest: Codable, Hashable {
    let cowID: String
    let type: HistoryType
}

struct HistoryDataPoint: Identifiable {
    let id: String
    let date: String
    let value: Double

    init(date: String, value: Double) {
        self.id = date
        self.date = date
        self.value = value
    }

    private static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    var parsedDate: Date {
        Self.dateFormatter.date(from: date) ?? Date()
    }
}

struct HistoryChartView: View {
    let title: String
    let dataPoints: [HistoryDataPoint]
    var labels: [Double: String]? = nil

    @State private var chartDate: Date = Date()
    @State private var scrolledID: String?
    @State private var scrollTarget: String?
    @State private var isSyncing = false

    private var sortedPoints: [HistoryDataPoint] {
        dataPoints.sorted { $0.date < $1.date }
    }

    private let visibleDays: Double = 90

    init(title: String, dataPoints: [HistoryDataPoint], labels: [Double: String]? = nil) {
        self.title = title
        self.dataPoints = dataPoints
        self.labels = labels
        let sorted = dataPoints.sorted { $0.date < $1.date }
        if let latestDate = sorted.last?.parsedDate,
           let start = Calendar.current.date(byAdding: .day, value: -85, to: latestDate) {
            _chartDate = State(initialValue: start)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Fixed header
            Text(title)
                .font(.title3)
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            Divider()

            // Chart (fixed, horizontally scrollable)
            chartSection
                .padding(.horizontal)
                .padding(.top, 16)

            // Record list (vertically scrollable in fixed area)
            recordListSection
                .padding(.horizontal)
                .padding(.top, 12)
                .padding(.bottom, 16)
        }
    }

    // MARK: - Chart

    private var chartSection: some View {
        Chart(sortedPoints) { point in
            LineMark(
                x: .value("Date", point.parsedDate),
                y: .value("Value", point.value)
            )
            .interpolationMethod(.catmullRom)
            .foregroundStyle(.blue)

            PointMark(
                x: .value("Date", point.parsedDate),
                y: .value("Value", point.value)
            )
            .foregroundStyle(.blue)
        }
        .chartScrollableAxes(.horizontal)
        .chartXVisibleDomain(length: 3600 * 24 * visibleDays)
        .chartScrollPosition(x: $chartDate)
        .chartYAxis {
            if let labels = labels {
                AxisMarks(values: Array(labels.keys).sorted()) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let v = value.as(Double.self), let label = labels[v] {
                            Text(label)
                        }
                    }
                }
            } else {
                AxisMarks()
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 15)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
            }
        }
        .frame(height: 220)
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onChange(of: chartDate) { _, newDate in
            guard !isSyncing else { return }
            isSyncing = true
            let centerDate = newDate.addingTimeInterval(3600 * 24 * visibleDays / 2)
            if let nearest = dataPoints.min(by: {
                abs($0.parsedDate.timeIntervalSince(centerDate)) < abs($1.parsedDate.timeIntervalSince(centerDate))
            }) {
                scrollTarget = nearest.id
            }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                isSyncing = false
            }
        }
    }

    // MARK: - Record List

    private var recordListSection: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(dataPoints) { point in
                        VStack(spacing: 0) {
                            HStack {
                                Text(point.date)
                                    .font(.body)
                                    .monospacedDigit()
                                Spacer()
                                if let labels = labels, let label = labels[point.value] {
                                    Text(label)
                                        .font(.body)
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text(String(format: "%.2f", point.value))
                                        .font(.body)
                                        .foregroundStyle(.secondary)
                                        .monospacedDigit()
                                }
                            }
                            .padding(.vertical, 8)
                            .padding(.horizontal, 16)

                            if point.id != dataPoints.last?.id {
                                Divider()
                            }
                        }
                        .id(point.id)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollPosition(id: $scrolledID, anchor: .top)
            .onChange(of: scrollTarget) { _, target in
                guard let target else { return }
                withAnimation(.easeInOut(duration: 0.2)) {
                    proxy.scrollTo(target, anchor: .center)
                }
                scrollTarget = nil
            }
        }
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .onChange(of: scrolledID) { _, newID in
            guard !isSyncing, let newID else { return }
            isSyncing = true
            if let record = dataPoints.first(where: { $0.id == newID }),
               let targetDate = Calendar.current.date(
                   byAdding: .day,
                   value: -Int(visibleDays / 2),
                   to: record.parsedDate
               ) {
                chartDate = targetDate
            }
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                isSyncing = false
            }
        }
    }
}

// MARK: - Window Wrapper

struct HistoryChartWindowView: View {
    let request: HistoryRequest

    private var cow: CowData? {
        CowDatabaseLoader.shared.findById(request.cowID)
    }

    var body: some View {
        if let cow = cow {
            chartContent(for: cow)
                .frame(height: 620)
        } else {
            Text("No data found")
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func chartContent(for cow: CowData) -> some View {
        switch request.type {
        case .bcs:
            HistoryChartView(
                title: "BCS History",
                dataPoints: cow.bcsScores.map { HistoryDataPoint(date: $0.date, value: $0.value) }
            )
        case .lameness:
            HistoryChartView(
                title: "Lameness History",
                dataPoints: cow.lamenessScores.map { HistoryDataPoint(date: $0.date, value: Double($0.value)) }
            )
        case .feeding:
            HistoryChartView(
                title: "Feeding History",
                dataPoints: cow.feedingRecords.map { HistoryDataPoint(date: $0.date, value: $0.amount) }
            )
        case .health:
            HistoryChartView(
                title: "Health History",
                dataPoints: cow.healthRecords.map {
                    HistoryDataPoint(date: $0.date, value: Self.healthStatusToValue($0.status))
                },
                labels: [3.0: "Good", 2.0: "Caution", 1.0: "Monitor"]
            )
        }
    }

    private static func healthStatusToValue(_ status: String) -> Double {
        switch status {
        case "良好": return 3.0
        case "注意": return 2.0
        case "要観察": return 1.0
        default: return 0.0
        }
    }
}
