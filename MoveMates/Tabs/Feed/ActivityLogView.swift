//
//  ActivityLogView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/4/25.
//

import SwiftUI
import FirebaseFirestore
import FirebaseAuth

// MARK: - Data Model
struct RunActivity: Identifiable, Hashable {
    var id: String
    var date: String
    var distance: Double
    var time: String
    var avgPace: Double
    var currPace: Double
    var steps: Int
    var mapURL: String
    var notes: String
    var timestamp: Timestamp

    init(id: String, data: [String: Any]) {
        self.id = id
        self.date = data["date"] as? String ?? ""
        self.distance = data["distance_mi"] as? Double ?? 0
        self.time = data["time_formatted"] as? String ?? ""
        self.avgPace = data["avg_pace_min_per_mi"] as? Double ?? 0
        self.currPace = data["curr_pace_min_per_mi"] as? Double ?? 0
        self.steps = data["steps"] as? Int ?? 0
        self.mapURL = data["map_image_url"] as? String ?? ""
        self.notes = data["notes"] as? String ?? ""
        self.timestamp = data["timestamp"] as? Timestamp ?? Timestamp()
    }
}

// MARK: - Activity Log View
struct ActivityLogView: View {
    @State private var activities: [RunActivity] = []
    @State private var selectedActivity: RunActivity? = nil
    private let db = Firestore.firestore()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 15) {
                    ForEach(activities, id: \.id) { activity in
                        ActivityCard(activity: activity)
                            .onTapGesture {
                                selectedActivity = activity
                            }
                    }
                }
                .padding(.horizontal)
                .padding(.top, 10)
            }
            .navigationTitle("My Log")
            .onAppear {
                fetchActivities()
            }
            .refreshable {
                fetchActivities()
            }
            // Opens detailed view
            .navigationDestination(item: $selectedActivity) { activity in
                RunDetailView(activity: activity, onDelete: {
                    deleteActivity(activity)
                })
            }
        }
    }

    // MARK: - Firestore: Fetch Activities
    func fetchActivities() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        db.collection("users").document(uid)
            .collection("activities")
            .order(by: "timestamp", descending: true)
            .getDocuments { snapshot, error in
                if let docs = snapshot?.documents {
                    activities = docs.map { RunActivity(id: $0.documentID, data: $0.data()) }
                } else if let error = error {
                    print("⚠️ Error fetching activities:", error.localizedDescription)
                }
            }
    }

    // MARK: - Firestore: Delete Activity (from both log and feed)
    func deleteActivity(_ activity: RunActivity) {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        // 1. Delete from user’s personal log
        db.collection("users").document(uid)
            .collection("activities").document(activity.id)
            .delete { error in
                if let error = error {
                    print("❌ Failed to delete from user log:", error.localizedDescription)
                } else {
                    print("✅ Deleted from user log")

                    // 2. Delete from global feed (by matching timestamp + distance)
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

                    // 3. Remove from local list
                    activities.removeAll { $0.id == activity.id }
                }
            }
    }
}

// MARK: - Activity Card
struct ActivityCard: View {
    var activity: RunActivity

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(activity.date)
                    .font(.headline)
                Text("Distance: \(String(format: "%.2f", activity.distance)) mi")
                    .font(.subheadline)
                Text("Time: \(activity.time)")
                    .font(.subheadline)
                Text("Avg Pace: \(String(format: "%.2f", activity.avgPace)) min/mi")
                    .font(.subheadline)
            }

            Spacer()

            // Thumbnail map image
            AsyncImage(url: URL(string: activity.mapURL)) { image in
                image.resizable()
                    .scaledToFill()
                    .frame(width: 100, height: 80)
                    .cornerRadius(10)
                    .clipped()
            } placeholder: {
                ProgressView().frame(width: 100, height: 80)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .shadow(radius: 1)
    }
}

// MARK: - Run Detail View
struct RunDetailView: View {
    var activity: RunActivity
    var onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                AsyncImage(url: URL(string: activity.mapURL)) { image in
                    image.resizable()
                        .scaledToFit()
                        .cornerRadius(12)
                        .shadow(radius: 5)
                        .padding(.horizontal)
                } placeholder: {
                    ProgressView()
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(activity.date)
                        .font(.headline)
                    Text(String(format: "🏃 Distance: %.2f mi", activity.distance))
                    Text("⏱ Time: \(activity.time)")
                    Text(String(format: "⚡ Avg Pace: %.2f min/mi", activity.avgPace))
                    Text(String(format: "🔥 Current Pace: %.2f min/mi", activity.currPace))
                    Text("👣 Steps: \(activity.steps)")
                }
                .font(.headline)
                .padding()

                if !activity.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Notes:")
                            .font(.headline)
                        Text(activity.notes)
                            .italic()
                    }
                    .padding(.horizontal)
                }

                Button(role: .destructive) {
                    onDelete()
                    dismiss()
                } label: {
                    Text("Delete Run")
                        .bold()
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.red)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                        .padding(.horizontal)
                }

                Spacer()
            }
            .padding(.vertical)
        }
        .navigationTitle("Run Details")
    }
}

