//
//  UserProfileView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//


//
//  UserProfileView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/7/25.
//

import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct UserProfileView: View {
    var user: [String: Any]
    @State private var isFollowing = false
    @State private var followersCount = 0
    @State private var followingCount = 0
    @State private var showUnfollowAlert = false

    private let db = Firestore.firestore()

    var body: some View {
        VStack(spacing: 20) {
            // Profile picture
            if let urlStr = user["photoURL"] as? String,
               let url = URL(string: urlStr) {
                AsyncImage(url: url) { image in
                    image.resizable()
                        .scaledToFill()
                        .frame(width: 90, height: 90)
                        .clipShape(Circle())
                } placeholder: {
                    Circle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 90, height: 90)
                }
            }

            // Username
            Text(user["username"] as? String ?? "Unknown")
                .font(.title2)
                .bold()

            // Followers / Following
            HStack(spacing: 30) {
                VStack {
                    Text("\(followersCount)")
                        .font(.headline)
                    Text("Followers")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                VStack {
                    Text("\(followingCount)")
                        .font(.headline)
                    Text("Following")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            // Follow Button
            Button(action: {
                if isFollowing {
                    showUnfollowAlert = true
                } else {
                    sendFollowRequest()
                }
            }) {
                Text(isFollowing ? "Following" : "Follow")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isFollowing ? Color.gray.opacity(0.4) : Color.blue)
                    .foregroundColor(isFollowing ? .black : .white)
                    .cornerRadius(10)
                    .padding(.horizontal)
            }
            .confirmationDialog("Are you sure you want to unfollow this user?", isPresented: $showUnfollowAlert, titleVisibility: .visible) {
                Button("Unfollow", role: .destructive) { unfollowUser() }
                Button("Cancel", role: .cancel) {}
            }

            Spacer()
        }
        .padding(.top, 40)
        .onAppear {
            fetchCounts()
            checkFollowStatus()
        }
    }

    // MARK: - Firestore Logic

    private func fetchCounts() {
        followersCount = (user["followers"] as? [String])?.count ?? 0
        followingCount = (user["following"] as? [String])?.count ?? 0
    }

    private func checkFollowStatus() {
        guard let currentUID = Auth.auth().currentUser?.uid,
              let userFollowers = user["followers"] as? [String] else { return }
        isFollowing = userFollowers.contains(currentUID)
    }

    private func sendFollowRequest() {
        guard let targetUID = user["uid"] as? String,
              let currentUID = Auth.auth().currentUser?.uid else { return }

        let userRef = db.collection("users").document(targetUID)
        userRef.updateData([
            "follow_requests": FieldValue.arrayUnion([currentUID])
        ]) { error in
            if let error = error {
                print("❌ Error sending follow request:", error.localizedDescription)
            } else {
                print("✅ Follow request sent to \(targetUID)")
            }
        }
    }

    private func unfollowUser() {
        guard let targetUID = user["uid"] as? String,
              let currentUID = Auth.auth().currentUser?.uid else { return }

        let userRef = db.collection("users").document(targetUID)
        let currentRef = db.collection("users").document(currentUID)

        userRef.updateData([
            "followers": FieldValue.arrayRemove([currentUID])
        ])
        currentRef.updateData([
            "following": FieldValue.arrayRemove([targetUID])
        ])

        isFollowing = false
        followersCount -= 1
    }
}
