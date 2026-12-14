//
//  Row.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 11/07/2023.
//

import SwiftUI

struct OrdoRow: View {
    @Environment(\.colorScheme) var colorScheme
    let feast: OrdoDay
    let year: String

    /// Colour of the Mass. A feast keeps its own colour.
    private var theme: LiturgicalTheme {
        LiturgicalTheme ( day: feast )
    }

    /// Colour of the season, kept even when the feast wears something else.
    private var seasonTheme: LiturgicalTheme {
        LiturgicalTheme ( season: feast.season )
    }

    var body: some View {
        let isLightModeWhite = (colorScheme == .light && theme.isWhite)

        HStack ( spacing: 0 ) {
            Rectangle ( )
                .fill ( theme.accent )
                .frame ( width: 4 )
                .clipShape ( RoundedRectangle ( cornerRadius: 2 ) )
                .overlay (
                    RoundedRectangle ( cornerRadius: 2 )
                        .stroke ( Color.secondary.opacity ( 0.4 ), lineWidth: isLightModeWhite ? 0.5 : 0 )
                )
                .padding ( .trailing, 10 )

            DisplayDate ( date: feast.date )
                .padding ( .trailing, 10 )

            VStack ( alignment: .leading, spacing: 4 ) {
                OrdoFeast ( data: self.feast.celebrations, theme: theme )
                TagFlow ( spacing: 5 ) {
                    if !self.feast.season.title.isEmpty {
                        Tag (
                            title: self.feast.season.title,
                            accent: seasonTheme.accent,
                            isWhite: seasonTheme.isWhite
                        )
                    }
                    ForEach ( self.feast.fasting, id: \.self ) { fast in
                        Tag (
                            title: fast,
                            accent: LiturgicalTheme ( colors: "v" ).accent
                        )
                    }
                }
                .frame ( maxWidth: .infinity, alignment: .leading )
                .padding ( [ .top ], 4 )
            }
            .frame ( maxWidth: .infinity, alignment: .leading )
        }
        .padding ( .vertical, 4 )
    }
}
