//
//  MainTabView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//




import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            FeedView()
                .tabItem {
                    Label("Feed", systemImage: "person.3")
                }

            RecordView()
                .tabItem {
                    Label("Record", systemImage: "dot.radiowaves.left.and.right")
                }
            SearchView()
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }

            ProfileView()
                .tabItem {
                    Label("Profile", systemImage: "person.crop.circle")
                }
        }
    }
}

