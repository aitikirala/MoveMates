//
//  RunSummaryView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//

import SwiftUI
import FirebaseFirestore
import FirebaseAuth
import FirebaseStorage
import MapKit

struct RunSummaryView: View {
    var distance: Double
    var timeFormatted: String
    var avgPace: Double
    var currPace: Double
    var steps: Int
    var mapSnapshot: UIImage
    
    @Environment(\.presentationMode) var presentationMode
    @State private var notes = ""
    @State private var isSaving = false
    @State private var saveMessage = ""

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text("Run Summary")
                    .font(.largeTitle)
                    .bold()

                // 🗺 Map Snapshot
                Image(uiImage: mapSnapshot)
                    .resizable()
                    .scaledToFit()
                    .cornerRadius(12)
                    .shadow(radius: 5)
                    .padding(.horizontal)

                // 📊 Stats
                VStack(alignment: .leading, spacing: 8) {
                    Text(String(format: "🏃 Distance: %.2f mi", distance))
                    Text("⏱ Time: \(timeFormatted)")
                    Text(String(format: "⚡ Avg Pace: %.2f min/mi", avgPace))
                    Text(String(format: "🔥 Current Pace: %.2f min/mi", currPace))
                    Text("👣 Steps: \(steps)")
                }
                .font(.headline)
                .padding()

                // 📝 Notes
                VStack(alignment: .leading) {
                    Text("Notes:")
                        .font(.headline)
                    TextEditor(text: $notes)
                        .frame(height: 100)
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.4)))
                }
                .padding(.horizontal)

                // 💾 Save Button
                if isSaving {
                    ProgressView("Saving run...")
                        .padding()
                } else {
                    Button(action: saveRun) {
                        Text("Save Run")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(10)
                            .padding(.horizontal)
                    }
                }

                // ✅ Status message
                if !saveMessage.isEmpty {
                    Text(saveMessage)
                        .font(.subheadline)
                        .foregroundColor(saveMessage.contains("❌") ? .red : .green)
                        .padding(.top, 5)
                }

                Spacer()
            }
            .padding(.vertical)
        }
    }

    // MARK: - Save to Firestore + Storage
    func saveRun() {
        guard let user = Auth.auth().currentUser else {
            saveMessage = "❌ You must be logged in to save runs."
            return
        }

        let uid = user.uid
        isSaving = true
        saveMessage = ""

        let db = Firestore.firestore()
        let storage = Storage.storage()
        let ref = storage.reference().child("map_images/\(UUID().uuidString).jpg")

        // Convert map snapshot to JPEG
        guard let imageData = mapSnapshot.jpegData(compressionQuality: 0.8),
              imageData.count > 0 else {
            print("⚠️ No valid map snapshot data to upload")
            saveMessage = "❌ No valid map snapshot to upload."
            isSaving = false
            return
        }

        print("✅ Image data size:", imageData.count, "bytes")
        print("Uploading to path:", ref.fullPath)
        print("Bucket:", ref.bucket)

        // 🔐 Confirm user auth
        print("👤 Logged in UID:", uid)

        // Save to Photos (debugging step – confirms snapshot is real)
        UIImageWriteToSavedPhotosAlbum(mapSnapshot, nil, nil, nil)

        // Upload to Firebase Storage
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"

        ref.putData(imageData, metadata: metadata) { _, error in
            if let error = error {
                saveMessage = "❌ Upload failed: \(error.localizedDescription)"
                print("❌ Firebase Storage error:", error.localizedDescription)
                isSaving = false
                return
            }

            print("✅ Upload succeeded. Fetching download URL...")
            ref.downloadURL { url, error in
                if let error = error {
                    saveMessage = "❌ URL fetch failed: \(error.localizedDescription)"
                    print("❌ URL fetch error:", error.localizedDescription)
                    isSaving = false
                    return
                }

                guard let mapURL = url else {
                    saveMessage = "❌ No download URL returned."
                    isSaving = false
                    return
                }

                print("✅ Map image URL:", mapURL.absoluteString)

                let runData: [String: Any] = [
                    "date": DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short),
                    "distance_mi": distance,
                    "time_formatted": timeFormatted,
                    "avg_pace_min_per_mi": avgPace,
                    "curr_pace_min_per_mi": currPace,
                    "steps": steps,
                    "map_image_url": mapURL.absoluteString,
                    "notes": notes,
                    "timestamp": Timestamp(date: Date()),
                    "user_id": uid
                ]

                // Save to user’s personal log
                db.collection("users").document(uid)
                    .collection("activities")
                    .addDocument(data: runData) { error in
                        if let error = error {
                            saveMessage = "❌ Failed to save user log: \(error.localizedDescription)"
                            print("❌ Firestore user log error:", error.localizedDescription)
                            isSaving = false
                            return
                        }

                        // Save to global feed
                        db.collection("feed").addDocument(data: runData) { error in
                            if let error = error {
                                saveMessage = "❌ Failed to update feed: \(error.localizedDescription)"
                                print("❌ Firestore feed error:", error.localizedDescription)
                            } else {
                                saveMessage = "✅ Run saved!"
                                print("✅ Run data successfully saved.")
                            }

                            isSaving = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                presentationMode.wrappedValue.dismiss()
                            }
                        }
                    }
            }
        }
    }
}

