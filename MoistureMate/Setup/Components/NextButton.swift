//
//  NextButton.swift
//  MoistureMate
//
//  Created by David Klopp on 06.08.25.
//
import SwiftUI

struct NextButton: View {
    var title: String
    var isDisabled: Bool = false
    var isLoading: Bool = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Group {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                } else {
                    Text(title)
                        .fontWeight(.semibold)
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .foregroundColor(.white)
            .background(isDisabled ? Color.gray : Color.blue)
            .cornerRadius(10)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled || isLoading)
        .keyboardShortcut(.return, modifiers: [])
    }
}

