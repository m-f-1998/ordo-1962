//
//  SettingsView.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 10/05/2023.
//

import SwiftUI
import AlertToast

@Observable
class AlertViewModel {
    var show = false
    var alertToast = AlertToast ( type: .regular, title: "" ) {
        didSet {
            show.toggle ( )
        }
    }
}

struct Settings: View {
    @Environment(ActiveData.self) var activeData
    @AppStorage(PlaceStore.placeKey) private var placeID = ""
    @AppStorage(PlaceStore.dioceseKey) private var dioceseID = PlaceStore.allDioceses
    @AppStorage(ReadingSize.key) private var readingSize = ReadingSize.standard
    @AppStorage("angelus_on") private var angelusOn = false
    @AppStorage("angelus_hours") private var angelusHours = ""
    @State var ical_alert: AlertViewModel
    @State private var calendar: OrdoCalendar
    @State private var installedLanguages: [ TranslationAvailability.InstalledLanguage ] = [ ]

    init ( ) {
        let alert = AlertViewModel ( )
        _ical_alert = State ( initialValue: alert )
        _calendar = State ( initialValue: OrdoCalendar ( alert: alert ) )
        AngelusReminder.prepare ( )
        PlaceStore.prepare ( )
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker ( "Place", selection: $placeID ) {
                        ForEach ( PlaceStore.choices, id: \.id ) { choice in
                            Text ( choice.name ).tag ( choice.id )
                        }
                    }
                    .onChange ( of: placeID ) { _, _ in
                        dioceseID = PlaceStore.allDioceses
                    }
                    .onAppear {
                        if !placeID.isEmpty, !dioceseChoices.isEmpty, !dioceseChoices.contains ( dioceseID ) {
                            dioceseID = PlaceStore.allDioceses
                        }
                    }
                    if !dioceseChoices.isEmpty {
                        Picker ( "Diocese", selection: $dioceseID ) {
                            ForEach ( dioceseChoices, id: \.self ) { diocese in
                                Text ( dioceseLabel ( diocese ) ).tag ( diocese )
                            }
                        }
                    }
                } header: {
                    Text ( "Place" )
                } footer: {
                    Text ( "All dioceses lists the feasts of the whole country and the feasts proper to each diocese. A named diocese lists that diocese, and the country feasts that diocese does not keep on another day. The Mass of the day is not changed." )
                }
                Section ( "Reading" ) {
                    Picker ( "Size", selection: $readingSize ) {
                        Text ( "Smaller" ).tag ( ReadingSize.smaller )
                        Text ( "Standard" ).tag ( ReadingSize.standard )
                        Text ( "Larger" ).tag ( ReadingSize.larger )
                    }
                    .pickerStyle ( .segmented )
                }
                Section {
                    Toggle ( "Angelus", isOn: $angelusOn )
                        .onChange ( of: angelusOn ) { _, enabled in
                            AngelusReminder.sync ( on: enabled, hours: angelusHours ) { granted in
                                if !granted { angelusOn = false }
                            }
                        }
                    if angelusOn {
                        AngelusHourRow ( hours: $angelusHours )
                    }
                    TodayMassReminder ( )
                } header: {
                    Text ( "Reminders" )
                } footer: {
                    Text ( "Tick 6 am, noon, or 6 pm. Any combination. The morning reminder, at the time you set and for the next 30 days, gives the feast, its class, and the fast if there is one. It is renewed when the app is opened." )
                }
                CalendarExportSection ( calendar: calendar )
                Section {
                    if installedLanguages.isEmpty {
                        Text ( "None downloaded on this phone" )
                            .foregroundStyle ( .secondary )
                    } else {
                        ForEach ( installedLanguages ) { language in
                            Text ( language.name )
                        }
                        Button ( "Remove", role: .destructive ) {
                            openDownloadedLanguages ( )
                        }
                    }
                } header: {
                    Text ( "Languages on this phone" )
                } footer: {
                    Text ( "Languages downloaded on this phone. English and Latin are not listed. Remove opens Translate in Settings. Tap Languages to delete a download." )
                }
                Section ( "Contact" ) {
                    SendEmail ( )
                    MakeReview ( )
                    Link ( "Privacy policy", destination: URL ( string: "https://m-f-1998.github.io/ordo-1962/" ) ?? URL ( string: "https://github.com/m-f-1998/ordo-1962" )! )
                }
            }
            .task { await reloadLanguages ( ) }
            .onAppear {
                AngelusReminder.reconcile ( on: angelusOn, hours: angelusHours )
            }
            .toast ( isPresenting: self.$ical_alert.show ) {
                self.ical_alert.alertToast
            }
            .navigationTitle ( "" )
            .navigationBarTitleDisplayMode ( .inline )
            .toolbarBackground ( .visible, for: .navigationBar )
        }
    }

    private func dioceseLabel ( _ name: String ) -> String {
        if name == PlaceStore.allDioceses { return "All dioceses" }
        if name == "In Certain Dioceses" { return "Feasts kept in certain dioceses" }
        return name
    }

    private var dioceseChoices: [ String ] {
        guard !placeID.isEmpty else { return [ ] }
        return Array ( activeData.GetDioceses ( country: placeID ) )
    }

    private func reloadLanguages ( ) async {
        installedLanguages = await TranslationAvailability.installed ( )
    }

    /// Settings, Apps, Translate. The bundle identifier opens that page. TRANSLATE stops at Apps, and the Languages subpage cannot be opened from another app.
    private func openDownloadedLanguages ( ) {
        openSettings ( [ "App-Prefs:com.apple.Translate" ] )
    }

    private func openSettings ( _ addresses: [ String ] ) {
        guard let first = addresses.first, let url = URL ( string: first ) else { return }
        let rest = Array ( addresses.dropFirst ( ) )
        UIApplication.shared.open ( url ) { opened in
            guard !opened else { return }
            self.openSettings ( rest )
        }
    }
}

private struct CalendarExportSection: View {
    @Environment(ActiveData.self) var activeData
    var calendar: OrdoCalendar
    @State private var year = CurrentYear ( )
    @State private var report = OrdoCalendarStatus ( )
    @State private var sourceID = UserDefaults.standard.string ( forKey: OrdoCalendar.sourceKey ) ?? ""
    @State private var working = false
    @State private var confirmRemove = false

    private let firstYear = 2023
    private let lastYear = 2123

    var body: some View {
        Section {
            if report.denied {
                Text ( "Calendar access is off" )
            } else if report.present {
                VStack ( alignment: .leading, spacing: 2 ) {
                    Text ( OrdoCalendar.title )
                    Text ( report.account )
                        .font ( .footnote )
                        .foregroundStyle ( .secondary )
                }
            } else {
                Text ( "Not in Calendar" )
            }
            yearControl
            if !report.present, !report.denied, report.sources.count > 1 {
                Picker ( "Account", selection: $sourceID ) {
                    Text ( "Choose" ).tag ( "" )
                    ForEach ( report.sources, id: \.id ) { source in
                        Text ( source.title ).tag ( source.id )
                    }
                }
            }
            if report.denied {
                Button ( "Open Settings" ) {
                    guard let settings = URL ( string: UIApplication.openSettingsURLString ) else { return }
                    UIApplication.shared.open ( settings )
                }
            } else {
                Button {
                    addOrUpdateYear ( )
                } label: {
                    Text ( verbatim: report.yearAdded ? "Update \(year)" : "Add \(year)" )
                }
                .disabled ( working )
            }
            if report.yearAdded {
                Button ( role: .destructive ) {
                    confirmRemove = true
                } label: {
                    Text ( verbatim: "Remove \(year)" )
                }
                .disabled ( working )
            }
        } header: {
            Text ( "Calendar" )
        } footer: {
            Text ( calendarFooter )
        }
        .task { report = await calendar.inspect ( year: year ) }
        .onChange ( of: year ) { _, _ in
            Task { report = await calendar.inspect ( year: year ) }
        }
        .onChange ( of: sourceID ) { _, id in
            guard !id.isEmpty, !report.present, !working else { return }
            addOrUpdateYear ( )
        }
        .confirmationDialog ( "Remove \(String ( year ))?", isPresented: $confirmRemove, titleVisibility: .visible ) {
            Button ( role: .destructive ) {
                calendar.remove ( year: year )
                Task { report = await calendar.inspect ( year: year ) }
            } label: {
                Text ( verbatim: "Remove \(year)" )
            }
            Button ( "Cancel", role: .cancel ) { }
        } message: {
            Text ( verbatim: "The days this app added for \(year) are deleted. Other years stay." )
        }
    }

    private func addOrUpdateYear ( ) {
        working = true
        Task {
            if !report.present {
                guard await calendar.unlock ( ) else {
                    report = await calendar.inspect ( year: year )
                    working = false
                    return
                }
                report = await calendar.inspect ( year: year )
                if report.sources.count > 1, sourceID.isEmpty {
                    calendar.prompt ( "Choose an account" )
                    working = false
                    return
                }
            }
            await calendar.addOrUpdate ( year: year, sourceID: chosenSource, activeData: activeData )
            report = await calendar.inspect ( year: year )
            working = false
        }
    }

    private var calendarFooter: String {
        if report.denied {
            return "Calendar access is off. Open Settings to allow it."
        }
        if !report.present, report.sources.count > 1, sourceID.isEmpty {
            return "Choose the account. The year is then saved into a new calendar there. One year is added at a time."
        }
        return "Calendar needs full access. One year is added at a time. Update replaces a year already saved. Remove takes off the year shown above."
    }

    private var chosenSource: String {
        if !sourceID.isEmpty { return sourceID }
        return report.sources.first?.id ?? ""
    }

    private var yearControl: some View {
        HStack {
            Button {
                year = max ( firstYear, year - 1 )
            } label: {
                Image ( systemName: "chevron.left" )
            }
            .disabled ( year <= firstYear )
            .accessibilityLabel ( "Previous year" )
            Spacer ( )
            Text ( verbatim: String ( year ) )
                .font ( .headline.monospacedDigit ( ) )
            Spacer ( )
            Button {
                year = min ( lastYear, year + 1 )
            } label: {
                Image ( systemName: "chevron.right" )
            }
            .disabled ( year >= lastYear )
            .accessibilityLabel ( "Next year" )
        }
        .buttonStyle ( .plain )
    }
}

enum ReadingSize {
    static let key = "reading-size"
    static let smaller = "smaller"
    static let standard = "standard"
    static let larger = "larger"

    static func font ( for size: String ) -> Font {
        switch size {
        case smaller:
            return .system ( size: 13, design: .serif )
        case larger:
            return .system ( size: 24, design: .serif )
        default:
            return .system ( .body, design: .serif )
        }
    }
}
