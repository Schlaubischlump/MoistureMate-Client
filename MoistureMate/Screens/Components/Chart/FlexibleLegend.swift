//
//  FlexibleLegend.swift
//  MoistureMate
//
//  Created by David Klopp on 14.08.25.
//
import SwiftUI

struct FlexibleLegend: View {
    let items: [(color: Color, label: String)]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(items, id: \.label) { item in
                HStack(spacing: 6) {
                    Circle()
                        .fill(item.color)
                        .frame(width: 10, height: 10)
                    Text(item.label)
                        .font(.caption)
                }
            }
        }
    }
}
