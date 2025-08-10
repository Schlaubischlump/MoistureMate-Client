//
//  CreateButton.swift
//  MoistureMate
//
//  Created by David Klopp on 03.08.25.
//
import SwiftUI

struct SaveToolbarButton: View {
    let action: () -> Void

    var body: some View {
        if useLiquidClass {
            Button {
                action()
            } label: {
                Image(systemName: "checkmark")
            }
            .buttonStyle(.borderless)
        } else {
            Button("Save") {
                action()
            }
            .buttonStyle(.borderless)
        }
    }
}
