//
//  FeedView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct FeedView: View {
    @State private var selectedSegment = "Everyone"
    @State private var globalFeed: [RunActivity] = []
    @State private var myFeed: [RunActivity] = []
    @State private var selectedActivity: RunActivity? = nil
    @State private var showNotifications = false
    @State private var hasPendingRequests = false

    private let db = Firestore.firestore()

    var body: some View {
        NavigationStack {
            VStack {
                // 🧭 Segmented Picker
                Picker("", selection: $selectedSegment) {
                    Text("Everyone").tag("Everyone")
                    Text("Me").tag("Me")
                }
                .pickerStyle(SegmentedPickerStyle())
                .padding(.horizontal)
                .padding(.top, 8)

                // 📜 Feed Scroll
                ScrollView {
                    VStack(spacing: 15) {
                        if selectedSegment == "Everyone" {
                            ForEach(globalFeed, id: \.id) { activity in
                                ActivityCard(activity: activity)
                                    .onTapGesture {
                                        selectedActivity = activity
                                    }
                            }
                        } else {
                            ForEach(myFeed, id: \.id) { activity in
                                ActivityCard(activity: activity)
                                    .onTapGesture {
                                        selectedActivity = activity
                                    }
                            }
                        }
                    }
                    .padding(.horizontal)
                    .padding(.top, 10)
                }
                .refreshable {
                    fetchFeeds()
                }
            }
            .navigationTitle("Feed")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    VStack {
                        Spacer(minLength: 100) // 👈 lowers the icon slightly to align with “Feed”
                        Button(action: { showNotifications = true }) {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: "tray.fill") // 📬 mailbox icon
                                    .font(.system(size: 18))
                                    .foregroundColor(.primary)
                                    .padding(.top, 2) // slight offset for balance

                                if hasPendingRequests {
                                    Circle()
                                        .fill(Color.red)
                                        .frame(width: 8, height: 8)
                                        .offset(x: 6, y: -4)
                                }
                            }
                        }
                        .accessibilityLabel("Notifications")
                    }
                }
            }
            .navigationDestination(isPresented: $showNotifications) {
                NotificationsView(hasPendingRequests: $hasPendingRequests)
            }
            .onAppear {
                fetchFeeds()
                listenForFollowRequests()
            }
            .navigationDestination(item: $selectedActivity) { activity in
                RunDetailView(activity: activity, onDelete: {
                    deleteActivity(activity)
                })
            }
        }
    }

    // MARK: - Listen for Follow Requests
    func listenForFollowRequests() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        db.collection("users").document(uid).addSnapshotListener { snapshot, _ in
            if let data = snapshot?.data(),
               let requests = data["follow_requests"] as? [String] {
                hasPendingRequests = !requests.isEmpty
            }
        }
    }

    // MARK: - Fetch Feeds
    func fetchFeeds() {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        // 🔹 Fetch global feed
        db.collection("feed")
            .order(by: "timestamp", descending: true)
            .getDocuments { snapshot, error in
                if let docs = snapshot?.documents {
                    globalFeed = docs.map { RunActivity(id: $0.documentID, data: $0.data()) }
                }
            }

        // 🔹 Fetch personal feed
        db.collection("users").document(uid)
            .collection("activities")
            .order(by: "timestamp", descending: true)
            .getDocuments { snapshot, error in
                if let docs = snapshot?.documents {
                    myFeed = docs.map { RunActivity(id: $0.documentID, data: $0.data()) }
                }
            }
    }

    // MARK: - Delete Run (only in Me section)
    func deleteActivity(_ activity: RunActivity) {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        db.collection("users").document(uid)
            .collection("activities").document(activity.id)
            .delete { error in
                if let error = error {
                    print("❌ Failed to delete from user log:", error.localizedDescription)
                } else {
                    print("✅ Deleted from user log")

                    // Delete from feed
                    db.collection("feed")
                        .whereField("timestamp", isEqualTo: activity.timestamp)
                        .getDocuments { snapshot, error in
                            if let docs = snapshot?.documents {
                                for doc in docs {
                                    doc.reference.delete()
                                }
                                print("✅ Deleted from feed")
                            }
                        }

                    // Remove locally
                    myFeed.removeAll { $0.id == activity.id }
                }
            }
    }
}

