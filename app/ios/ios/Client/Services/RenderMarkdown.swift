//
//  RenderMarkdown.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 21/01/2024.
//

import SwiftUI

struct RenderMarkdown: View {
    var text: String
    @AppStorage(ReadingSize.key) private var readingSize = ReadingSize.standard

    var body: some View {
        Text (
            ( try? AttributedString (
                markdown: self.text, options: .init ( interpretedSyntax: .inlineOnlyPreservingWhitespace )
            ) ) ?? AttributedString ( self.text )
        )
            .lineSpacing ( 10 )
            .font ( ReadingSize.font ( for: readingSize ) )
            .multilineTextAlignment ( .leading )
            .frame ( maxWidth: .infinity, alignment: .leading )
            .padding ( .horizontal, 16 )
            .padding ( .vertical, 8 )
    }
}
