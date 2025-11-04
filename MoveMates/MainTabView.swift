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
            
            SearchView()
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }

            RecordView()
                .tabItem {
                    Label("Record", systemImage: "dot.radiowaves.left.and.right")
                }
            
            
            LeaderboardView()
                            .tabItem {
                                Label("Leaderboard", systemImage: "trophy.fill")
                            }

            ProfileView()
                .tabItem {
                    Label("Profile", systemImage: "person.crop.circle")
                }
        }
    }
}

