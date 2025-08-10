//
//  MultiSelectionRow.swift
//  MoistureMate
//
//  Created by David Klopp on 08.08.25.
//
import SwiftUI

struct MultipleSelectionRow: View {
    let title: String
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                Text(title)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.accentColor)
                } else {
                    Image(systemName: "circle")
                }
            }
        }
    }
}
