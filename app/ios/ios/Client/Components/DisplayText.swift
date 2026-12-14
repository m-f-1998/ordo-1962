//
//  TextDisplay.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 26/07/2023.
//

import SwiftUI

struct DisplayText: View {
    var text: String
    var notice: String? = nil
    var loading: Bool = false

    var body: some View {
        ScrollView ( .vertical, showsIndicators: false ) {
            VStack ( alignment: .leading, spacing: 0 ) {
                if let notice {
                    VStack ( alignment: .leading, spacing: 6 ) {
                        Text ( "Machine translation. Not a liturgical translation." )
                            .font ( .subheadline.weight ( .semibold ) )
                        Text ( notice )
                            .font ( .caption )
                            .foregroundStyle ( .secondary )
                    }
                    .foregroundStyle ( .primary )
                    .multilineTextAlignment ( .leading )
                    .frame ( maxWidth: .infinity, alignment: .leading )
                    .padding ( 16 )
                    .background ( Color ( .secondarySystemBackground ) )
                    .clipShape ( RoundedRectangle ( cornerRadius: 16 ) )
                    .padding ( .horizontal, 16 )
                    .padding ( .top, 12 )
                }
                if loading {
                    ProgressView ( )
                        .frame ( maxWidth: .infinity )
                        .padding ( .vertical, 48 )
                        .accessibilityLabel ( "Translating" )
                } else {
                    RenderMarkdown ( text: text )
                }
            }
            .frame ( maxWidth: .infinity, alignment: .topLeading )
            .padding ( .bottom, 40 )
        }
        .frame ( maxWidth: .infinity, maxHeight: .infinity, alignment: .top )
    }
}
