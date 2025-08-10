//
//  AdaptivePresentation.swift
//  MoistureMate
//
//  Created by David Klopp on 08.08.25.
//
import SwiftUI

private struct IsPresentedInSheetKey: EnvironmentKey {
    static let defaultValue: Bool = false
}

extension EnvironmentValues {
    var isPresentedInSheet: Bool {
        get { self[IsPresentedInSheetKey.self] }
        set { self[IsPresentedInSheetKey.self] = newValue }
    }
}

extension View {
    func adaptivePresentation<Content: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        modifier(AdaptivePresentationModifier(isPresented: isPresented, content: content))
    }
}

private struct AdaptivePresentationModifier<SheetContent: View>: ViewModifier {
    @Binding var isPresented: Bool
    let content: () -> SheetContent
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    func body(content base: Content) -> some View {
        if horizontalSizeClass == .compact {
            base.fullScreenCover(isPresented: $isPresented, content: self.content)
                .environment(\.isPresentedInSheet, false)
        } else {
            base.sheet(isPresented: $isPresented, content: self.content)
                .environment(\.isPresentedInSheet, true)
        }
    }
}
