//
//  Prayers.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 02/06/2023.
//

import SwiftUI

struct Prayer: View {
    @Environment(ActiveData.self) var activeData
    @State private var lang: String = UserDefaults.standard.string ( forKey: "prayers-lang" ) ?? "English"
    @State private var machineChoices: [ LanguageChoice ] = [ ]
    @State private var phase = LanguageColumnPhase.ready
    /// True only for the tap that should present Apple's download sheet.
    @State private var sheet = false
    @State private var session = 0
    @State private var namesRevision = 0

    private var choices: [ LanguageChoice ] {
        LiturgicalLanguage.embeddedChoices + machineChoices
    }

    private var languageName: String {
        if let choice = choices.first ( where: { $0.id == lang } ) {
            return choice.name
        }
        if LiturgicalLanguage.isEmbedded ( lang ) {
            return lang
        }
        return ( Locale.current.localizedString ( forIdentifier: lang ) ?? lang ).localizedCapitalized
    }

    private var listLanguage: String {
        LiturgicalLanguage.source ( for: lang )
    }

    func ChangeLanguage ( latinMissing: Bool = false, onMissingLatin: ( ( ) -> Void )? = nil ) -> some View {
        Menu {
            ForEach ( LiturgicalLanguage.embeddedChoices ) { choice in
                Button {
                    let missing = latinMissing && choice.id == LiturgicalLanguage.latin
                    select ( choice )
                    if missing {
                        onMissingLatin? ( )
                    }
                } label: {
                    languageRow ( choice, note: latinMissing && choice.id == LiturgicalLanguage.latin ? "No text for this prayer" : nil )
                }
            }
            if !machineChoices.isEmpty {
                Menu {
                    ForEach ( machineChoices ) { choice in
                        Button {
                            select ( choice )
                        } label: {
                            languageRow ( choice )
                        }
                    }
                } label: {
                    if machineChoices.contains ( where: { $0.id == lang } ) {
                        Label ( "Other languages", systemImage: "checkmark" )
                    } else {
                        Text ( "Other languages" )
                    }
                }
            }
        } label: {
            Text ( languageName )
                .font ( .subheadline.weight ( .semibold ) )
                .lineLimit ( 1 )
                .minimumScaleFactor ( 0.7 )
        }
        .disabled ( self.activeData.loading )
        .accessibilityLabel ( "Prayer language, \(languageName). Opens the language list." )
    }

    @ViewBuilder
    private func languageTitle ( _ choice: LanguageChoice ) -> some View {
        // A Label checkmark is a selected menu row, and iOS does not call its action again.
        if choice.id == lang {
            Text ( "\(choice.name) ✓" )
        } else {
            Text ( choice.name )
        }
    }

    @ViewBuilder
    private func languageRow ( _ choice: LanguageChoice, note: String? = nil ) -> some View {
        if let note {
            VStack ( alignment: .leading, spacing: 2 ) {
                languageTitle ( choice )
                Text ( note )
                    .font ( .caption )
                    .foregroundStyle ( .secondary )
            }
        } else if !LiturgicalLanguage.isEmbedded ( choice.id ) && !choice.installed {
            VStack ( alignment: .leading, spacing: 2 ) {
                languageTitle ( choice )
                Text ( "Download" )
                    .font ( .caption )
                    .foregroundStyle ( .secondary )
            }
        } else {
            languageTitle ( choice )
        }
    }

    private func hasLatinText ( _ prayers: PrayerLanguageData, _ route: PrayerRoute ) -> Bool {
        !prayers.GetPrayer ( lang: LiturgicalLanguage.latin, category: route.category, name: route.name ).isEmpty
    }

    /// Opens Apple's sheet again for the language that did not finish downloading.
    private func retryDownload ( ) {
        let installed = machineChoices.first { $0.id == lang }?.installed ?? false
        select ( LanguageChoice ( id: lang, name: languageName, installed: installed ) )
    }

    /// Apple's sheet opens only from a tap on a language that is not on the device. The same language can be tapped again after a dismiss.
    private func select ( _ choice: LanguageChoice ) {
        let same = choice.id == lang
        let onDevice = LiturgicalLanguage.isEmbedded ( choice.id ) || choice.installed
        if !same {
            store ( choice.id )
        } else {
            session += 1
        }
        if onDevice {
            phase = .ready
            sheet = false
            return
        }
        phase = .downloading
        sheet = true
    }

    private func store ( _ language: String ) {
        lang = language
        UserDefaults.standard.set ( language, forKey: "prayers-lang" )
        session += 1
    }

    /// Category and prayer names. English is used only when this language is not being translated.
    private func label ( _ english: String ) -> String {
        let _ = namesRevision
        guard !LiturgicalLanguage.isEmbedded ( lang ), !english.isEmpty else { return english }
        return TranslationCache.shared.translation ( language: lang, source: english ) ?? english
    }

    private func englishLabels ( _ prayers: PrayerLanguageData ) -> [ String ] {
        var labels: [ String ] = [ ]
        for category in prayers.GetCategories ( lang: LiturgicalLanguage.english ) {
            labels.append ( category )
            labels.append ( contentsOf: prayers.GetPrayerNames ( lang: LiturgicalLanguage.english, cat: category ) )
        }
        return labels
    }

    /// True while the selected language is on the device and its names are not translated yet.
    private var namesAreLoading: Bool {
        let _ = namesRevision
        guard phase == .ready, !LiturgicalLanguage.isEmbedded ( lang ), let prayers = activeData.prayers else { return false }
        return englishLabels ( prayers ).contains { text in
            !text.isEmpty && TranslationCache.shared.translation ( language: lang, source: text ) == nil
        }
    }

    private var namePassages: [ PendingPassage ] {
        guard phase == .ready, !LiturgicalLanguage.isEmbedded ( lang ), let prayers = activeData.prayers else { return [ ] }
        var seen: Set<String> = [ ]
        var passages: [ PendingPassage ] = [ ]
        func add ( _ text: String ) {
            guard !text.isEmpty, seen.insert ( text ).inserted else { return }
            guard TranslationCache.shared.translation ( language: lang, source: text ) == nil else { return }
            passages.append ( PendingPassage ( title: text, english: text ) )
        }
        for category in prayers.GetCategories ( lang: LiturgicalLanguage.english ) {
            add ( category )
            for name in prayers.GetPrayerNames ( lang: LiturgicalLanguage.english, cat: category ) {
                add ( name )
            }
        }
        return passages
    }

    private var installSignature: String {
        machineChoices.map { "\($0.id):\($0.installed)" }.joined ( separator: "," )
    }

    /// A saved language that is not on the device stays on the retry message. A download in progress is left alone.
    private func noteIfMissing ( ) {
        guard phase == .ready, !LiturgicalLanguage.isEmbedded ( lang ) else { return }
        guard let choice = machineChoices.first ( where: { $0.id == lang } ), !choice.installed else { return }
        phase = .missing
    }

    private var hostPassages: [ PendingPassage ] {
        if phase == .missing { return [ ] }
        if sheet || phase == .downloading {
            return [ PendingPassage ( title: "Download", english: "Amen." ) ]
        }
        return namePassages
    }

    var body: some View {
        NavigationStack {
            if let prayers = activeData.prayers {
                ZStack {
                    if phase == .downloading {
                        LanguageStatusMessage ( text: LanguageStatusCopy.downloading ( languageName ), showsProgress: true )
                    } else if phase == .missing {
                        LanguageStatusMessage ( text: LanguageStatusCopy.missing ( languageName ), retry: retryDownload )
                    } else if namesAreLoading {
                        LanguageStatusMessage ( text: LanguageStatusCopy.translating, showsProgress: true )
                    } else {
                        List {
                            ForEach ( prayers.GetCategories ( lang: listLanguage ), id: \.self ) { category in
                                Section {
                                    ForEach ( prayers.GetPrayerNames ( lang: listLanguage, cat: category ), id: \.self ) { name in
                                        NavigationLink ( value: PrayerRoute ( category: category, name: name ) ) {
                                            Text ( label ( name ) )
                                        }
                                    }
                                } header: {
                                    Text ( label ( category ) )
                                }
                            }
                        }
                        .id ( "\(lang)|\(namesRevision)" )
                    }
                }
                .navigationDestination ( for: PrayerRoute.self ) { route in
                    PrayerPassageScreen (
                        latinMissing: !hasLatinText ( prayers, route ),
                        name: label ( route.name ),
                        text: prayers.GetPrayer ( lang: listLanguage, category: route.category, name: route.name ),
                        language: lang
                    ) { missing, leave in
                        ChangeLanguage ( latinMissing: missing, onMissingLatin: leave )
                    }
                    .id ( "\(lang)|\(namesRevision)" )
                }
                .background {
                MachineLanguageHost (
                    choices: $machineChoices,
                    language: lang,
                    token: session,
                    epoch: session,
                    passages: hostPassages,
                    promptsDownload: sheet,
                    watchesDownload: phase == .downloading && !sheet,
                    apply: { language, translated, started in
                        guard language == lang, started == session, phase != .missing else { return }
                        if let index = machineChoices.firstIndex ( where: { $0.id == language } ) {
                            machineChoices [ index ].installed = true
                        }
                        phase = .ready
                        sheet = false
                        if !translated.isEmpty {
                            namesRevision += 1
                        }
                    },
                    fail: { language, started in
                        guard language == lang, started == session else { return }
                        sheet = false
                        phase = .missing
                    },
                    unavailable: { language, started in
                        guard language == lang, started == session, phase == .ready else { return }
                        phase = .missing
                    },
                    stopped: { language, started in
                        guard language == lang, started == session, phase == .downloading else { return }
                        sheet = false
                        phase = .missing
                    },
                    onInstalled: { language, started in
                        guard language == lang, started == session else { return }
                        sheet = false
                        phase = .ready
                    }
                )
            }
            .onChange ( of: installSignature ) { _, _ in
                noteIfMissing ( )
            }
            .toolbar {
                ToolbarItem ( placement: .automatic ) {
                    ChangeLanguage ( )
                }
            }
            .navigationBarTitleDisplayMode ( .inline )
            }
        }
    }
}

private struct PrayerRoute: Hashable {
    let category: String
    let name: String
}

private struct PrayerPassageScreen<Menu: View>: View {
    @Environment(\.dismiss) private var dismiss
    let latinMissing: Bool
    let name: String
    let text: String
    let language: String
    let menu: ( Bool, @escaping ( ) -> Void ) -> Menu

    var body: some View {
        PrayerPassage (
            name: name,
            text: text,
            language: language,
            onUnavailable: { }
        )
        .toolbar {
            ToolbarItem ( placement: .automatic ) {
                menu ( latinMissing ) { dismiss ( ) }
            }
        }
        .onAppear {
            guard latinMissing, language == LiturgicalLanguage.latin else { return }
            dismiss ( )
        }
    }
}

private struct PrayerPassage: View {
    let name: String
    let text: String
    let language: String
    let onUnavailable: ( ) -> Void

    @State private var shown: String
    @State private var translating: Bool
    @State private var missing = false
    @State private var token: Int

    init ( name: String, text: String, language: String, onUnavailable: @escaping ( ) -> Void ) {
        self.name = name
        self.text = text
        self.language = language
        self.onUnavailable = onUnavailable
        let loaded = Self.presentation ( language: language, text: text, token: 0 )
        _shown = State ( initialValue: loaded.shown )
        _translating = State ( initialValue: loaded.translating )
        _token = State ( initialValue: loaded.token )
    }

    /// The open prayer follows a language change made on the list or on this page.
    private func reload ( language: String, text: String ) {
        let loaded = Self.presentation ( language: language, text: text, token: token )
        shown = loaded.shown
        translating = loaded.translating
        missing = false
        token = loaded.token
    }

    private static func presentation ( language: String, text: String, token: Int ) -> ( shown: String, translating: Bool, token: Int ) {
        if LiturgicalLanguage.isEmbedded ( language ) {
            return ( text, false, 0 )
        }
        if let hit = TranslationCache.shared.translation ( language: language, source: text ) {
            return ( hit, false, 0 )
        }
        return ( text, true, token + 1 )
    }

    private var creditLine: String? {
        LiturgicalLanguage.prayerCredit ( for: language, name: language )
    }

    private var languageName: String {
        ( Locale.current.localizedString ( forIdentifier: language ) ?? language ).localizedCapitalized
    }

    /// Kept while the English is on screen, so a pack that finishes after the sheet was dismissed can still be translated.
    private var passageToTranslate: [ PendingPassage ] {
        guard !LiturgicalLanguage.isEmbedded ( language ), !text.isEmpty else { return [ ] }
        guard TranslationCache.shared.translation ( language: language, source: text ) == nil else { return [ ] }
        return [ PendingPassage ( title: name, english: text ) ]
    }

    var body: some View {
        ScrollView ( .vertical, showsIndicators: false ) {
            VStack ( alignment: .leading, spacing: 20 ) {
                if let creditLine, !translating, !missing {
                    VStack ( alignment: .leading, spacing: 6 ) {
                        Text ( "Machine translation. Not a liturgical translation." )
                            .font ( .subheadline.weight ( .semibold ) )
                        Text ( creditLine )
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
                }
                VStack ( alignment: .leading, spacing: 8 ) {
                    Text ( name.uppercased ( ) )
                        .font ( .system ( size: 13, weight: .bold, design: .serif ) )
                        .foregroundStyle ( Color ( red: 0.65, green: 0.08, blue: 0.08 ) )
                        .tracking ( 1.2 )
                        .multilineTextAlignment ( .leading )
                        .frame ( maxWidth: .infinity, alignment: .leading )
                        .padding ( .top, 14 )
                        .padding ( .horizontal, 16 )
                    Divider ( )
                        .background ( Color ( red: 0.65, green: 0.08, blue: 0.08 ).opacity ( 0.15 ) )
                        .padding ( .horizontal, 16 )
                    if missing {
                        LanguageStatusMessage ( text: LanguageStatusCopy.missing ( languageName ) ) {
                            missing = false
                            translating = true
                            token += 1
                        }
                    } else if translating {
                        LanguageStatusMessage ( text: LanguageStatusCopy.translating, showsProgress: true )
                    } else {
                        RenderMarkdown ( text: shown )
                    }
                }
                .padding ( .bottom, 14 )
                .frame ( maxWidth: .infinity, alignment: .leading )
                .background ( Color ( .secondarySystemBackground ) )
                .clipShape ( RoundedRectangle ( cornerRadius: 16 ) )
                .padding ( .horizontal, 16 )
            }
            .padding ( .top, 16 )
            .padding ( .bottom, 40 )
        }
        .frame ( maxWidth: .infinity, maxHeight: .infinity, alignment: .top )
        .navigationTitle ( "" )
        .navigationBarTitleDisplayMode ( .inline )
        .onChange ( of: language ) { _, newLanguage in
            reload ( language: newLanguage, text: text )
        }
        .onChange ( of: text ) { _, newText in
            reload ( language: language, text: newText )
        }
        .background {
            MachineLanguageHost (
                choices: .constant ( [ ] ),
                language: language,
                token: token,
                epoch: 0,
                passages: passageToTranslate,
                loadsChoices: false,
                apply: { appliedLanguage, translated, _ in
                    guard appliedLanguage == language else { return }
                    translating = false
                    if let value = translated [ name ], !value.isEmpty {
                        shown = value
                    }
                },
                fail: { appliedLanguage, _ in
                    guard appliedLanguage == language else { return }
                    translating = false
                    missing = true
                },
                unavailable: { appliedLanguage, _ in
                    guard appliedLanguage == language else { return }
                    translating = false
                    missing = true
                    onUnavailable ( )
                },
                onInstalled: { _, _ in
                    missing = false
                    translating = true
                }
            )
        }
    }
}
