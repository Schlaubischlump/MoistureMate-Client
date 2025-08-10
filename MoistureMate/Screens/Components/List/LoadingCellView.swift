//
//  LoadingCellView.swift
//  MoistureMate
//
//  Created by David Klopp on 09.08.25.
//
import SwiftUI

struct LoadingCellView: View {
    var title: String = "Loading"

    var body: some View {
        HStack {
            Spacer()
            VStack {
                ProgressView()
                    .progressViewStyle(.circular)
                    .scaleEffect(1.5)
                    .padding()
                    .foregroundColor(.secondary)
                Text(title)
                    .font(.body)
                    .foregroundColor(.secondary)
            }
            Spacer()
        }
    }
}
