//
//  DisplayInfo.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 29/12/2023.
//


import SwiftUI

struct InfoView: View {
    @Environment(ActiveData.self) var activeData
    @AppStorage(PlaceStore.placeKey) private var placeID = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        YearGuide ( )
                    } label: {
                        Text ( "This year" )
                    }
                    NavigationLink {
                        HowToRead ( )
                    } label: {
                        Text ( "How to read a day" )
                    }
                }
                Section ( "The texts" ) {
                    essayLink ( sourcesEssay )
                }
                Section ( "The calendar" ) {
                    ForEach ( calendarEssays ) { essay in
                        essayLink ( essay )
                    }
                }
                Section ( "Other Masses" ) {
                    essayLink ( votiveRulesEssay )
                    NavigationLink {
                        AdditionalMassPropers ( )
                            .navigationTitle ( "Votive Masses" )
                            .navigationBarTitleDisplayMode ( .inline )
                    } label: {
                        Text ( "Votive Masses" )
                    }
                }
                Section ( header: Text ( "Your place" ) ) {
                    if !placeID.isEmpty {
                        NavigationLink {
                            PlaceFeastList ( )
                        } label: {
                            Text ( PlaceStore.displayName )
                        }
                    }
                    NavigationLink {
                        ScrollView ( .vertical, showsIndicators: false ) {
                            VStack ( spacing: 8 ) {
                                ForEach ( self.activeData.locale?.certain_locations ?? [], id: \.self ) { locale in
                                    LocalFeast ( data: locale )
                                }
                            }
                            .padding ( .vertical, 16 )
                        }
                        .navigationTitle ( "Feasts in certain places" )
                        .navigationBarTitleDisplayMode ( .inline )
                    } label: {
                        Text ( "Feasts in certain places" )
                    }
                }
            }
            .navigationTitle ( "" )
            .navigationBarTitleDisplayMode ( .inline )
            .toolbarBackground ( .visible, for: .navigationBar )
        }
    }

    private func essayLink ( _ essay: InfoEssay ) -> some View {
        NavigationLink {
            InfoEssayPage ( essay: essay )
        } label: {
            Text ( essay.title )
        }
    }
}

struct InfoEssayPage: View {
    let essay: InfoEssay

    private var sections: [ InfoEssaySection ] {
        var built: [ InfoEssaySection ] = [ ]
        var heading: String?
        var blocks: [ InfoBlock ] = [ ]
        for block in essay.blocks {
            if case .heading ( let title ) = block {
                if heading != nil || !blocks.isEmpty {
                    built.append ( InfoEssaySection ( heading: heading, blocks: blocks ) )
                }
                heading = title
                blocks = [ ]
            } else {
                blocks.append ( block )
            }
        }
        if heading != nil || !blocks.isEmpty {
            built.append ( InfoEssaySection ( heading: heading, blocks: blocks ) )
        }
        return built
    }

    var body: some View {
        ScrollView ( .vertical, showsIndicators: false ) {
            VStack ( alignment: .leading, spacing: 14 ) {
                ForEach ( Array ( sections.enumerated ( ) ), id: \.offset ) { _, section in
                    InfoEssayCard ( section: section )
                }
            }
            .padding ( .horizontal, 16 )
            .padding ( .top, 18 )
            .padding ( .bottom, 28 )
        }
        .background ( Color ( .systemGroupedBackground ) )
        .navigationTitle ( essay.title )
        .navigationBarTitleDisplayMode ( .inline )
    }
}

private struct InfoEssaySection {
    let heading: String?
    let blocks: [ InfoBlock ]
}

private struct InfoEssayCard: View {
    let section: InfoEssaySection

    var body: some View {
        VStack ( alignment: .leading, spacing: 12 ) {
            if let heading = section.heading {
                Text ( heading.uppercased ( ) )
                    .font ( .system ( size: 12, weight: .bold ) )
                    .foregroundStyle ( Color ( red: 0.65, green: 0.08, blue: 0.08 ) )
                    .tracking ( 1.1 )
            }
            ForEach ( Array ( section.blocks.enumerated ( ) ), id: \.offset ) { _, block in
                essayBlock ( block )
            }
        }
        .padding ( 16 )
        .frame ( maxWidth: .infinity, alignment: .leading )
        .background ( Color ( .secondarySystemGroupedBackground ) )
        .clipShape ( RoundedRectangle ( cornerRadius: 16 ) )
    }

    @ViewBuilder
    private func essayBlock ( _ block: InfoBlock ) -> some View {
        switch block {
        case .heading:
            EmptyView ( )
        case .paragraph ( let text ):
            Text ( text )
                .font ( .body )
                .foregroundStyle ( .primary )
                .multilineTextAlignment ( .leading )
                .lineSpacing ( 4 )
                .frame ( maxWidth: .infinity, alignment: .leading )
        case .bullets ( let items ):
            VStack ( alignment: .leading, spacing: 10 ) {
                ForEach ( items, id: \.self ) { item in
                    HStack ( alignment: .firstTextBaseline, spacing: 10 ) {
                        Circle ( )
                            .fill ( Color ( red: 0.65, green: 0.08, blue: 0.08 ) )
                            .frame ( width: 6, height: 6 )
                            .padding ( .top, 6 )
                        Text ( item )
                            .font ( .body )
                            .foregroundStyle ( .primary )
                            .multilineTextAlignment ( .leading )
                            .frame ( maxWidth: .infinity, alignment: .leading )
                    }
                }
            }
        case .license ( let text ):
            Text ( text )
                .font ( .footnote )
                .foregroundStyle ( .secondary )
                .multilineTextAlignment ( .leading )
                .lineSpacing ( 3 )
                .frame ( maxWidth: .infinity, alignment: .leading )
        }
    }
}

struct HowToRead: View {
    private let rows: [ ( String, String ) ] = [
        ( "Colour", "The bar is the colour of the Mass. A feast keeps its own colour when the season wears another." ),
        ( "Season", "The season tag stays beside the feast, in the colour of the season." ),
        ( "Fast", "Complete abstinence, a fast day, and partial abstinence are marked when the day requires them." ),
        ( "Class", "The class is the rank of the feast, from the first class to the fourth." ),
        ( "Commemoration", "A commemoration is set under the feast, in a smaller line." ),
        ( "Gloria, Creed, preface", "Gl is the Gloria. Cr is the Creed. The preface of the day follows them." )
    ]

    var body: some View {
        ScrollView ( .vertical, showsIndicators: false ) {
            VStack ( alignment: .leading, spacing: 14 ) {
                ForEach ( rows, id: \.0 ) { row in
                    VStack ( alignment: .leading, spacing: 8 ) {
                        Text ( row.0.uppercased ( ) )
                            .font ( .system ( size: 12, weight: .bold ) )
                            .foregroundStyle ( Color ( red: 0.65, green: 0.08, blue: 0.08 ) )
                            .tracking ( 1.1 )
                        Text ( row.1 )
                            .font ( .body )
                            .foregroundStyle ( .primary )
                            .fixedSize ( horizontal: false, vertical: true )
                    }
                    .padding ( 16 )
                    .frame ( maxWidth: .infinity, alignment: .leading )
                    .background ( Color ( .secondarySystemGroupedBackground ) )
                    .clipShape ( RoundedRectangle ( cornerRadius: 16 ) )
                }
            }
            .padding ( .horizontal, 16 )
            .padding ( .top, 18 )
            .padding ( .bottom, 28 )
        }
        .background ( Color ( .systemGroupedBackground ) )
        .navigationTitle ( "How to read a day" )
        .navigationBarTitleDisplayMode ( .inline )
    }
}

struct PlaceFeastList: View {
    @Environment(ActiveData.self) var activeData

    private var marks: [ PlaceStore.PlaceMark ] {
        PlaceStore.marks ( in: activeData.locale )
    }

    var body: some View {
        ScrollView ( .vertical, showsIndicators: false ) {
            VStack ( alignment: .leading, spacing: 8 ) {
                ForEach ( marks, id: \.name ) { mark in
                    if marks.count > 1 {
                        Text ( mark.name )
                            .font ( .headline )
                            .foregroundStyle ( .primary )
                            .padding ( .horizontal, 20 )
                            .padding ( .top, 12 )
                    }
                    ForEach ( mark.feasts, id: \.self ) { feast in
                        LocalFeast ( data: feast )
                    }
                }
            }
            .padding ( .vertical, 16 )
        }
        .navigationTitle ( PlaceStore.displayName )
        .navigationBarTitleDisplayMode ( .inline )
    }
}
