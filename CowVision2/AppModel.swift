//
//  AppModel.swift
//  CowVision2
//
//  Created by Remon Nakashima on 2026/02/13.
//

import SwiftUI

/// Maintains app-wide state
@MainActor
@Observable
class AppModel {
    let immersiveSpaceID = "ImmersiveSpace"
    enum ImmersiveSpaceState {
        case closed
        case inTransition
        case open
    }
    var immersiveSpaceState = ImmersiveSpaceState.closed

    enum ProcessingState {
        case idle
        case scanning
        case searching
    }
    var processingState = ProcessingState.idle
    var detectionResults: [DetectionResult] = []
    var searchText: String = ""
    var selectedCowID: String?
}
