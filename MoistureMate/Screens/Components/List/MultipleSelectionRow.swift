//
//  MultiSelectionRow.swift
//  MoistureMate
//
//  Created by David Klopp on 08.08.25.
//
import SwiftUI

struct MultipleSelectionRow: View {
    let title: String
    var subtitle: String?
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 20) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.accentColor)
                } else {
                    Image(systemName: "circle")
                }
                VStack(alignment: .leading) {
                    Spacer()
                    Text(title)
                    if let subtitle {
                        Spacer()
                        Text(subtitle)
                            .foregroundStyle(.secondary)
                            .font(.footnote)
                    }
                    Spacer()
                }
            }
        }
    }
}
