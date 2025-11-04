//
//  ProfileView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//

import SwiftUI
import FirebaseAuth
import FirebaseFirestore

struct ProfileView: View {
    @EnvironmentObject var session: AppSession
    @State private var userData: [String: Any] = [:]
    @State private var height = ""
    @State private var weight = ""
    @State private var birthday = Date()
    @State private var followersCount = 0
    @State private var followingCount = 0
    @State private var isEditing = false

    private let db = Firestore.firestore()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {

                    // 🧍 Profile header
                    VStack(spacing: 10) {
                        // Profile picture
                        if let urlStr = userData["photoURL"] as? String,
                           let url = URL(string: urlStr) {
                            AsyncImage(url: url) { image in
                                image.resizable()
                                    .scaledToFill()
                                    .frame(width: 100, height: 100)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.gray.opacity(0.3), lineWidth: 2))
                            } placeholder: {
                                Circle()
                                    .fill(Color.gray.opacity(0.3))
                                    .frame(width: 100, height: 100)
                            }
                        } else {
                            Circle()
                                .fill(Color.gray.opacity(0.3))
                                .frame(width: 100, height: 100)
                        }

                        Text(userData["username"] as? String ?? "MoveMates User")
                            .font(.title2).bold()
                        Text(userData["email"] as? String ?? "")
                            .foregroundColor(.secondary)
                    }

                    // 📊 Followers / Following
                    HStack(spacing: 40) {
                        VStack {
                            Text("\(followersCount)")
                                .font(.headline)
                            Text("Followers")
                                .font(.subheadline)
                        }

                        VStack {
                            Text("\(followingCount)")
                                .font(.headline)
                            Text("Following")
                                .font(.subheadline)
                        }
                    }

                    // ✏️ Edit button
                    Button(action: { isEditing.toggle() }) {
                        Text(isEditing ? "Done Editing" : "Edit Profile")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(isEditing ? Color.green : Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                            .padding(.horizontal)
                    }

                    // ✨ Editable section
                    if isEditing {
                        VStack(spacing: 15) {
                            Text("Profile Info").font(.headline)

                            TextField("Height (cm)", text: $height)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)

                            TextField("Weight (lb)", text: $weight)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)

                            DatePicker("Birthday", selection: $birthday, displayedComponents: .date)
                                .datePickerStyle(.compact)

                            Button("Save Changes") {
                                saveProfile()
                            }
                            .buttonStyle(.borderedProminent)
                            .padding(.top, 10)
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                        .padding(.horizontal)
                    }

                    // 🚪 Logout button
                    Button(role: .destructive) {
                        try? Auth.auth().signOut()
                        session.isLoggedIn = false
                    } label: {
                        Text("Log Out")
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
                .padding(.top, 20)
            }
            .navigationTitle("Profile")
            .onAppear { loadUserData() }
        }
    }

    // MARK: - Firestore
    func loadUserData() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        db.collection("users").document(uid).getDocument { snapshot, _ in
            if let data = snapshot?.data() {
                userData = data
                followersCount = (data["followers"] as? [String])?.count ?? 0
                followingCount = (data["following"] as? [String])?.count ?? 0
                height = String(format: "%.2f", data["height (cm)"] as? Double ?? 0)
                weight = String(format: "%.0f", data["weight (lb)"] as? Double ?? 0)
                if let ts = data["birthday"] as? Timestamp {
                    birthday = ts.dateValue()
                }
            }
        }
    }

    func saveProfile() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        db.collection("users").document(uid).updateData([
            "height (cm)": Double(height) ?? 0,
            "weight (lb)": Double(weight) ?? 0,
            "birthday": Timestamp(date: birthday)
        ]) { error in
            if let error = error {
                print("❌ Error saving profile:", error.localizedDescription)
            } else {
                print("✅ Profile updated")
                isEditing = false
            }
        }
    }
}

