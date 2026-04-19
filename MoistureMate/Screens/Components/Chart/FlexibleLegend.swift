//
//  FlexibleLegend.swift
//  MoistureMate
//
//  Created by David Klopp on 14.08.25.
//
import SwiftUI

struct FlexibleLegend: View {
    let items: [(color: Color, label: String)]
    var itemSpacing: CGFloat = 8
    
    var body: some View {
        let columns = [
            GridItem(.adaptive(minimum: 100), spacing: 12) 
        ]
        
        LazyVGrid(columns: columns, alignment: .leading, spacing: itemSpacing) {
            ForEach(items, id: \.label) { item in
                HStack(spacing: 6) {
                    Circle()
                        .fill(item.color)
                        .frame(width: 10, height: 10)
                    Text(item.label)
                        .font(.caption)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
