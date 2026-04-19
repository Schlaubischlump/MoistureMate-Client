//
//  NotificationViewModel.swift
//  MoistureMate
//
//  Created by David Klopp on 08.08.25.
//

import Foundation

struct ApnConfigureNotificationCreateRequest {
    var id: UUID?
    var metric: Metric
    var condition: Condition
    var value: Double
    var sensorIDs: [UUID]
    
    func toDTO(token: String) -> ApnConfigureNotificationDTO {
        ApnConfigureNotificationDTO(
            id: id,
            token: token,
            metric: metric,
            condition: condition,
            value: value,
            sensorIDs: sensorIDs
        )
    }
}

typealias ApnConfigureNotificationUpdateRequest = ApnConfigureNotificationCreateRequest


enum NotificationViewModelError: Error, LocalizedError {
    case missingApiClient
    //case missingContext
    case missingToken
    //case missingSensors
    
    var errorDescription: String? {
        let prefix = "NotificationViewModel not set up correctly"
        let msg = switch(self) {
        case .missingApiClient: "Missing API client"
        //case .missingContext:   "Missing context"
        case .missingToken:     "Missing token"
        //case .missingSensors:   "Missing sensors"
        }
        return "\(prefix): \(msg)"
    }
}

/* Not cached currently. Only server requests*/
final class NotificationViewModel: ObservableObject {
    @Published var apiClient: APIClient?
    @Published var token: String?
    
    
    // MARK: - Utility
    
    private func ensureApiClient() async throws -> APIClient {
        guard let apiClient else { throw NotificationViewModelError.missingApiClient }
        return apiClient
    }
    
    private func ensureToken() async throws -> String {
        guard let token else { throw NotificationViewModelError.missingToken }
        return token
    }
    
    // MARK: - NotificationConfiguration
    
    func getApnNotificationConfigurations() async throws -> [ApnConfigureNotificationDTO] {
        let client = try await ensureApiClient()
        let token = try await ensureToken()
        return try await client.getApnNotificationConfigurations(deviceToken: token)
    }
    
    @discardableResult
    func createApnNotificationConfiguration(_ req: ApnConfigureNotificationCreateRequest) async throws -> ApnConfigureNotificationDTO {
        let client = try await ensureApiClient()
        let token = try await ensureToken()
        let dto = req.toDTO(token: token)
        return try await client.createApnNotificationConfiguration(dto)
    }
    
    func updateApnNotificationConfiguration(_ req: ApnConfigureNotificationUpdateRequest) async throws {
        let client = try await ensureApiClient()
        let token = try await ensureToken()
        let dto = req.toDTO(token: token)
        try await client.updateApnNotificationConfiguration(dto)
    }
    
    func deleteApnNotificationConfiguration(id: UUID) async throws {
        let client = try await ensureApiClient()
        return try await client.deleteApnNotificationConfiguration(id: id)
    }
}
