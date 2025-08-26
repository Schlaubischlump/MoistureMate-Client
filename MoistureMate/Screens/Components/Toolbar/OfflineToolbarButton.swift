//
//  CreateButton.swift
//  MoistureMate
//
//  Created by David Klopp on 03.08.25.
//
import SwiftUI

struct OfflineToolbarButton: View {
    var action: (() -> Void)?

    var body: some View {
        Button {
            action?()
        } label: {
            Image(systemName: "exclamationmark.icloud.fill")
        }
        .buttonStyle(.borderless)
        .disabled(action == nil)
    }
}

