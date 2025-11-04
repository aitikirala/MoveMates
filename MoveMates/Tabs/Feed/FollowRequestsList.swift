//
//  FollowRequestsList.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//


//
//  FollowRequestsList.swift
//  MoveMates
//

import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct FollowRequestsList: View {
    @Binding var requests: [[String: Any]]
    @Binding var hasPendingRequests: Bool
    private let db = Firestore.firestore()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack {
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .foregroundColor(.blue)
                }
                Spacer()
                Text("Follow Requests")
                    .font(.headline)
                Spacer()
                Spacer().frame(width: 24)
            }
            .padding()
            .background(Color(.systemGray6))

            List {
                ForEach(requests.indices, id: \.self) { i in
                    let user = requests[i]
                    HStack {
                        AsyncImage(url: URL(string: user["photoURL"] as? String ?? "")) { img in
                            img.resizable()
                                .scaledToFill()
                                .frame(width: 45, height: 45)
                                .clipShape(Circle())
                        } placeholder: {
                            Circle().fill(Color.gray.opacity(0.3))
                                .frame(width: 45, height: 45)
                        }

                        VStack(alignment: .leading) {
                            Text(user["username"] as? String ?? "User")
                                .font(.subheadline)
                            Text(user["email"] as? String ?? "")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }

                        Spacer()

                        Button("Accept") {
                            acceptRequest(user)
                        }
                        .buttonStyle(.borderedProminent)
                        .font(.caption)
                    }
                    .padding(.vertical, 4)
                }
            }
            .listStyle(.plain)
        }
        .navigationBarBackButtonHidden(true)
    }

    private func acceptRequest(_ user: [String: Any]) {
        guard let currentUID = Auth.auth().currentUser?.uid,
              let requesterUID = user["uid"] as? String else { return }

        let userRef = db.collection("users").document(currentUID)
        let requesterRef = db.collection("users").document(requesterUID)

        userRef.updateData([
            "followers": FieldValue.arrayUnion([requesterUID]),
            "follow_requests": FieldValue.arrayRemove([requesterUID])
        ])
        requesterRef.updateData([
            "following": FieldValue.arrayUnion([currentUID])
        ])

        requests.removeAll(where: { ($0["uid"] as? String) == requesterUID })
        hasPendingRequests = !requests.isEmpty
    }
}
