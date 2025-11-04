//
//  SearchView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/5/25.
//

import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct SearchView: View {
    @State private var query = ""
    @State private var results: [[String: Any]] = []
    @State private var selectedUser: [String: Any]? = nil
    private let db = Firestore.firestore()

    var body: some View {
        NavigationStack {
            VStack {
                // 🔍 Search bar
                HStack {
                    TextField("Search by name or email", text: $query)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .padding(.horizontal)
                        .onChange(of: query) { _ in
                            performSearch()
                        }

                    Button(action: performSearch) {
                        Image(systemName: "magnifyingglass")
                            .font(.title3)
                            .padding(.trailing, 10)
                    }
                }
                .padding(.top, 10)

                // 📋 Results
                if results.isEmpty && !query.isEmpty {
                    Text("No users found")
                        .foregroundColor(.secondary)
                        .padding(.top, 40)
                } else {
                    List {
                        ForEach(results.indices, id: \.self) { i in
                            let user = results[i]
                            HStack(spacing: 15) {
                                // Profile picture
                                if let urlStr = user["photoURL"] as? String,
                                   let url = URL(string: urlStr) {
                                    AsyncImage(url: url) { image in
                                        image.resizable()
                                            .scaledToFill()
                                            .frame(width: 50, height: 50)
                                            .clipShape(Circle())
                                    } placeholder: {
                                        Circle()
                                            .fill(Color.gray.opacity(0.3))
                                            .frame(width: 50, height: 50)
                                    }
                                } else {
                                    Circle()
                                        .fill(Color.gray.opacity(0.3))
                                        .frame(width: 50, height: 50)
                                }

                                VStack(alignment: .leading) {
                                    Text(user["username"] as? String ?? "Unknown")
                                        .font(.headline)
                                    Text(user["email"] as? String ?? "")
                                        .font(.subheadline)
                                        .foregroundColor(.secondary)
                                }

                                Spacer()
                            }
                            .padding(.vertical, 5)
                            .contentShape(Rectangle())
                            .onTapGesture {
                                selectedUser = user
                            }
                        }
                    }
                    .listStyle(.plain)
                }

                Spacer()
            }
            .navigationTitle("Search")
            .navigationDestination(isPresented: Binding(get: { selectedUser != nil }, set: { if !$0 { selectedUser = nil } })) {
                if let user = selectedUser {
                    UserProfileView(user: user)
                }
            }
        }
    }

    // MARK: - Firestore Search Logic
    func performSearch() {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else {
            results.removeAll()
            return
        }

        db.collection("users").getDocuments { snapshot, error in
            if let docs = snapshot?.documents {
                let allUsers = docs.map { $0.data() }

                results = allUsers.filter {
                    let name = ($0["username"] as? String ?? "").lowercased()
                    let email = ($0["email"] as? String ?? "").lowercased()
                    return name.contains(trimmed) || email.contains(trimmed)
                }

                if let uid = Auth.auth().currentUser?.uid {
                    results.removeAll(where: { ($0["uid"] as? String) == uid })
                }
            } else if let error = error {
                print("❌ Search error:", error.localizedDescription)
            }
        }
    }
}

