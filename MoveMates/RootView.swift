//
//  RootView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//


import SwiftUI
import FirebaseAuth

final class AppSession: ObservableObject {
    @Published var isLoggedIn: Bool = Auth.auth().currentUser != nil
}

struct RootView: View {
    @StateObject var session = AppSession()

    var body: some View {
        Group {
            if session.isLoggedIn {
                MainTabView()
                    .environmentObject(session)
            } else {
                AuthView()
                    .environmentObject(session)
            }
        }
        .onAppear {
            _ = Auth.auth().addStateDidChangeListener { _, user in
                withAnimation {
                    session.isLoggedIn = (user != nil)
                }
            }
        }
    }
}
