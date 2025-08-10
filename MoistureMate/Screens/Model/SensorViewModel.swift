//
//  HomeModel.swift
//  MoistureMate
//
//  Created by David Klopp on 01.08.25.
//
import Foundation
import CoreData
import OSLog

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
    //@Published var sensors: [SensorEntity] = []
    
    @Published var homeID: UUID?
    @Published var context: NSManagedObjectContext?
    @Published var apiClient: APIClient?
    
    // MARK: - Utility
    
    private func ensureHomeID() async throws -> UUID {
        guard let homeID else { throw SensorViewModelError.missingHomeID }
        return homeID
    }
    
    private func ensureApiClient() async throws -> APIClient {
        guard let apiClient else { throw SensorViewModelError.missingApiClient }
        return apiClient
    }
    
    private func ensureContext() async throws -> NSManagedObjectContext {
        guard let context else { throw SensorViewModelError.missingContext }
        return context
    }
    
    // MARK: - Fetch

    /*private func fetchSensorsFromCoreData() {
        guard let homeID, let context else { return }
        let request: NSFetchRequest<SensorEntity> = SensorEntity.fetchRequest()
        request.predicate = NSPredicate(format: "home.id == %@", homeID as CVarArg)
        
        context.perform { [weak self] in
            guard let self else { return }
            do {
                let tmpSensors = try context.fetch(request).sorted(by: { $0.displayName < $1.displayName })
                Log.sensorViewModel?.debug("Fetched \(sensors.count) sensors from Core Data.")
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    sensors = tmpSensors
                }
            } catch {
                Log.sensorViewModel?.error("Core Data fetch failed: \(error.localizedDescription, privacy: .public)")
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    sensors = []
                }
            }
        }
    }*/
    
    private func fetchSensorData(for sensor: SensorEntity) async throws {
        let apiClient = try await ensureApiClient()
        let context = try await ensureContext()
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
                
                try context.save()
                Log.sensorViewModel?.info("Batch: Streamed and saved data for sensor \(sensor.name ?? "").")
            }
            Log.sensorViewModel?.info("Streamed and saved data for sensor \(sensor.name ?? "").")
        } catch {
            Log.sensorViewModel?.error("Streaming sensor data failed: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }


    // MARK: - Sync

    func syncFromServer(includeSensorData: Bool = true) async throws {
        let apiClient = try await ensureApiClient()
        let context = try await ensureContext()
        let homeID = try await ensureHomeID()
        do {
            let remoteSensors = try await apiClient.getSensors(forHome: homeID)
            let remoteIDs = Set(remoteSensors.compactMap { $0.id })

            try await context.perform {
                // Fetch all current Core Data sensors for this home
                let request: NSFetchRequest<SensorEntity> = SensorEntity.fetchRequest()
                request.predicate = NSPredicate(format: "home.id == %@", homeID as CVarArg)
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

                    let results = try context.fetch(fetchRequest)
                    if let existing = results.first {
                        existing.name = remote.name
                        existing.room = remote.room
                    } else {
                        let homeRequest: NSFetchRequest<HomeEntity> = HomeEntity.fetchRequest()
                        homeRequest.predicate = NSPredicate(format: "id == %@", homeID as CVarArg)
                        let homeEntities = try context.fetch(homeRequest)
                        let homeEntity = homeEntities.first
                        
                        let newSensor = SensorEntity(context: context)
                        newSensor.id = id
                        newSensor.name = remote.name
                        newSensor.room = remote.room
                        newSensor.home = homeEntity
                    }
                }

                try context.save()
                
                Log.sensorViewModel?.info("Successfully synced sensors from server.")
            }

            // Stream data if needed
            guard includeSensorData else {
                Log.sensorViewModel?.info("Successfully synced sensor data from server.")
                return
            }

            let sensors = try await context.perform {
                let request: NSFetchRequest<SensorEntity> = SensorEntity.fetchRequest()
                request.predicate = NSPredicate(format: "home.id == %@", homeID as CVarArg)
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
        let apiClient = try await ensureApiClient()
        let context = try await ensureContext()
        let homeID = try await ensureHomeID()
        do {
            let dto = sensorReq.toDTO(homeID: homeID)
            let created = try await apiClient.createSensor(dto)
            return try await context.perform { [weak self] in
                guard let self else { return nil }
                let homeRequest: NSFetchRequest<HomeEntity> = HomeEntity.fetchRequest()
                homeRequest.predicate = NSPredicate(format: "id == %@", homeID as CVarArg)
                let homeEntities = try context.fetch(homeRequest)
                let homeEntity = homeEntities.first
                
                let newSensor = SensorEntity(context: context)
                newSensor.home = homeEntity
                newSensor.id = created.id!
                newSensor.name = created.name
                newSensor.room = created.room
                try context.save()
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
        let apiClient = try await ensureApiClient()
        let context = try await ensureContext()
        do {
            //try await MainActor.run {
            let request: NSFetchRequest<SensorEntity> = SensorEntity.fetchRequest()
            request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
            let results = try context.fetch(request)
            results.forEach { context.delete($0) }
            try context.save()
            Log.sensorViewModel?.info("Deleted sensor with ID: \(id) from Core Data.")
            //}
            
            try await apiClient.deleteSensor(id: id)
        } catch {
            Log.sensorViewModel?.error("Failed to delete sensor: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }

    // MARK: - Utilities

    func getSensor(sensorId: UUID) -> SensorEntity? {
        sensors.first { $0.id == sensorId }
    }
}
