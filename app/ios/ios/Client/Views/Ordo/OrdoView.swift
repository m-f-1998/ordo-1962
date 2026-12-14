//
//  OrdoView.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 19/04/2023.
//

import SwiftUI

struct OrdoView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(ActiveData.self) var activeData
    @Environment(TabStateHandler.self) private var tabState

    @State var search: String = ""
    @State private var searchResults: [ OrdoDay ] = [ ]
    /// The Duo hides the sidebar when a result is opened. Keep the query across that dismissal.
    @State private var keepSearch = false
    @State private var columns: NavigationSplitViewVisibility = .automatic
    @State var first_load: Bool = true
    @State var year: Int = CurrentYear ( )
    @State private var showGoToDate = false
    @State private var currentlyViewingDate: Date = .now
    @State private var selectedDayID: String?
    @State private var scrollTarget: String?
    @State private var openedDay: OrdoDay?
    @State private var screenshotPropers = false

    var body: some View {
        Group {
            if sizeClass == .regular {
                wideOrdo
            } else {
                compactOrdo
            }
        }
        .sheet ( isPresented: $showGoToDate ) {
            GoToDateSheet (
                initialDate: currentlyViewingDate,
                onSelect: { chosenYear, date in
                    var cal = Calendar ( identifier: .gregorian )
                    cal.locale = Locale ( identifier: "en_GB" )
                    let month = cal.shortMonthSymbols [ cal.component ( .month, from: date ) - 1 ]
                    let day = cal.component ( .day, from: date )
                    self.year = chosenYear
                    currentlyViewingDate = date
                    guard let id = activeData.GetYear ( year: chosenYear )?.getDay ( month: month, day: day ).date.combined,
                          !id.isEmpty, id != "01 Jan 0001" else { return }
                    reveal ( id: id )
                }
            )
        }
        .onChange ( of: tabState.openDayID ) { _, id in
            openLinkedDay ( id )
        }
        .onAppear {
            openLinkedDay ( tabState.openDayID )
        }
    }

    /// iPad 13" and the iPhone Duo inner display. The ordo stays put and the propers open beside it.
    private var wideOrdo: some View {
        NavigationSplitView ( columnVisibility: $columns ) {
            eventList ( onSelect: { day in
                keepSearch = !search.isEmpty
                selectedDayID = day.date.combined
                currentlyViewingDate = date ( from: day )
            } )
            .navigationTitle ( "" )
            .navigationBarTitleDisplayMode ( .inline )
            .searchable ( text: $search, isPresented: Binding (
                get: { tabState.isSearching },
                set: { tabState.isSearching = $0 }
            ), prompt: "Search feasts and seasons…" )
            .toolbar { ordoToolbar }
        } detail: {
            if let day = selectedDay {
                DisplayPropers ( celebrations: day.celebrations.filter { $0.propers.count > 0 } )
                    .id ( day.date.combined )
                    .navigationTitle ( day.celebrations.first?.title ?? "Propers" )
                    .navigationBarTitleDisplayMode ( .inline )
            } else {
                ContentUnavailableView (
                    "Today’s Mass",
                    systemImage: "calendar",
                    description: Text ( "Choose a day from the ordo." )
                )
            }
        }
        .navigationSplitViewStyle ( .balanced )
        .onChange ( of: search ) { old, new in
            if keepSearch, new.isEmpty, !old.isEmpty {
                search = old
            }
        }
        .onChange ( of: columns ) { _, visibility in
            if visibility != .detailOnly {
                keepSearch = false
            }
        }
        .onAppear {
            if selectedDayID == nil {
                let today = activeData.GetIDToday ( )
                if !today.isEmpty {
                    selectedDayID = today
                }
            }
        }
        .onChange ( of: year ) { _, newYear in
            guard let selectedDayID else { return }
            let parts = selectedDayID.split ( separator: " " )
            guard parts.count == 3, parts [ 2 ] != Substring ( String ( newYear ) ) else { return }
            let moved = "\(parts[0]) \(parts[1]) \(newYear)"
            if activeData.GetYear ( year: newYear )?.ordo.flatMap({ $0 }).contains(where: { $0.date.combined == moved }) == true {
                self.selectedDayID = moved
            }
        }
    }

    private var compactOrdo: some View {
        ScrollViewReader { proxy in
            NavigationStack {
                eventList ( onSelect: nil )
                    .scrollDismissesKeyboard ( .immediately )
                    .scrollIndicators ( .hidden )
                    .navigationTitle ( "" )
                    .navigationBarTitleDisplayMode ( .inline )
                    .searchable ( text: $search, isPresented: Binding (
                        get: { tabState.isSearching },
                        set: { tabState.isSearching = $0 }
                    ), prompt: "Search feasts and seasons…" )
                    .toolbar { ordoToolbar }
                    .onChange ( of: self.year ) { _, newYear in
                        if newYear == CurrentYear ( ) {
                            currentlyViewingDate = .now
                        } else {
                            currentlyViewingDate = Calendar.current.date ( from: DateComponents ( year: newYear, month: 1, day: 1 ) ) ?? .now
                        }
                    }
                    .onChange ( of: self.search ) { _, new in
                        if new.isEmpty && !tabState.isSearching {
                            proxy.scrollTo ( "Jan" )
                        }
                    }
                    .onChange ( of: scrollTarget ) { _, id in
                        guard let id else { return }
                        DispatchQueue.main.asyncAfter ( deadline: .now ( ) + 0.1 ) {
                            withAnimation {
                                proxy.scrollTo ( id, anchor: .top )
                            }
                        }
                    }
                    .navigationDestination ( item: $openedDay ) { day in
                        DisplayPropers ( celebrations: day.celebrations.filter { $0.propers.count > 0 } )
                            .navigationTitle ( day.celebrations.first?.title ?? "Propers" )
                            .navigationBarTitleDisplayMode ( .inline )
                    }
                    .navigationDestination ( isPresented: $screenshotPropers ) {
                        let day = activeData.GetYear ( )?.getDay ( month: CurrentMonth ( ), day: CurrentDay ( ) )
                        DisplayPropers ( celebrations: day?.celebrations.filter { $0.propers.count > 0 } ?? [ ] )
                            .navigationTitle ( day?.celebrations.first?.title ?? "Propers" )
                            .navigationBarTitleDisplayMode ( .inline )
                    }
                    .onAppear {
                        if self.first_load {
                            self.first_load = false
                            if ProcessInfo.processInfo.environment [ "ORDO_SCREEN" ] == "propers" {
                                DispatchQueue.main.asyncAfter ( deadline: .now ( ) + 0.8 ) {
                                    screenshotPropers = true
                                }
                            }
                        }
                    }
            }
        }
    }

    private func eventList ( onSelect: ( ( OrdoDay ) -> Void )? ) -> some View {
        OrdoEventList (
            search: self.$search,
            results: self.$searchResults,
            year: self.$year,
            onSelect: onSelect,
            selectedID: selectedDayID,
            scrollToID: scrollTarget
        )
    }

    private let firstYear = 2023
    private let lastYear = 2123

    @ToolbarContentBuilder
    private var ordoToolbar: some ToolbarContent {
        ToolbarItem ( placement: .principal ) {
            HStack ( spacing: 18 ) {
                Button {
                    stepYear ( -1 )
                } label: {
                    Image ( systemName: "chevron.left" )
                }
                .disabled ( year <= firstYear )
                .accessibilityLabel ( "Previous year" )

                Text ( verbatim: String ( year ) )
                    .font ( .headline.monospacedDigit ( ) )
                    .accessibilityLabel ( "Year \(year)" )

                Button {
                    stepYear ( 1 )
                } label: {
                    Image ( systemName: "chevron.right" )
                }
                .disabled ( year >= lastYear )
                .accessibilityLabel ( "Next year" )
            }
            .buttonStyle ( .plain )
            .foregroundStyle ( .primary )
        }
        ToolbarItem ( placement: .topBarTrailing ) {
            Menu {
                Button {
                    goToToday ( )
                } label: {
                    Label ( "Go To Today", systemImage: "calendar.circle.fill" )
                }
                Button {
                    showGoToDate = true
                } label: {
                    Label ( "Go To Date…", systemImage: "calendar.badge.clock" )
                }
            } label: {
                Image ( systemName: "calendar" )
                    .fontWeight ( .medium )
            }
        }
    }

    private func stepYear ( _ delta: Int ) {
        let next = year + delta
        guard next >= firstYear, next <= lastYear else { return }
        guard let id = activeData.GetYear ( year: next )?.ordo.first?.first?.date.combined, !id.isEmpty else {
            year = next
            return
        }
        keepSearch = false
        search = ""
        tabState.isSearching = false
        year = next
        currentlyViewingDate = Calendar.current.date ( from: DateComponents ( year: next, month: 1, day: 1 ) ) ?? currentlyViewingDate
        selectedDayID = id
        scrollTarget = id
    }

    private var selectedDay: OrdoDay? {
        guard let selectedDayID, !selectedDayID.isEmpty else { return nil }
        return activeData.GetYear ( year: year )?.ordo
            .flatMap { $0 }
            .first { $0.date.combined == selectedDayID }
    }

    private func goToToday ( ) {
        if self.year != CurrentYear ( ) {
            self.year = CurrentYear ( )
        }
        currentlyViewingDate = .now
        let today = activeData.GetIDToday ( )
        guard !today.isEmpty else { return }
        reveal ( id: today )
    }

    private func reveal ( id: String ) {
        selectedDayID = id
        scrollTarget = nil
        DispatchQueue.main.asyncAfter ( deadline: .now ( ) + 0.15 ) {
            scrollTarget = id
        }
    }

    private func openLinkedDay ( _ id: String? ) {
        guard let id, !id.isEmpty else { return }
        let parts = id.split ( separator: " " )
        guard parts.count == 3, let linkedYear = Int ( parts [ 2 ] ) else { return }
        guard let ordoDay = activeData.GetYear ( year: linkedYear )?.ordo
            .flatMap ( { $0 } )
            .first ( where: { $0.date.combined == id } ) else { return }
        tabState.openDayID = nil
        keepSearch = false
        tabState.isSearching = false
        search = ""
        year = linkedYear
        currentlyViewingDate = date ( from: ordoDay )
        selectedDayID = id
        scrollTarget = id
        guard sizeClass != .regular else { return }
        DispatchQueue.main.asyncAfter ( deadline: .now ( ) + 0.35 ) {
            openedDay = ordoDay
        }
    }

    private func date ( from day: OrdoDay ) -> Date {
        let formatter = DateFormatter ( )
        formatter.locale = Locale ( identifier: "en_GB" )
        formatter.dateFormat = "dd MMM yyyy"
        return formatter.date ( from: day.date.combined ) ?? currentlyViewingDate
    }
}
