//
//  AddButton.swift
//  MoistureMate
//
//  Created by David Klopp on 03.08.25.
//
import SwiftUI


/**
 * This file provides a view modifier that automatically converts between between floating button in the lower right corner in compact layout and toolbar button
 * in regular layout.
 */

fileprivate enum ConvertibleToolbarButtonStyle {
    case floating(prominent: Bool)
    case toolbar
}

fileprivate struct AdaptiveActionButtonStyleModifier: ViewModifier {
    let style: ConvertibleToolbarButtonStyle
    
    func body(content: Content) -> some View {
        if useLiquidClass {
            switch (style) {
            case .floating(let isProminent):
                if #available(iOS 26.0, *) {
                    content
                        .buttonStyle(.borderless)
                        .bold()
                        .labelStyle(.iconOnly)
                        .tint(isProminent ? .white : .primary)
                        .glassEffect(.regular.tint(isProminent ? .accentColor : nil).interactive())
                } else {
                    content
                        .buttonStyle(.borderless)
                        .bold()
                        .labelStyle(.iconOnly)
                }
            case .toolbar:
                    content.buttonStyle(.borderless)
                        .bold()
                        .labelStyle(.iconOnly)
                }
        } else {
            content
                .buttonStyle(.borderless)
                .labelStyle(.titleAndIcon)
        }
    }
}

fileprivate extension View {
    func adaptiveActionButtonViewStyle(style: ConvertibleToolbarButtonStyle) -> some View {
        modifier(AdaptiveActionButtonStyleModifier(style: style))
    }
}

struct AdaptiveActionButton: View {
    var title: String
    var systemImage: String
    var isProminent: Bool = true
    let action: () -> Void
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
        
    var isCompact: Bool {
        horizontalSizeClass == .compact
    }

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .frame(width: 25, height: 25)
                .padding()
        }
        .adaptiveActionButtonViewStyle(style: isCompact ? .floating(prominent: isProminent) : .toolbar)
    }
}

func AddButton(title: String, isProminent: Bool = true, action: @escaping () -> Void) -> AdaptiveActionButton {
    AdaptiveActionButton(title: title, systemImage: "plus", isProminent: isProminent, action: action)
}

func RefreshButton(title: String, isProminent: Bool = false, action: @escaping () -> Void) -> AdaptiveActionButton {
    AdaptiveActionButton(title: title, systemImage: "arrow.clockwise", isProminent: isProminent, action: action)
}


struct AdaptiveActionButtonsModifier<Actions: View>: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @ViewBuilder var actions: () -> Actions

    var isCompact: Bool {
        useLiquidClass && horizontalSizeClass == .compact
    }
    
    func body(content: Content) -> some View {
        if isCompact {
            content
                .overlay(alignment: .bottomTrailing) {
                    HStack(spacing: 12) {
                        actions()
                    }
                    .padding()
                }
        } else {
            content
                .toolbar {
                    ToolbarItemGroup(placement: .primaryAction) {
                        actions()
                    }
                }
        }
    }
}

extension View {
    func adaptiveActionButtons<Actions: View>(
        @ViewBuilder actions: @escaping () -> Actions
    ) -> some View {
        self.modifier(AdaptiveActionButtonsModifier(actions: actions))
    }
}
