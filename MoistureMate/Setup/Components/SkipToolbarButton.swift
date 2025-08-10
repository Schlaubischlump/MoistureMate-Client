//
//  CreateButton.swift
//  MoistureMate
//
//  Created by David Klopp on 03.08.25.
//
import SwiftUI

struct SkipToolbarButton: View {
    let action: () -> Void

    var body: some View {
        if useLiquidClass {
            Button {
                action()
            } label: {
                Image(systemName: "chevron.right")
            }
            .buttonStyle(.borderless)
        } else {
            Button("Skip") {
                action()
            }
            .buttonStyle(.borderless)
        }
    }
}
