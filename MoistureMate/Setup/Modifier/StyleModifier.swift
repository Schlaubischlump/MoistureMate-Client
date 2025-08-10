//
//  TextFieldModifier.swift
//  MoistureMate
//
//  Created by David Klopp on 07.08.25.
//
import SwiftUI

enum Style {
    case none
    case roundedBorder(String? = nil)
}

struct StyleModifier: ViewModifier {
    var style: Style
    
    func body(content: Content) -> some View {
        switch (style) {
        case .none:
            content
        case .roundedBorder(let title):
            VStack(spacing: 8) {
                if let title {
                    HStack {
                        Text(title)
                            .font(.headline)
                            .fontWeight(.medium)
                            .foregroundStyle(Color.secondary)
                        Spacer()
                    }
                }
                content
                    //.padding()
                    .background(Color(.systemBackground))
                    .cornerRadius(10)
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color(.separator), lineWidth: 1)
                    )
            }
        }
    }
}

extension View {
    func customStyle(_ style: Style = .none) -> some View {
        self.modifier(StyleModifier(style: style))
    }
}
