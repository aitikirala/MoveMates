//
//  RecordView.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//

import SwiftUI
import CoreLocation
import MapKit

struct RecordView: View {
    @StateObject private var runManager = RunLocationManager()
    @State private var timer: Timer?
    @State private var showSummary = false
    @State private var snapshotImage: UIImage?
    @State private var showManualRun = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 25) {
                RouteMapView(manager: runManager)
                    .frame(height: 300)
                    .cornerRadius(12)
                    .padding()

                VStack(spacing: 8) {
                    Text(String(format: "Distance: %.2f mi", runManager.totalDistance / 1609.34))
                        .font(.title2)
                        .bold()

                    Text("Time: \(formatTime(runManager.totalTime))")
                        .font(.headline)

                    HStack(spacing: 40) {
                        VStack {
                            Text("Current Pace")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Text(runManager.currentPace.isFinite ? String(format: "%.2f", runManager.currentPace) : "--")
                                .font(.title3)
                                .bold()
                            Text("min/mi").font(.caption).foregroundColor(.secondary)
                        }

                        VStack {
                            Text("Avg Pace")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Text(runManager.averagePace.isFinite ? String(format: "%.2f", runManager.averagePace) : "--")
                                .font(.title3)
                                .bold()
                            Text("min/mi").font(.caption).foregroundColor(.secondary)
                        }
                    }
                    .padding(.top, 8)
                }

                Spacer()

                HStack(spacing: 60) {
                    if !runManager.isTracking {
                        Button(action: startRun) {
                            Label("Start", systemImage: "play.fill")
                                .font(.headline)
                                .frame(width: 130, height: 50)
                                .background(Color.green)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                    } else {
                        Button(action: stopRun) {
                            Label("Stop", systemImage: "stop.fill")
                                .font(.headline)
                                .frame(width: 130, height: 50)
                                .background(Color.red)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                        }
                    }
                }

                Spacer()
            }
            .navigationTitle("Record Run")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showManualRun = true }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(.blue)
                    }
                    .accessibilityLabel("Add Manual Run")
                }
            }
            .sheet(isPresented: $showManualRun) {
                ManualRunEntryView()
            }
            .onAppear { runManager.requestPermission() }
            .navigationDestination(isPresented: $showSummary) {
                if let image = snapshotImage {
                    RunSummaryView(
                        distance: runManager.totalDistance / 1609.34,
                        timeFormatted: formatTime(runManager.totalTime),
                        avgPace: runManager.averagePace,
                        currPace: runManager.currentPace,
                        steps: Int(runManager.totalDistance / 0.762),
                        mapSnapshot: image
                    )
                }
            }
        }
    }

    // MARK: - Start/Stop
    private func startRun() {
        runManager.startTracking()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            if runManager.isTracking { runManager.totalTime += 1 }
        }
    }

    private func stopRun() {
        runManager.stopTracking()
        timer?.invalidate()
        timer = nil

        takeMapSnapshot { image in
            snapshotImage = image ?? UIImage(systemName: "map")
            showSummary = true
        }
    }

    // MARK: - Snapshot helper
    private func takeMapSnapshot(completion: @escaping (UIImage?) -> Void) {
        let options = MKMapSnapshotter.Options()

        if runManager.region.center.latitude == 0 {
            if let loc = runManager.locations.last {
                options.region = MKCoordinateRegion(
                    center: loc.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                )
            }
        } else {
            options.region = runManager.region
        }

        options.size = CGSize(width: 350, height: 350)
        options.scale = UIScreen.main.scale

        let snapshotter = MKMapSnapshotter(options: options)
        snapshotter.start { snapshot, error in
            completion(snapshot?.image)
        }
    }

    // MARK: - Format
    private func formatTime(_ interval: TimeInterval) -> String {
        let minutes = Int(interval) / 60
        let seconds = Int(interval) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

