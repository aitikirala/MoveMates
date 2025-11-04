//
//  LeaderboardView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//


//
//  LeaderboardView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/8/25.
//

import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct LeaderboardView: View {
    @State private var leaderboard: [[String: Any]] = []
    private let db = Firestore.firestore()

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                Text("🏆 Leaderboard")
                    .font(.largeTitle)
                    .bold()
                    .padding(.top, 10)

                if leaderboard.isEmpty {
                    Spacer()
                    ProgressView("Loading...")
                        .padding()
                    Spacer()
                } else {
                    List {
                        ForEach(leaderboard.indices, id: \.self) { i in
                            let user = leaderboard[i]
                            HStack(spacing: 15) {
                                Text("\(i + 1).")
                                    .font(.headline)
                                    .frame(width: 25)

                                if let urlStr = user["photoURL"] as? String,
                                   let url = URL(string: urlStr) {
                                    AsyncImage(url: url) { image in
                                        image.resizable()
                                            .scaledToFill()
                                            .frame(width: 45, height: 45)
                                            .clipShape(Circle())
                                    } placeholder: {
                                        Circle()
                                            .fill(Color.gray.opacity(0.3))
                                            .frame(width: 45, height: 45)
                                    }
                                }

                                VStack(alignment: .leading) {
                                    Text(user["username"] as? String ?? "Unknown")
                                        .font(.headline)
                                    Text("\(Int(user["totalPoints"] as? Double ?? 0)) pts")
                                        .foregroundColor(.secondary)
                                        .font(.subheadline)
                                }

                                Spacer()
                            }
                            .padding(.vertical, 6)
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .onAppear(perform: fetchLeaderboard)
        }
    }

    // MARK: - Firestore
    private func fetchLeaderboard() {
        guard let uid = Auth.auth().currentUser?.uid else { return }

        db.collection("users").document(uid).getDocument { snapshot, _ in
            guard let userData = snapshot?.data(),
                  let following = userData["following"] as? [String] else {
                return
            }

            // include yourself + following users
            let userIDs = following + [uid]

            db.collection("users").whereField("uid", in: userIDs).getDocuments { snap, _ in
                if let docs = snap?.documents {
                    let allUsers = docs.map { $0.data() }
                    leaderboard = allUsers.sorted {
                        ($0["totalPoints"] as? Double ?? 0) > ($1["totalPoints"] as? Double ?? 0)
                    }
                }
            }
        }
    }
}
