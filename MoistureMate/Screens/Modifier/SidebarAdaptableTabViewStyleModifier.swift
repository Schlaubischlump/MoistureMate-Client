//
//  SidebarAdaptableTabViewStyleModifier.swift
//  MoistureMate
//
//  Created by David Klopp on 08.08.25.
//
import SwiftUI

struct SidebarAdaptableTabViewStyleModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 18, macOS 15, *) {
            content.tabViewStyle(.sidebarAdaptable)
        } else {
            content // no-op below iOS 18
        }
    }
}

extension View {
    func sidebarAdaptableTabViewStyle() -> some View {
        modifier(SidebarAdaptableTabViewStyleModifier())
    }
}
