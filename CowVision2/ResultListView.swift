import SwiftUI

struct ResultListView: View {
    let results: [DetectionResult]
    let onSelect: (CowData) -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                ForEach(results) { result in
                    ResultRowView(result: result)
                        .contentShape(RoundedRectangle(cornerRadius: 10))
                        .onTapGesture {
                            if let cow = result.cowData {
                                onSelect(cow)
                            }
                        }
                        .hoverEffect()
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
        }
    }
}

struct ResultRowView: View {
    let result: DetectionResult

    var body: some View {
        HStack(spacing: 12) {
            Text(result.earTagNumber)
                .font(.body.monospaced())

            if let cow = result.cowData {
                Text(cow.managementNumber)
                    .font(.body.monospaced())

                Text(cow.name)
                    .font(.body)
            }

            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
    }
}
