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
    @State private var showFollowRequests = false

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

            // 📬 Content Area
            VStack(spacing: 20) {
                Button(action: { showFollowRequests = true }) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Follow Requests")
                                .font(.headline)
                                .foregroundColor(.primary)
                            Text("\(requests.count)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundColor(.gray)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .background(Color(.systemGray5))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    )
                    .padding(.horizontal)
                }

                // Optional red indicator on card when new requests exist
                if !requests.isEmpty {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 10, height: 10)
                        .offset(x: 140, y: -60)
                }
            }

            Spacer()
        }
        .onAppear { fetchRequests() }
        .navigationDestination(isPresented: $showFollowRequests) {
            FollowRequestsList(requests: $requests, hasPendingRequests: $hasPendingRequests)
        }
        .navigationBarBackButtonHidden(true)
    }

    // MARK: - Firestore Logic
    private func fetchRequests() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        db.collection("users").document(uid).getDocument { snap, _ in
            if let data = snap?.data(),
               let reqIDs = data["follow_requests"] as? [String],
               !reqIDs.isEmpty {
                db.collection("users").whereField("uid", in: reqIDs).getDocuments { snap2, _ in
                    requests = snap2?.documents.map { $0.data() } ?? []
                    hasPendingRequests = !requests.isEmpty
                }
            } else {
                requests = []
                hasPendingRequests = false
            }
        }
    }
}

