//
//  CollectErrors.swift
//  MoistureMate
//
//  Created by David Klopp on 02.08.25.
//
import Foundation

final class ErrorCollector {
    private var errors: [Error] = []

    func perform(_ action: () async throws -> Void) async {
        do {
            try await action()
        } catch {
            errors.append(error)
        }
    }

    func throwIfNeeded() throws {
        guard !errors.isEmpty else { return }
        throw MultipleErrors(errors: errors)
    }
}

struct MultipleErrors: Error, LocalizedError {
    let errors: [Error]
    
    var errorDescription: String? {
        errors.map { $0.localizedDescription }.joined(separator: "\n")
    }
}

