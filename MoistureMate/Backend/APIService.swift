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
    
    var basic64LoginToken: String? {
        didSet {
            if (basic64LoginToken != oldValue) {
                self.rebuildClient()
            }
        }
    }
    
    init(serverURL: URL? = nil, basic64LoginToken: String? = nil) {
        self.client = client
        self.serverURL = serverURL
        self.basic64LoginToken = basic64LoginToken
    }
    
    /*func update(serverURL: URL?, basic64LoginToken: String?) {
        self.serverURL = serverURL
        self.basic64LoginToken = basic64LoginToken
    }*/

    func getClient() throws -> APIClient {
        guard let client = client else {
            throw APIServiceError(message: "APIClient is not configured.")
        }
        return client
    }
    
    private func rebuildClient() {
        guard let url = serverURL, let token = basic64LoginToken else {
            client = nil
            return
        }
        client = APIClient(serverURL: url, base64LoginToken: token)
    }
}
