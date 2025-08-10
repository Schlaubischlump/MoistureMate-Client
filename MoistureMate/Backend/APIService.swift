//
//  APIService.swift
//  MoistureMate
//
//  Created by David Klopp on 01.08.25.
//
import Foundation
import SwiftUI

struct APIServiceError: Error, LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

final class APIService: ObservableObject {
    @Published var client: APIClient?

    var serverURL: URL? {
        didSet {
            if (serverURL != oldValue) {
                self.rebuildClient()
            }
        }
    }
    
    init(serverURL: URL? = nil) {
        self.client = client
        self.serverURL = serverURL
    }
    
    func update(serverURL: URL?) {
        self.serverURL = serverURL
    }

    func getClient() throws -> APIClient {
        guard let client = client else {
            throw APIServiceError(message: "APIClient is not configured.")
        }
        return client
    }
    
    private func rebuildClient() {
        guard let url = serverURL else {
            client = nil
            return
        }
        client = APIClient(serverURL: url)
    }
}
