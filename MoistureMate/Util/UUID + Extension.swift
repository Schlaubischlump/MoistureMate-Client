//
//  UUID + Extension.swift
//  MoistureMate
//
//  Created by David Klopp on 02.08.25.
//

import Foundation
import SwiftUI

struct UUIDError: Error, LocalizedError {
    let message: String
    
    var errorDescription: String? {
        return message
    }
}

extension UUID {
    init(saveUuidString: String) throws {
        if let uuid = UUID(uuidString: saveUuidString) {
            self = uuid
        } else {
            throw UUIDError(message: "Invalid UUID: \(saveUuidString)")
        }
    }
}
