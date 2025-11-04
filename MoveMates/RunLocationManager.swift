//
//  RunLocationManager.swift
//  MoveMates
//
//  Created by Aarti Itikirala on 11/3/25.
//

import Foundation
import CoreLocation
import MapKit

final class RunLocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    // MARK: - Published Properties
    @Published var locations: [CLLocation] = []
    @Published var totalDistance: Double = 0.0 // in meters
    @Published var totalTime: TimeInterval = 0.0 // in seconds
    @Published var region = MKCoordinateRegion()
    @Published var isTracking = false
    @Published var currentPace: Double = 0.0 // minutes per mile
    @Published var averagePace: Double = 0.0 // minutes per mile

    private let locationManager = CLLocationManager()
    private var lastLocationUpdate: Date?

    // MARK: - Init
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.activityType = .fitness
    }

    // MARK: - Permissions
    func requestPermission() {
        locationManager.requestWhenInUseAuthorization()
    }

    // MARK: - Tracking Control
    func startTracking() {
        locations.removeAll()
        totalDistance = 0
        totalTime = 0
        currentPace = 0
        averagePace = 0
        lastLocationUpdate = nil
        isTracking = true
        locationManager.startUpdatingLocation()
    }

    func stopTracking() {
        isTracking = false
        locationManager.stopUpdatingLocation()
    }

    // MARK: - CLLocationManagerDelegate
    func locationManager(_ manager: CLLocationManager, didUpdateLocations newLocations: [CLLocation]) {
        guard isTracking else { return }

        for newLocation in newLocations {
            guard newLocation.horizontalAccuracy >= 0 else { continue }

            // Calculate distance
            if let last = locations.last {
                let distance = newLocation.distance(from: last) // in meters
                totalDistance += distance

                // Calculate pace between last two points
                let timeDiff = newLocation.timestamp.timeIntervalSince(last.timestamp)
                if distance > 0 && timeDiff > 0 {
                    // Pace = seconds per mile → convert to minutes per mile
                    let paceInSecondsPerMile = (timeDiff / distance) * 1609.34
                    currentPace = paceInSecondsPerMile / 60.0
                }
            } else {
                // Initial region for map display
                region = MKCoordinateRegion(
                    center: newLocation.coordinate,
                    span: MKCoordinateSpan(latitudeDelta: 0.005, longitudeDelta: 0.005)
                )
            }

            // Add location to array
            locations.append(newLocation)
        }

        // Update total time (based on timestamps)
        if let first = locations.first, let last = locations.last {
            totalTime = last.timestamp.timeIntervalSince(first.timestamp)
        }

        // Update average pace
        if totalDistance > 0 {
            let miles = totalDistance / 1609.34
            let totalMinutes = totalTime / 60.0
            averagePace = totalMinutes / miles
        }
    }
}
