//
//  MoveMatesApp.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//

import SwiftUI
import Firebase
import GoogleSignIn

@main
struct MoveMatesApp: App {
    init() {
        FirebaseApp.configure()

        // ✅ Pass the CLIENT_ID to Google Sign-In
        if let clientID = FirebaseApp.app()?.options.clientID {
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

