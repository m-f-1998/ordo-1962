//
//  OrdoEventList.swift
//  ordo-1962
//

import SwiftUI

struct OrdoEventList: View {
    @Environment(ActiveData.self) var activeData
    @Binding var search: String
    @Binding var results: [ OrdoDay ]
    @Binding var year: Int
    /// When set, a tap selects the day instead of pushing a new screen. Used on iPad and iPhone Duo.
    var onSelect: ( ( OrdoDay ) -> Void )? = nil
    var selectedID: String? = nil
    var scrollToID: String? = nil

    /// The list lays out at 1 January. Stay covered until today is actually on screen.
    @State private var placed = false

    private var months: [ [ OrdoDay ] ] {
        activeData.GetYear ( year: year )?.ordo ?? []
    }

    private var todayID: String {
        activeData.GetIDToday ( )
    }

    /// Current year, not searching. Other years and search results open at the top.
    private var opensOnToday: Bool {
        search.isEmpty && year == CurrentYear ( ) && !todayID.isEmpty
    }

    var body: some View {
        monthList
    }

    private var monthList: some View {
        ScrollViewReader { proxy in
            ZStack {
                List {
                    if search.isEmpty {
                        ForEach ( months, id: \.self ) { month in
                            Section ( header: Text ( month.first?.date.month.uppercased ( ) ?? "" )
                                .font ( .system ( size: 14, weight: .bold, design: .serif ) )
                                .foregroundStyle ( .red )
                                .padding ( .top, 10 )
                            ) {
                                ForEach ( month ) { day in
                                    dayLink ( day ) {
                                        OrdoRow ( feast: day, year: String ( self.year ) )
                                    }
                                    .id ( day.date.combined )
                                    .onAppear {
                                        if day.date.combined == todayID {
                                            placed = true
                                        }
                                    }
                                    .padding ( [ .vertical ], 8 )
                                }
                            }
                            .id ( month.first?.date.month ?? "" )
                        }
                    } else {
                        Section ( header: Text ( "SEARCH RESULTS" )
                            .font ( .system ( size: 12, weight: .bold, design: .serif ) )
                            .foregroundStyle ( .red )
                        ) {
                            ForEach ( results ) { day in
                                dayLink ( day ) {
                                    OrdoRow ( feast: day, year: String ( self.year ) )
                                }
                                .id ( day.date.combined )
                                .padding ( [ .vertical ], 8 )
                            }
                        }
                    }
                }
                    .listSectionSpacing ( .compact )
                    .overlay {
                        if self.results.isEmpty, !self.search.isEmpty {
                            ContentUnavailableView.search ( text: self.search )
                        }
                    }

                if opensOnToday && !placed {
                    Color ( uiColor: .systemGroupedBackground )
                        .frame ( maxWidth: .infinity, maxHeight: .infinity )
                }
            }
            .onAppear {
                guard search.isEmpty else { return }
                if let scrollToID, !scrollToID.isEmpty {
                    place ( proxy, id: scrollToID )
                    placed = true
                    return
                }
                guard opensOnToday, !placed else { return }
                place ( proxy, id: todayID )
                DispatchQueue.main.async {
                    place ( proxy, id: self.todayID )
                }
                DispatchQueue.main.asyncAfter ( deadline: .now ( ) + 0.3 ) {
                    placed = true
                }
            }
            .onChange ( of: scrollToID ) { _, id in
                guard search.isEmpty, let id, !id.isEmpty else { return }
                placed = true
                DispatchQueue.main.async {
                    self.place ( proxy, id: id, animated: true )
                }
            }
            .onChange ( of: year ) { _, newYear in
                guard search.isEmpty else { return }
                if let scrollToID, !scrollToID.isEmpty {
                    let target = scrollToID
                    DispatchQueue.main.asyncAfter ( deadline: .now ( ) + 0.15 ) {
                        self.place ( proxy, id: target, animated: true )
                    }
                    return
                }
                let id: String
                if newYear == CurrentYear ( ) {
                    let today = activeData.GetIDToday ( )
                    guard !today.isEmpty else { return }
                    id = today
                } else if let first = months.first?.first?.date.combined, !first.isEmpty {
                    id = first
                } else {
                    return
                }
                place ( proxy, id: id )
            }
            .task ( id: search ) {
                guard !search.isEmpty else {
                    results = []
                    return
                }

                guard let snapshot = activeData.getSearchSnapshot ( year: year ) else { return }
                let queryWords = search.lowercased ( ).components ( separatedBy: .whitespacesAndNewlines ).filter { !$0.isEmpty }

                let filtered: [ OrdoDay ] = await Task.detached ( priority: .userInitiated ) {
                    var result: [ OrdoDay ] = []
                    for entry in snapshot.entries {
                        let matchesAll = queryWords.allSatisfy { entry.text.contains ( $0 ) }
                        if matchesAll {
                            let day = snapshot.months [ entry.month ] [ entry.day ]
                            result.append ( day )
                        }
                    }
                    return result
                }.value

                guard !Task.isCancelled else { return }
                results = filtered
            }
        }
    }

    private func place ( _ proxy: ScrollViewProxy, id: String, animated: Bool = false ) {
        if animated {
            withAnimation {
                proxy.scrollTo ( id, anchor: .top )
            }
            return
        }
        var transaction = Transaction ( )
        transaction.disablesAnimations = true
        withTransaction ( transaction ) {
            proxy.scrollTo ( id, anchor: .top )
        }
    }

    @ViewBuilder
    private func dayLink < Label: View > ( _ day: OrdoDay, @ViewBuilder label: ( ) -> Label ) -> some View {
        if let onSelect {
            Button {
                onSelect ( day )
            } label: {
                label ( )
            }
            .buttonStyle ( .plain )
            .listRowBackground ( selectedID == day.date.combined ? Color.primary.opacity ( 0.06 ) : nil )
        } else {
            NavigationLink {
                DisplayPropers ( celebrations: day.celebrations.filter { $0.propers.count > 0 } )
            } label: {
                label ( )
            }
        }
    }
}
