//
//  NotificationsView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/6/25.
//

import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct NotificationsView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var hasPendingRequests: Bool
    @State private var requests: [[String: Any]] = []
    @State private var acceptedUsers: [String: Bool] = [:] // uid: didFollowBack
    private let db = Firestore.firestore()

    var body: some View {
        VStack(spacing: 0) {
            // 🔙 Top Bar
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .foregroundColor(.blue)
                }
                Spacer()
                Text("Notifications")
                    .font(.headline)
                Spacer()
                Spacer().frame(width: 24)
            }
            .padding()
            .background(Color(.systemGray6))

            if requests.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "tray")
                        .font(.system(size: 45))
                        .foregroundColor(.gray.opacity(0.6))
                        .padding(.top, 60)
                    Text("You have no requests at the moment 🙂")
                        .font(.headline)
                        .foregroundColor(.gray)
                }
                Spacer()
            } else {
                List {
                    Section(header:
                        Text("Follow Requests")
                            .font(.headline)
                            .foregroundColor(.primary)
                    ) {
                        ForEach(requests.indices, id: \.self) { i in
                            let user = requests[i]
                            let uid = user["uid"] as? String ?? ""
                            HStack {
                                // Profile Picture
                                AsyncImage(url: URL(string: user["photoURL"] as? String ?? "")) { img in
                                    img.resizable()
                                        .scaledToFill()
                                        .frame(width: 45, height: 45)
                                        .clipShape(Circle())
                                } placeholder: {
                                    Circle()
                                        .fill(Color.gray.opacity(0.3))
                                        .frame(width: 45, height: 45)
                                }

                                // Username + Email
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(user["username"] as? String ?? "User")
                                        .font(.subheadline)
                                    Text(user["email"] as? String ?? "")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()

                                // Button logic
                                if acceptedUsers[uid] == nil {
                                    Button("Accept") {
                                        acceptRequest(user)
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .font(.caption)
                                } else if acceptedUsers[uid] == false {
                                    Button("Follow Back") {
                                        followBack(user)
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(.blue)
                                    .font(.caption)
                                } else if acceptedUsers[uid] == true {
                                    Button("Following") { }
                                        .buttonStyle(.bordered)
                                        .tint(.gray)
                                        .font(.caption)
                                        .disabled(true)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .onAppear { fetchRequests() }
        .onDisappear {
            // Clear when leaving Notifications
            requests.removeAll()
            acceptedUsers.removeAll()
            hasPendingRequests = false
        }
        .navigationBarBackButtonHidden(true)
    }

    // MARK: - Fetch Requests
    private func fetchRequests() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        db.collection("users").document(uid).getDocument { snap, _ in
            if let data = snap?.data(),
               let reqIDs = data["follow_requests"] as? [String],
               !reqIDs.isEmpty {
                db.collection("users")
                    .whereField("uid", in: reqIDs)
                    .getDocuments { snap2, _ in
                        requests = snap2?.documents.map { $0.data() } ?? []
                        hasPendingRequests = !requests.isEmpty
                    }
            } else {
                requests = []
                hasPendingRequests = false
            }
        }
    }

    // MARK: - Accept Request
    private func acceptRequest(_ user: [String: Any]) {
        guard let currentUID = Auth.auth().currentUser?.uid,
              let requesterUID = user["uid"] as? String else { return }

        let userRef = db.collection("users").document(currentUID)
        let requesterRef = db.collection("users").document(requesterUID)

        // ✅ Update Firestore relationships
        userRef.updateData([
            "followers": FieldValue.arrayUnion([requesterUID]),
            "follow_requests": FieldValue.arrayRemove([requesterUID])
        ])
        requesterRef.updateData([
            "following": FieldValue.arrayUnion([currentUID])
        ])

        // ✅ Show “Follow Back” after accepting
        acceptedUsers[requesterUID] = false
    }

    // MARK: - Follow Back
    private func followBack(_ user: [String: Any]) {
        guard let currentUID = Auth.auth().currentUser?.uid,
              let otherUID = user["uid"] as? String else { return }

        let userRef = db.collection("users").document(currentUID)
        let otherRef = db.collection("users").document(otherUID)

        userRef.updateData([
            "following": FieldValue.arrayUnion([otherUID])
        ])
        otherRef.updateData([
            "followers": FieldValue.arrayUnion([currentUID])
        ])

        // ✅ Update state visually
        acceptedUsers[otherUID] = true
    }
}

