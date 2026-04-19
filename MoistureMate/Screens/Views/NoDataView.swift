//
//  NoDataView.swift
//  MoistureMate
//
//  Created by David Klopp on 08.08.25.
//
import SwiftUI

struct NoDataView: View {
    let title: String
    let message: String
    var systemImageName: String?
    var subtitlePadding: CGFloat = 16

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()
            
            VStack(spacing: subtitlePadding) {
                if let systemImageName {
                    Image(systemName: systemImageName)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 64, height: 64)
                        .foregroundColor(.gray.opacity(0.6))
                }
                Text(title)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text(message)
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)
            }
            .padding()
        }
    }
}
