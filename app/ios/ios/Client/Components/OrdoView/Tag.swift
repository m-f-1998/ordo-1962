//
//  TagView.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 26/05/2023.
//

import SwiftUI

struct Tag: View {
    @Environment(\.colorScheme) var colorScheme
    let title: String
    let accent: Color
    var isWhite: Bool = false

    var body: some View {
        let isLightModeWhite = (colorScheme == .light && isWhite)

        Text ( verbatim: self.title )
            .font ( .system ( size: 11, weight: .semibold ) )
            .padding ( .horizontal, 8 )
            .padding ( .vertical, 4 )
            .background ( isLightModeWhite ? Color.white : accent.opacity ( 0.12 ) )
            .foregroundStyle ( isLightModeWhite ? Color.primary : accent )
            .clipShape ( Capsule ( ) )
            .overlay (
                Capsule ( )
                    .stroke ( Color.secondary.opacity ( 0.4 ), lineWidth: isLightModeWhite ? 1 : 0 )
            )
            .lineLimit ( 1 )
            .fixedSize ( horizontal: true, vertical: true )
    }
}

/// Keeps each tag on one line and moves the whole tag down when the row runs out of width.
struct TagFlow: Layout {
    var spacing: CGFloat = 5
    var lineSpacing: CGFloat = 5

    func sizeThatFits ( proposal: ProposedViewSize, subviews: Subviews, cache: inout ( ) ) -> CGSize {
        let width = proposal.width ?? .greatestFiniteMagnitude
        let rows = rows ( width: width, subviews: subviews )
        let height = rows.map ( \.height ).reduce ( 0, + ) + lineSpacing * CGFloat ( max ( rows.count - 1, 0 ) )
        return CGSize ( width: proposal.width ?? rows.map ( \.width ).max ( ) ?? 0, height: height )
    }

    func placeSubviews ( in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ( ) ) {
        var y = bounds.minY
        for row in rows ( width: bounds.width, subviews: subviews ) {
            var x = bounds.minX
            for item in row.items {
                item.view.place (
                    at: CGPoint ( x: x, y: y ),
                    proposal: ProposedViewSize ( width: item.size.width, height: item.size.height )
                )
                x += item.size.width + spacing
            }
            y += row.height + lineSpacing
        }
    }

    private struct Item {
        let view: LayoutSubview
        let size: CGSize
    }

    private struct Row {
        var items: [ Item ] = [ ]
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func rows ( width: CGFloat, subviews: Subviews ) -> [ Row ] {
        var rows: [ Row ] = [ ]
        var row = Row ( )
        for view in subviews {
            let size = view.sizeThatFits ( .unspecified )
            let nextWidth = row.items.isEmpty ? size.width : row.width + spacing + size.width
            if !row.items.isEmpty && nextWidth > width {
                rows.append ( row )
                row = Row ( )
            }
            row.items.append ( Item ( view: view, size: size ) )
            row.width = row.items.count == 1 ? size.width : row.width + spacing + size.width
            row.height = max ( row.height, size.height )
        }
        if !row.items.isEmpty {
            rows.append ( row )
        }
        return rows
    }
}
