//
//  ManualRunEntryView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//


//
//  ManualRunEntryView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/8/25.
//

import SwiftUI
import FirebaseFirestore
import FirebaseAuth

struct ManualRunEntryView: View {
    @Environment(\.dismiss) var dismiss

    @State private var distance: String = ""
    @State private var time: String = ""
    @State private var avgPace: String = ""
    @State private var currPace: String = ""
    @State private var notes: String = ""
    @State private var isSaving = false
    @State private var saveMessage = ""

    private let db = Firestore.firestore()

    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Run Details")) {
                    TextField("Distance (mi)", text: $distance)
                        .keyboardType(.decimalPad)
                    TextField("Time (mm:ss)", text: $time)
                    TextField("Avg Pace (min/mi)", text: $avgPace)
                        .keyboardType(.decimalPad)
                    TextField("Current Pace (min/mi)", text: $currPace)
                        .keyboardType(.decimalPad)
                }

                Section(header: Text("Notes")) {
                    TextEditor(text: $notes)
                        .frame(height: 100)
                }

                if isSaving {
                    ProgressView("Saving Run...")
                } else {
                    Button("Save Manual Run") {
                        saveManualRun()
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .foregroundColor(.white)
                    .listRowBackground(Color.green)
                }

                if !saveMessage.isEmpty {
                    Text(saveMessage)
                        .foregroundColor(.green)
                }
            }
            .navigationTitle("Manual Run")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    // MARK: - Save to Firestore
    private func saveManualRun() {
        guard let uid = Auth.auth().currentUser?.uid else { return }
        guard let distanceVal = Double(distance),
              let avgPaceVal = Double(avgPace),
              let currPaceVal = Double(currPace) else {
            saveMessage = "⚠️ Please fill out all fields correctly."
            return
        }

        isSaving = true

        let runData: [String: Any] = [
            "date": DateFormatter.localizedString(from: Date(), dateStyle: .medium, timeStyle: .short),
            "distance_mi": distanceVal,
            "time_formatted": time,
            "avg_pace_min_per_mi": avgPaceVal,
            "curr_pace_min_per_mi": currPaceVal,
            "steps": Int(distanceVal * 2112), // rough estimate
            "notes": notes,
            "isManual": true,
            "timestamp": Timestamp(date: Date())
        ]

        db.collection("users").document(uid)
            .collection("activities").addDocument(data: runData)
        db.collection("feed").addDocument(data: runData)

        // Add points (1 per 0.1 mile)
        let pointsEarned = distanceVal * 10
        db.collection("users").document(uid)
            .updateData(["totalPoints": FieldValue.increment(pointsEarned)])

        isSaving = false
        saveMessage = "✅ Manual run saved!"
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            dismiss()
        }
    }
}
