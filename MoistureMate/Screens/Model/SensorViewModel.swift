//
//  HomeModel.swift
//  MoistureMate
//
//  Created by David Klopp on 01.08.25.
//
import Foundation
import CoreData
import OSLog
import SwiftUI

struct SensorCreateRequest {
    var id: UUID?
    var name: String
    var room: String
    
    func toDTO(homeID: UUID) -> SensorDTO {
        SensorDTO(id: id, name: name, room: room, homeID: homeID)
    }
}

enum SensorViewModelError: Error, LocalizedError {
    case missingApiClient
    case missingContext
    case missingHomeID
    case missingSensors
    case missingSensorID
    
    var errorDescription: String? {
        let prefix = "SensorViewModel not set up correctly"
        let msg = switch(self) {
        case .missingHomeID:    "Missing homeID"
        case .missingApiClient: "Missing API client"
        case .missingContext:   "Missing context"
        case .missingSensors:   "Missing sensors"
        case .missingSensorID:  "Missing sensor ID"
        }
        return "\(prefix): \(msg)"
    }
}

final class SensorViewModel: NSObject, ObservableObject, NSFetchedResultsControllerDelegate {
    @Published var homeID: UUID?
    //@Published var context: NSManagedObjectContext?
    private var context: NSManagedObjectContext?

    init(container: NSPersistentContainer) {
        context = container.viewContext
        /*context = container.newBackgroundContext()
        context?.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        context?.automaticallyMergesChangesFromParent = true*/
    }
    
    @Published var apiClient: APIClient?
    
    @Published var isSyncing: Bool = false
    
    //private var lastSyncedSensors: Date?
    //private var lastSyncedSensorData: Date?
    
    // MARK: - Utility
    
    private func ensureHomeID() throws -> UUID {
        guard let homeID else { throw SensorViewModelError.missingHomeID }
        return homeID
    }
    
    private func ensureApiClient() throws -> APIClient {
        guard let apiClient else { throw SensorViewModelError.missingApiClient }
        return apiClient
    }
    
    private func ensureContext() throws -> NSManagedObjectContext {
        guard let context else { throw SensorViewModelError.missingContext }
        return context
    }
    
    // MARK: - Fetch
    
    private func fetchSensorData(for sensor: SensorEntity) async throws {
        let apiClient = try ensureApiClient()
        let context = try ensureContext()
        guard let sensorID = sensor.id else { throw SensorViewModelError.missingSensorID }

        let stream = apiClient.streamSensorData(
            sensorID: sensorID,
            startTime: sensor.lastSynced
        )

        let lastSyncDate = sensor.lastSynced
        
        do {
            for try await batch in stream {
                for dto in batch {
                    // filter out all timestamps that are already in the db
                    guard let ts = dto.timestamp,
                            lastSyncDate == nil || ts > lastSyncDate!
                    else { continue }
                    
                    await context.perform {
                        let entity = SensorDataEntity(context: context)
                        entity.id = dto.id
                        entity.sensor = sensor
                        entity.timestamp = ts
                        entity.kind = SensorDataEntity.Kind(rawString: dto.kind.rawValue)
                        entity.value = dto.value
                        
                        // update the latest timestamp
                        if (sensor.lastSynced == nil || ts > sensor.lastSynced!) {
                            sensor.lastSynced = ts
                        }
                    }
                }
                
                try await context.perform {
                    try context.saveIfNeeded()
                    Log.sensorViewModel?.info("Batch: Streamed and saved data for sensor \(sensor.name ?? "").")
                }
            }
            Log.sensorViewModel?.info("Streamed and saved data for sensor \(sensor.name ?? "").")
        } catch {
            Log.sensorViewModel?.error("Streaming sensor data failed: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }


    // MARK: - Sync
    
    private func dateChanged(_ lastUpdate: Date?) -> Bool {
        guard let lastUpdate else { return true }
        
        let now = Date()
        let calendar = Calendar.current
        let lastDay = calendar.dateComponents([.year, .month, .day], from: lastUpdate)
        let nowDay = calendar.dateComponents([.year, .month, .day], from: now)

        let lastHour = calendar.component(.hour, from: lastUpdate)
        let nowHour = calendar.component(.hour, from: now)

        let dayChanged = lastDay != nowDay
        let hourChanged = lastHour != nowHour

        if dayChanged || hourChanged {
            return true
        }
        return false
    }

    func syncFromServer(includeSensorData: Bool = true, syncing: ((Bool) -> Void)? = nil) async throws {
        let apiClient = try ensureApiClient()
        let context = try ensureContext()
        let homeID = try ensureHomeID()
        
        /*if !includeSensorData {
            guard dateChanged(lastSyncedSensors) else { return }
            lastSyncedSensors = Date()
        } else if includeSensorData {
            guard dateChanged(lastSyncedSensorData) else { return }
            lastSyncedSensorData = Date()
            lastSyncedSensors = Date()
        }*/
                    
        defer {
            DispatchQueue.main.async {
                syncing?(false)
            }
        }
        await MainActor.run {
            syncing?(true)
        }
        
        do {
            let remoteSensors = try await apiClient.getSensors(forHome: homeID)
            let remoteIDs = Set(remoteSensors.compactMap { $0.id })

            try await context.perform {
                // Fetch all current Core Data sensors for this home
                let request: NSFetchRequest<SensorEntity> = SensorEntity.fetchRequest()
                request.predicate = NSPredicate(format: "home.id == %@", homeID as CVarArg)
                request.includesPropertyValues = false
                let localSensors = try context.fetch(request)

                // Delete stale sensors
                for sensor in localSensors {
                    if let id = sensor.id, !remoteIDs.contains(id) {
                        context.delete(sensor)
                        Log.sensorViewModel?.info("Deleted stale sensor with ID: \(id)")
                    }
                }

                // Update or insert sensors
                for remote in remoteSensors {
                    guard let id = remote.id else { continue }

                    let fetchRequest: NSFetchRequest<SensorEntity> = SensorEntity.fetchRequest()
                    fetchRequest.predicate = NSPredicate(format: "id == %@", id as CVarArg)
                    fetchRequest.includesPropertyValues = false

                    let results = try context.fetch(fetchRequest)
                    if let existing = results.first {
                        existing.name = remote.name
                        existing.room = remote.room
                    } else {
                        let homeRequest: NSFetchRequest<HomeEntity> = HomeEntity.fetchRequest()
                        homeRequest.predicate = NSPredicate(format: "id == %@", homeID as CVarArg)
                        homeRequest.includesPropertyValues = false
                        let homeEntities = try context.fetch(homeRequest)
                        let homeEntity = homeEntities.first
                        
                        let newSensor = SensorEntity(context: context)
                        newSensor.id = id
                        newSensor.name = remote.name
                        newSensor.room = remote.room
                        newSensor.home = homeEntity
                    }
                }

                try context.saveIfNeeded()
            }

            // Stream data if needed
            guard includeSensorData else {
                Log.sensorViewModel?.info("Successfully synced sensors from server.")
                return
            }

            let sensors = try await context.perform {
                let request: NSFetchRequest<SensorEntity> = SensorEntity.fetchRequest()
                request.predicate = NSPredicate(format: "home.id == %@", homeID as CVarArg)
                request.includesPropertyValues = false
                return try context.fetch(request)
            }
            
            let errorCollector = ErrorCollector()
            for sensor in sensors {
                await errorCollector.perform {
                    try await fetchSensorData(for: sensor)
                }
            }
            try errorCollector.throwIfNeeded()
            Log.sensorViewModel?.info("Successfully synced sensor data from server.")
        } catch {
            Log.sensorViewModel?.error("Failed to sync sensors from server: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }


    // MARK: - Create

    @discardableResult
    func createSensor(_ sensorReq: SensorCreateRequest) async throws -> SensorEntity? {
        let apiClient = try ensureApiClient()
        let context = try ensureContext()
        let homeID = try ensureHomeID()
        do {
            let dto = sensorReq.toDTO(homeID: homeID)
            let created = try await apiClient.createSensor(dto)
            return try await context.perform {
                let homeRequest: NSFetchRequest<HomeEntity> = HomeEntity.fetchRequest()
                homeRequest.predicate = NSPredicate(format: "id == %@", homeID as CVarArg)
                homeRequest.includesPropertyValues = false
                let homeEntities = try context.fetch(homeRequest)
                let homeEntity = homeEntities.first
                
                let newSensor = SensorEntity(context: context)
                newSensor.home = homeEntity
                newSensor.id = created.id!
                newSensor.name = created.name
                newSensor.room = created.room
                try context.saveIfNeeded()
                Log.sensorViewModel?.info("Sensor '\(created.name)' created and saved to Core Data.")
                return newSensor
            }
        } catch {
            Log.sensorViewModel?.error("Failed to create sensor: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }

    // MARK: - Delete

    func deleteSensor(id: UUID) async throws {
        let apiClient = try ensureApiClient()
        let context = try ensureContext()
        do {
            try await context.perform {
                let request: NSFetchRequest<SensorEntity> = SensorEntity.fetchRequest()
                request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
                request.includesPropertyValues = false
                let results = try context.fetch(request)
                results.forEach { context.delete($0) }
                try context.saveIfNeeded()
                Log.sensorViewModel?.info("Deleted sensor with ID: \(id) from Core Data.")
            }
            try await apiClient.deleteSensor(id: id)
        } catch {
            Log.sensorViewModel?.error("Failed to delete sensor: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }
}
