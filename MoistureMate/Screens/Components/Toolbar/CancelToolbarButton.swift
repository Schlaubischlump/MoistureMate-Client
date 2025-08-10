//
//  CreateButton.swift
//  MoistureMate
//
//  Created by David Klopp on 03.08.25.
//
import SwiftUI

struct CancelToolbarButton: View {
    let action: () -> Void

    var body: some View {
        if useLiquidClass {
            Button(action: action) {
                Image(systemName: "xmark")
            }
            .buttonStyle(.borderless)
        } else {
            Button("Cancel", action: action)
            .buttonStyle(.borderless)
        }
    }
}
