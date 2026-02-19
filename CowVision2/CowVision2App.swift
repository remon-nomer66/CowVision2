//
//  CowVision2App.swift
//  CowVision2
//
//  Created by Remon Nakashima on 2026/02/13.
//

import SwiftUI

@main
struct CowVision2App: App {

    @State private var appModel = AppModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(appModel)
        }
        .defaultSize(width: 300, height: 520)
        .windowResizability(.contentSize)

        WindowGroup(for: String.self) { $cowID in
            if let cowID,
               let cow = CowDatabaseLoader.shared.findById(cowID) {
                CowDetailView(cow: cow)
                    .environment(appModel)
            }
        }
        .defaultSize(width: 350, height: 600)
        .windowResizability(.contentSize)

        WindowGroup(for: HistoryRequest.self) { $request in
            if let request {
                HistoryChartWindowView(request: request)
            }
        }
        .defaultSize(width: 400, height: 620)
        .windowResizability(.contentSize)

        ImmersiveSpace(id: appModel.immersiveSpaceID) {
            ImmersiveView()
                .environment(appModel)
                .onAppear {
                    appModel.immersiveSpaceState = .open
                }
                .onDisappear {
                    appModel.immersiveSpaceState = .closed
                }
        }
        .immersionStyle(selection: .constant(.mixed), in: .mixed)
     }
}
