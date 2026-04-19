//
//  PickerToolbarButton.swift
//  MoistureMate
//
//  Created by David Klopp on 09.08.25.
//
import SwiftUI

/**
 * Helper method that bridges between liquid class and prior design for picker components.
 */

protocol PickerItem: Identifiable, Hashable, Equatable {
    var label: String { get }
    var systemImage: String { get }
}

@MainActor func PickerToolbarButton<Item: PickerItem>(_ items: [Item], selectedItem: Binding<Item>, disabled: Bool = false) -> ToolbarItemGroup<some View> {
    ToolbarItemGroup(placement: .topBarTrailing) {
        if (useLiquidClass) {
            ForEach(items) { item in
                Button(item.label, systemImage: item.systemImage) {
                    selectedItem.wrappedValue = item
                }
                .padding()
                .buttonStyle(.borderless)
                .tint(item == selectedItem.wrappedValue ? Color.accentColor : nil)
            }
            .disabled(disabled)
        }  else {
            Picker(
                selection: selectedItem,
                label: Image(systemName: selectedItem.wrappedValue.systemImage)
            ) {
                ForEach(items) { item in
                    Label(item.label, systemImage: item.systemImage)
                        //.tint(item == selectedItem.wrappedValue ? Color.accentColor : nil)
                        .tag(item)
                }
            }
            .buttonStyle(.borderless)
            .pickerStyle(.menu)
            .disabled(disabled)
        }
    }
}


