//
//  Home + Extension.swift
//  MoistureMate
//
//  Created by David Klopp on 23.06.25.
//
import CoreData
import CoreLocation

extension HomeEntity {
    var displayName: String {
        self.name ?? self.id?.uuidString ?? "Unknown Device"
    }
}
