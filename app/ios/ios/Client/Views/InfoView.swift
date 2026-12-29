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

    var body: some View {
        ScrollView ( .vertical, showsIndicators: false ) {
            VStack ( alignment: .leading, spacing: 22 ) {
                ForEach ( Array ( essay.blocks.enumerated ( ) ), id: \.offset ) { _, block in
                    essayBlock ( block )
                }
            }
            .padding ( .horizontal, 20 )
            .padding ( .vertical, 24 )
        }
        .navigationTitle ( essay.title )
        .navigationBarTitleDisplayMode ( .inline )
    }

    @ViewBuilder
    private func essayBlock ( _ block: InfoBlock ) -> some View {
        switch block {
        case .heading ( let title ):
            Text ( title )
                .font ( .system ( .title3, design: .serif ).weight ( .semibold ) )
                .foregroundStyle ( .primary )
                .frame ( maxWidth: .infinity, alignment: .leading )
        case .paragraph ( let text ):
            Text ( text )
                .font ( .system ( .body, design: .serif ) )
                .foregroundStyle ( .primary )
                .multilineTextAlignment ( .leading )
                .lineSpacing ( 5 )
                .frame ( maxWidth: .infinity, alignment: .leading )
        case .bullets ( let items ):
            VStack ( alignment: .leading, spacing: 8 ) {
                ForEach ( items, id: \.self ) { item in
                    HStack ( alignment: .firstTextBaseline, spacing: 10 ) {
                        Text ( "•" )
                            .font ( .system ( .body, design: .serif ) )
                        Text ( item )
                            .font ( .system ( .body, design: .serif ) )
                            .multilineTextAlignment ( .leading )
                            .frame ( maxWidth: .infinity, alignment: .leading )
                    }
                }
            }
        case .license ( let text ):
            Text ( text )
                .font ( .system ( .footnote, design: .serif ) )
                .foregroundStyle ( .secondary )
                .multilineTextAlignment ( .leading )
                .lineSpacing ( 4 )
                .frame ( maxWidth: .infinity, alignment: .leading )
                .padding ( 14 )
                .background ( Color ( .secondarySystemBackground ) )
                .clipShape ( RoundedRectangle ( cornerRadius: 12 ) )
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
        List {
            ForEach ( rows, id: \.0 ) { row in
                VStack ( alignment: .leading, spacing: 4 ) {
                    Text ( row.0 )
                        .font ( .headline )
                    Text ( row.1 )
                        .font ( .body )
                        .foregroundStyle ( .secondary )
                        .fixedSize ( horizontal: false, vertical: true )
                }
                .padding ( .vertical, 4 )
            }
        }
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
