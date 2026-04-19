//
//  APIClient.swift
//  MoistureMate
//
//  Created by David Klopp on 01.08.25.
//
import Foundation
import OSLog

// MARK: - DTOs

struct APIErrorResponse: Decodable, Error, LocalizedError {
    let error: Bool
    let reason: String
    
    init(_ msg: String) {
        error = true
        reason = msg
    }
    
    var errorDescription: String? {
        return reason
    }
}

struct HomeDTO: Codable {
    var id: UUID?
    var name: String
}

struct SensorDTO: Codable {
    var id: UUID?
    var name: String
    var room: String
    var homeID: UUID
}

enum Metric: String, Codable, CaseIterable {
    case temperature
    case humidity
    
    var unitString: String {
        switch (self) {
        case .humidity: "%"
        case .temperature: "°C"
        }
    }
    
    var label: String {
        switch(self) {
        case .temperature: return "temperature"
        case .humidity: return "humidity"
        }
    }
    
    var systemImage: String {
        switch(self) {
        case .temperature: return "thermometer.medium"
        case .humidity: return "humidity.fill"
        }
    }
}

struct SensorDataDTO: Codable {
    var id: UUID?
    var timestamp: Date?
    var value: Double
    var kind: Metric
    var sensorID: String
}

enum Condition: String, Codable, CaseIterable {
    case above
    case below
    
    
    var label: String {
        switch(self) {
        case .above: return "above"
        case .below: return "below"
        }
    }
}

struct ApnConfigureNotificationDTO: Codable {
    var id: UUID?
    var token: String
    var metric: Metric
    var condition: Condition
    var value: Double
    var sensorIDs: [UUID]
}

struct ApnDeviceDTO: Codable {
    let token: String
    let platform: String
    let appVersion: String
}

struct ApnNotificationRequest: Codable {
    let token: String
    let platform: String
    let appVersion: String
}

// MARK: - HTTP Method Enum

enum HTTPMethod: String {
    case GET, POST, PUT, DELETE, PATCH
}

// MARK: - API Service

struct APIClient: Equatable {
    let baseURL: URL
    let base64LoginToken: String
    
    // MARK: - Initialization
    
    init(serverURL: URL, base64LoginToken: String) {
        self.baseURL = serverURL
        self.base64LoginToken = base64LoginToken
        Log.api?.debug("Use token: \(base64LoginToken)")
    }
    
    // MARK: - Request Helpers
    
    private func buildRequest(
        _ path: String,
        method: HTTPMethod,
        queryItems: [URLQueryItem]? = nil,
        body: Data? = nil
    ) throws -> URLRequest {
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        components.queryItems = queryItems
        
        guard let url = components.url else {
            throw URLError(.badURL)
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Basic \(base64LoginToken)", forHTTPHeaderField: "Authorization")
        request.httpBody = body
        return request
    }

    private func buildDeviveTokenQueryItem(
        token: String?
    ) -> [URLQueryItem] {
        var queryItems: [URLQueryItem] = []
        if let token {
            queryItems.append(URLQueryItem(name: "token", value: token))
        }
        return queryItems
    }
    
    private func buildQueryItems(
        startTime: Date? = nil,
        endTime: Date? = nil,
        limit: Int? = nil
    ) -> [URLQueryItem] {
        var queryItems: [URLQueryItem] = []
        if let start = startTime {
            queryItems.append(URLQueryItem(name: "startTime", value: start.ISO8601Format()))
        }
        if let end = endTime {
            queryItems.append(URLQueryItem(name: "endTime", value: end.ISO8601Format()))
        }
        if let limit = limit {
            queryItems.append(URLQueryItem(name: "limit", value: "\(limit)"))
        }
        return queryItems
    }
    
    private func verify(response: URLResponse, data: Data) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIErrorResponse("No http response!")
        }
        Log.api?.info("Status: \(httpResponse.statusCode)")
        
        // parse possible http errors
        if (400...599).contains(httpResponse.statusCode),
            let apiError = try? JSONDecoder().decode(APIErrorResponse.self, from: data) {
            Log.api?.error("API Error: \(apiError.reason, privacy: .public)")
            throw apiError
        }
        
        if let bodyString = String(data: data, encoding: .utf8){
            Log.api?.debug("Response Body: \(bodyString, privacy: .auto)")
        }
    }
    
    private func decode<R: Decodable>(responseType: R.Type, data: Data) throws -> R {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            return try decoder.decode(R.self, from: data)
        } catch {
            Log.api?.error("Decoding error: \(error.localizedDescription, privacy: .public)")
            throw error
        }
    }
    
    private func encode<R: Encodable>(body: R) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        do {
            return try encoder.encode(body)
        } catch {
           Log.api?.error("Encoding error: \(error.localizedDescription, privacy: .public)")
           throw error
       }
    }
    
    private func request<R: Decodable>(
        _ path: String,
        method: HTTPMethod = .GET,
        queryItems: [URLQueryItem]? = nil,
        responseType: R.Type
    ) async throws -> R {
        let request = try buildRequest(path, method: method, queryItems: queryItems)
        Log.api?.info("[\(method.rawValue)] \(request.url?.absoluteString ?? "nil")")
        let (data, response) = try await URLSession.shared.data(for: request)
        try verify(response: response, data: data)
        return try decode(responseType: R.self, data: data)
    }

    private func request<T: Codable, R: Decodable>(
        _ path: String,
        method: HTTPMethod,
        queryItems: [URLQueryItem]? = nil,
        body: T,
        responseType: R.Type
    ) async throws -> R {
        let bodyData = try encode(body: body)
        let request = try buildRequest(path, method: method, queryItems: queryItems, body: bodyData)
        Log.api?.info("[\(method.rawValue)] \(request.url?.absoluteString ?? "nil")")
        if let requestBody = String(data: bodyData, encoding: .utf8) {
            Log.api?.debug("Request Body: \(requestBody, privacy: .auto)")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        try verify(response: response, data: data)
        return try decode(responseType: R.self, data: data)
    }
    
    private func request<T: Codable>(
        _ path: String,
        method: HTTPMethod,
        queryItems: [URLQueryItem]? = nil,
        body: T
    ) async throws {
        let bodyData = try encode(body: body)
        let request = try buildRequest(path, method: method, queryItems: queryItems, body: bodyData)
        Log.api?.info("[\(method.rawValue)] \(request.url?.absoluteString ?? "nil")")
        if let requestBody = String(data: bodyData, encoding: .utf8) {
            Log.api?.debug("Request Body: \(requestBody, privacy: .auto)")
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        try verify(response: response, data: data)
    }

    private func request(
        _ path: String,
        method: HTTPMethod = .DELETE,
        queryItems: [URLQueryItem]? = nil
    ) async throws {
        let request = try buildRequest(path, method: method, queryItems: queryItems)
        Log.api?.info("[\(method.rawValue)] \(request.url?.absoluteString ?? "nil")")
        let (data, response) = try await URLSession.shared.data(for: request)
        try verify(response: response, data: data)
    }
    
    // MARK: - Home Endpoints
    
    @discardableResult
    func createHome(_ home: HomeDTO) async throws -> HomeDTO {
        try await request("/homes", method: .POST, body: home, responseType: HomeDTO.self)
    }
    
    func getHomes() async throws -> [HomeDTO] {
        try await request("/homes", responseType: [HomeDTO].self)
    }
    
    func getHome(id: UUID) async throws -> HomeDTO {
        try await request("/homes/\(id)", responseType: HomeDTO.self)
    }
    
    func deleteHome(id: UUID) async throws {
        try await request("/homes/\(id)", method: .DELETE)
    }
    
    func getSensors(forHome homeID: UUID) async throws -> [SensorDTO] {
        try await request("/homes/\(homeID)/sensors", responseType: [SensorDTO].self)
    }
    
    // MARK: - Sensor Endpoints
    
    @discardableResult
    func createSensor(_ sensor: SensorDTO) async throws -> SensorDTO {
        try await request("/sensors", method: .POST, body: sensor, responseType: SensorDTO.self)
    }
    
    func getSensors() async throws -> [SensorDTO] {
        try await request("/sensors", responseType: [SensorDTO].self)
    }
    
    func getSensor(id: UUID) async throws -> SensorDTO {
        try await request("/sensors/\(id)", responseType: SensorDTO.self)
    }
    
    func deleteSensor(id: UUID) async throws {
        try await request("/sensors/\(id)", method: .DELETE)
    }
    
    func getSensorData(
        sensorID: UUID,
        startTime: Date? = nil,
        endTime: Date? = nil,
        limit: Int? = nil
    ) async throws -> [SensorDataDTO] {
        let queryItems = buildQueryItems(startTime: startTime, endTime: endTime, limit: limit)
        return try await request("/sensors/\(sensorID)/data", queryItems: queryItems, responseType: [SensorDataDTO].self)
    }
    
    func streamSensorData(
        sensorID: UUID,
        startTime: Date? = nil,
        endTime: Date? = nil,
        limit: Int = 500
    ) -> AsyncThrowingStream<[SensorDataDTO], Error> {
        AsyncThrowingStream { continuation in
            Task {
                var currentStartTime = startTime
                do {
                    while true {
                        let batch = try await getSensorData(
                            sensorID: sensorID,
                            startTime: currentStartTime,
                            endTime: endTime,
                            limit: limit
                        )

                        if batch.isEmpty {
                            break
                        }

                        continuation.yield(batch)

                        if batch.count < limit {
                            break
                        }

                        if let latest = batch.map(\.timestamp!).max() {
                            currentStartTime = latest
                        } else {
                            break
                        }
                    }

                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
        }
    }
    
    // MARK: - SensorData Endpoints
    
    @discardableResult
    func createSensorData(_ data: SensorDataDTO) async throws -> SensorDataDTO {
        try await request("/sensor_data", method: .POST, body: data, responseType: SensorDataDTO.self)
    }
    
    func getSensorData(
        startTime: Date? = nil,
        endTime: Date? = nil,
        limit: Int? = nil
    ) async throws -> [SensorDataDTO] {
        let queryItems = buildQueryItems(startTime: startTime, endTime: endTime, limit: limit)
        return try await request("/sensor_data", queryItems: queryItems, responseType: [SensorDataDTO].self)
    }
    
    func getSensorData(id: UUID) async throws -> SensorDataDTO {
        try await request("/sensor_data/\(id)", responseType: SensorDataDTO.self)
    }
    
    func deleteSensorData(id: UUID) async throws {
        try await request("/sensor_data/\(id)", method: .DELETE)
    }
    
    // MARK: - APN Endpoints
    
    func sendApnDevice(_ device: ApnDeviceDTO) async throws {
        try await request("/apn-devices", method: .POST, body: device)
    }
    
    func getApnDevices() async throws -> [ApnDeviceDTO] {
        try await request("/apn-devices", method: .GET, responseType: [ApnDeviceDTO].self)
    }
    
    func sendNotification(_ notification: ApnNotificationRequest) async throws {
        try await request(
            "/apn-devices/notify",
            method: .POST,
            body: notification
        )
    }
    
    func getApnNotificationConfigurations(deviceToken: String? = nil) async throws -> [ApnConfigureNotificationDTO] {
        try await request(
            "/apn-devices/configure",
            method: .GET,
            queryItems: buildDeviveTokenQueryItem(token: deviceToken),
            responseType: [ApnConfigureNotificationDTO].self
        )
    }
    
    @discardableResult
    func createApnNotificationConfiguration(
        _ data: ApnConfigureNotificationDTO
    ) async throws -> ApnConfigureNotificationDTO {
        try await request(
            "/apn-devices/configure",
            method: .POST,
            body: data,
            responseType: ApnConfigureNotificationDTO.self
        )
    }
    
    @discardableResult
    func updateApnNotificationConfiguration(
        _ data: ApnConfigureNotificationDTO
    ) async throws -> ApnConfigureNotificationDTO {
        guard let id = data.id else {
            throw APIErrorResponse("Missing required parameter `id`")
        }
        return try await request(
            "/apn-devices/configure/\(id)",
            method: .PUT,
            body: data,
            responseType: ApnConfigureNotificationDTO.self
        )
    }
    
    func deleteApnNotificationConfiguration(id: UUID) async throws {
        try await request("/apn-devices/configure/\(id)", method: .DELETE)
    }
}
