//
//  ContentView.swift
//  CowVision2
//
//  Created by Remon Nakashima on 2026/02/13.
//

import SwiftUI

struct ContentView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openWindow) private var openWindow
    @State private var viewModel = CowDetectionViewModel()

    var body: some View {
        VStack(spacing: 0) {
            // Upper controls: Camera, Search field, Search button
            HStack(spacing: 8) {
                Button {
                    Task {
                        await viewModel.detectFromScreenshot()
                    }
                } label: {
                    Image(systemName: "camera.fill")
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .help("Scan")

                TextField("Ear Tag", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(.thickMaterial, in: RoundedRectangle(cornerRadius: 8))
                    .onSubmit {
                        Task { await viewModel.searchByEarTag() }
                    }

                Button {
                    Task { await viewModel.searchByEarTag() }
                } label: {
                    Image(systemName: "magnifyingglass")
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .help("Search")
            }
            .padding(.horizontal, 12)
            .padding(.top, 18)
            .padding(.bottom, 10)

            Divider()

            // Results area
            if viewModel.isSearching {
                Spacer()
                ProgressView("Searching...")
                Spacer()
            } else if let error = viewModel.errorMessage {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text(error)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal)
                Spacer()
            } else if viewModel.detectionResults.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "cow.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("Scan with camera\nor search by ear tag")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                Spacer()
            } else {
                ResultListView(results: viewModel.detectionResults) { cow in
                    openWindow(value: cow.id)
                }
            }
        }
        .frame(width: 300, height: 500)
    }
}

#Preview(windowStyle: .automatic) {
    ContentView()
        .environment(AppModel())
}
