//
//  DisplayPropers.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 17/12/2023.
//

import SwiftUI
import UIKit
import OrderedCollections

struct DisplayPropers: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var celeb: Int = 0
    var celebrations: [ CelebrationData ] = [ ]

    @State private var revision = 0
    @State private var token = 0
    @State private var epoch = 0
    @State private var phase = LanguageColumnPhase.ready
    /// True only for the tap that should present Apple's download sheet.
    @State private var sheet = false
    @State private var alsoToken = 0
    @State private var alsoEpoch = 0
    @State private var phaseAlso = LanguageColumnPhase.ready
    @State private var sheetAlso = false
    @State private var machineChoices: [ LanguageChoice ] = [ ]
    @State private var pageScroll = PageScroll ( )

    init ( celebrations: [ CelebrationData ] ) {
        self.celebrations = celebrations
        let initialIndex = celebrations.firstIndex { $0.propers.count > 0 } ?? 0
        _celeb = State ( initialValue: initialIndex )
    }

    private var lang: String {
        PropersLanguageStore.shared.current
    }

    private var also: String? {
        PropersLanguageStore.shared.also
    }

    private var choices: [ LanguageChoice ] {
        LiturgicalLanguage.embeddedChoices + machineChoices
    }

    private var shownLanguages: [ String ] {
        var languages = [ lang ]
        if let also {
            languages.append ( also )
        }
        return languages
    }

    private func languageName ( for language: String ) -> String {
        if let choice = choices.first ( where: { $0.id == language } ) {
            return choice.name
        }
        if LiturgicalLanguage.isEmbedded ( language ) {
            return language
        }
        return ( Locale.current.localizedString ( forIdentifier: language ) ?? language ).localizedCapitalized
    }

    private var menuTitle: String {
        if let also {
            return "\(languageName ( for: lang )) + \(languageName ( for: also ))"
        }
        return languageName ( for: lang )
    }

    /// The card is shown only once a machine translation is actually on the page.
    private var showsMachineLabel: Bool {
        shownLanguages.contains { hasShownTranslation ( $0 ) }
    }

    private var machineLabel: String {
        let names = shownLanguages
            .filter { hasShownTranslation ( $0 ) }
            .map { languageName ( for: $0 ) }
            .reduce ( into: [ String ] ( ) ) { list, name in
                if !list.contains ( name ) { list.append ( name ) }
            }
        guard shownLanguages.count > 1, let first = names.first else {
            return "Machine translation. Not a liturgical translation."
        }
        if names.count == 1 {
            return "\(first) is a machine translation. Not a liturgical translation."
        }
        let leading = names.dropLast ( ).joined ( separator: ", " )
        return "\(leading) and \(names [ names.count - 1 ]) are machine translations. Not a liturgical translation."
    }

    private var sourceCredit: String {
        var lines: [ String ] = [ ]
        for language in shownLanguages where LiturgicalLanguage.isEmbedded ( language ) {
            let line = LiturgicalLanguage.propersCredit ( for: language, name: language )
            if !lines.contains ( line ) {
                lines.append ( line )
            }
        }
        return lines.joined ( separator: "\n" )
    }

    private var activeCeleb: Int {
        let preferred = celebrations.firstIndex { $0.propers.count > 0 } ?? 0
        guard celeb < celebrations.count, celebrations [ celeb ].propers.count > 0 else { return preferred }
        return celeb
    }

    private func englishBody ( _ title: String ) -> String {
        guard activeCeleb < celebrations.count else { return "" }
        return celebrations [ activeCeleb ].GetPropers ( lang: LiturgicalLanguage.english ) [ title ] ?? ""
    }

    private func columnPhase ( _ language: String ) -> LanguageColumnPhase {
        if language == lang { return phase }
        if language == also { return phaseAlso }
        return .ready
    }

    private func statusText ( _ language: String ) -> String {
        let name = languageName ( for: language )
        switch columnPhase ( language ) {
        case .downloading:
            return LanguageStatusCopy.downloading ( name )
        case .missing:
            return LanguageStatusCopy.missing ( name )
        case .ready:
            return LanguageStatusCopy.translating
        }
    }

    /// Every visible language is waiting or missing, so the page is one message rather than English text.
    private var pageBlocked: Bool {
        let phases = shownLanguages.map { columnPhase ( $0 ) }
        return !phases.isEmpty && phases.allSatisfy { $0 != .ready }
    }

    private func hasShownTranslation ( _ language: String ) -> Bool {
        let _ = revision
        guard columnPhase ( language ) == .ready, !LiturgicalLanguage.isEmbedded ( language ) else { return false }
        return shownPropers.keys.contains { title in
            let body = englishBody ( title )
            return !body.isEmpty && TranslationCache.shared.translation ( language: language, source: body ) != nil
        }
    }

    /// The selected language is on the device, and this section is not translated yet.
    private func isLoading ( _ language: String, title: String ) -> Bool {
        let _ = revision
        guard columnPhase ( language ) == .ready, !LiturgicalLanguage.isEmbedded ( language ) else { return false }
        let body = englishBody ( title )
        guard !body.isEmpty else { return false }
        return TranslationCache.shared.translation ( language: language, source: body ) == nil
    }

    private var pageIsLoading: Bool {
        let titles = Array ( shownPropers.keys ).filter { !englishBody ( $0 ).isEmpty }
        guard !titles.isEmpty else { return false }
        guard titles.allSatisfy ( { isLoading ( lang, title: $0 ) } ) else { return false }
        if let also {
            if LiturgicalLanguage.isEmbedded ( also ) { return false }
            return titles.allSatisfy { isLoading ( also, title: $0 ) }
        }
        return true
    }

    private var loadingCaption: String {
        LanguageStatusCopy.translating
    }

    private var translatingScreen: some View {
        VStack ( spacing: 16 ) {
            ProgressView ( )
            Text ( loadingCaption )
                .font ( .subheadline )
                .foregroundStyle ( .secondary )
        }
        .frame ( maxWidth: .infinity, minHeight: 280 )
        .accessibilityLabel ( loadingCaption )
    }

    private var sectionProgress: some View {
        ProgressView ( )
            .frame ( maxWidth: .infinity )
            .padding ( .vertical, 28 )
            .accessibilityLabel ( loadingCaption )
    }

    private var installSignature: String {
        machineChoices.map { "\($0.id):\($0.installed)" }.joined ( separator: "," )
    }

    /// A saved language that is not on the device stays on the retry message. A download in progress is left alone.
    private func noteIfMissing ( ) {
        if phase == .ready, !LiturgicalLanguage.isEmbedded ( lang ),
           let choice = machineChoices.first ( where: { $0.id == lang } ), !choice.installed {
            phase = .missing
        }
        if phaseAlso == .ready, let also, !LiturgicalLanguage.isEmbedded ( also ),
           let choice = machineChoices.first ( where: { $0.id == also } ), !choice.installed {
            phaseAlso = .missing
        }
    }

    private func hostPassages ( language: String, phase: LanguageColumnPhase, sheet: Bool ) -> [ PendingPassage ] {
        if phase == .missing { return [ ] }
        let pending = uncachedPassages ( language: language )
        if sheet || phase == .downloading {
            return pending.isEmpty ? [ PendingPassage ( title: "Download", english: "Amen." ) ] : pending
        }
        return pending
    }

    private func uncachedPassages ( language: String ) -> [ PendingPassage ] {
        guard !LiturgicalLanguage.isEmbedded ( language ), activeCeleb < celebrations.count else { return [ ] }
        let source = celebrations [ activeCeleb ].GetPropers ( lang: LiturgicalLanguage.english )
        return source.compactMap { title, body in
            guard !body.isEmpty, TranslationCache.shared.translation ( language: language, source: body ) == nil else { return nil }
            return PendingPassage ( title: title, english: body )
        }
    }

    private static func present ( language: String, source: OrderedDictionary<String, String> ) -> OrderedDictionary<String, String> {
        guard !LiturgicalLanguage.isEmbedded ( language ) else { return source }
        var shown = source
        for ( title, body ) in source where !body.isEmpty {
            if let hit = TranslationCache.shared.translation ( language: language, source: body ) {
                shown [ title ] = hit
            }
        }
        return shown
    }

    private func propers ( for language: String ) -> OrderedDictionary<String, String> {
        let _ = revision
        guard activeCeleb < celebrations.count else { return [ : ] }
        let source = celebrations [ activeCeleb ].GetPropers ( lang: LiturgicalLanguage.source ( for: language ) )
        return Self.present ( language: language, source: source )
    }

    private var shownPropers: OrderedDictionary<String, String> {
        propers ( for: lang )
    }

    private var alsoPropers: OrderedDictionary<String, String> {
        guard let also else { return [ : ] }
        return propers ( for: also )
    }

    /// Opens Apple's sheet again for a language that did not finish downloading.
    private func retryDownload ( _ language: String ) {
        let installed = machineChoices.first { $0.id == language }?.installed ?? false
        let choice = LanguageChoice ( id: language, name: languageName ( for: language ), installed: installed )
        begin ( choice, second: language != lang )
    }

    /// Saves the tapped language immediately. A tap on a language that is not on the device opens Apple's sheet again, including after a dismiss.
    private func begin ( _ choice: LanguageChoice, second: Bool ) {
        if second {
            guard choice.id != lang else { return }
        }
        let missing = uncachedPassages ( language: choice.id )
        let onDevice = LiturgicalLanguage.isEmbedded ( choice.id ) || choice.installed
        if second {
            PropersLanguageStore.shared.chooseAlso ( choice.id )
            alsoEpoch += 1
            revision += 1
            if onDevice {
                phaseAlso = .ready
                sheetAlso = false
                if !missing.isEmpty { alsoToken += 1 }
            } else {
                phaseAlso = .downloading
                sheetAlso = true
                alsoToken += 1
            }
            return
        }
        PropersLanguageStore.shared.choose ( choice.id )
        epoch += 1
        revision += 1
        if onDevice {
            phase = .ready
            sheet = false
            if !missing.isEmpty { token += 1 }
            return
        }
        phase = .downloading
        sheet = true
        token += 1
    }

    private func markInstalled ( _ language: String ) {
        guard let index = machineChoices.firstIndex ( where: { $0.id == language } ) else { return }
        guard !machineChoices [ index ].installed else { return }
        machineChoices [ index ].installed = true
    }

    private func applyPrimary ( _ language: String, _ translated: [ String: String ], started: Int ) {
        guard started == epoch, language == lang, phase != .missing, !translated.isEmpty else { return }
        phase = .ready
        sheet = false
        markInstalled ( language )
        revision += 1
    }

    private func stopPrimary ( _ language: String, started: Int ) {
        guard started == epoch, language == lang, phase == .downloading else { return }
        sheet = false
        phase = .missing
        revision += 1
    }

    private func failPrimary ( _ language: String, started: Int ) {
        guard started == epoch, language == lang else { return }
        sheet = false
        phase = .missing
        revision += 1
    }

    private func readyPrimary ( _ language: String, started: Int ) {
        guard started == epoch, language == lang else { return }
        sheet = false
        phase = .ready
        revision += 1
    }

    private func dropPrimary ( _ language: String, started: Int ) {
        guard started == epoch, language == lang, phase == .ready else { return }
        phase = .missing
        revision += 1
    }

    private func applyAlso ( _ language: String, _ translated: [ String: String ], started: Int ) {
        guard started == alsoEpoch, language == also, phaseAlso != .missing, !translated.isEmpty else { return }
        phaseAlso = .ready
        sheetAlso = false
        markInstalled ( language )
        revision += 1
    }

    private func stopAlso ( _ language: String, started: Int ) {
        guard started == alsoEpoch, language == also, phaseAlso == .downloading else { return }
        sheetAlso = false
        phaseAlso = .missing
        revision += 1
    }

    private func failAlso ( _ language: String, started: Int ) {
        guard started == alsoEpoch, language == also else { return }
        sheetAlso = false
        phaseAlso = .missing
        revision += 1
    }

    private func readyAlso ( _ language: String, started: Int ) {
        guard started == alsoEpoch, language == also else { return }
        sheetAlso = false
        phaseAlso = .ready
        revision += 1
    }

    private func dropAlso ( _ language: String, started: Int ) {
        guard started == alsoEpoch, language == also, phaseAlso == .ready else { return }
        phaseAlso = .missing
        revision += 1
    }

    private func PickCelebration ( ) -> some View {
        return Picker ( selection: self.$celeb, label: EmptyView ( ) ) {
            ForEach ( Array ( self.celebrations.enumerated ( ) ), id: \.offset ) { index, element in
                if element.propers.count > 0 {
                    Text ( element.title )
                        .tag ( index )
                }
            }
        }
        .onChange ( of: self.celeb ) { _, _ in
            revision += 1
            if phase == .ready && !uncachedPassages ( language: lang ).isEmpty {
                token += 1
            }
            if phaseAlso == .ready, let also, !uncachedPassages ( language: also ).isEmpty {
                alsoToken += 1
            }
        }
        .pickerStyle ( .menu )
        .padding ( .vertical, 8 )
        .frame ( maxWidth: .infinity )
        .background ( .ultraThinMaterial )
        .tint ( .primary )
    }

    @ViewBuilder
    private func languageChoices ( second: Bool ) -> some View {
        let selected = second ? also : lang
        ForEach ( LiturgicalLanguage.embeddedChoices.filter { !second || $0.id != lang } ) { choice in
            Button {
                begin ( choice, second: second )
            } label: {
                languageRow ( choice, selected: selected )
            }
        }
        if !machineChoices.isEmpty {
            Menu {
                ForEach ( machineChoices.filter { !second || $0.id != lang } ) { choice in
                    Button {
                        begin ( choice, second: second )
                    } label: {
                        languageRow ( choice, selected: selected )
                    }
                }
            } label: {
                if machineChoices.contains ( where: { $0.id == selected } ) {
                    Label ( "Other languages", systemImage: "checkmark" )
                } else {
                    Text ( "Other languages" )
                }
            }
        }
    }

    @ViewBuilder
    private func languageTitle ( _ choice: LanguageChoice, selected: String? ) -> some View {
        // A Label checkmark is a selected menu row, and iOS does not call its action again.
        if choice.id == selected {
            Text ( "\(choice.name) ✓" )
        } else {
            Text ( choice.name )
        }
    }

    @ViewBuilder
    private func languageRow ( _ choice: LanguageChoice, selected: String? ) -> some View {
        if !LiturgicalLanguage.isEmbedded ( choice.id ) && !choice.installed {
            VStack ( alignment: .leading, spacing: 2 ) {
                languageTitle ( choice, selected: selected )
                Text ( "Download" )
                    .font ( .caption )
                    .foregroundStyle ( .secondary )
            }
        } else {
            languageTitle ( choice, selected: selected )
        }
    }

    private func Toolbar ( scroll: ScrollViewProxy ) -> some View {
        return HStack {
            Menu {
                ForEach ( Array ( shownPropers.keys ), id: \.self ) { title in
                    Button {
                        pageScroll.jump ( scroll, to: title )
                    } label: {
                        Text ( title )
                    }
                }
            } label: {
                Label ( "Go To", systemImage: "arrow.up.arrow.down" )
            }
            Menu {
                Section ( "Language" ) {
                    languageChoices ( second: false )
                }
                Section ( "Second language" ) {
                    Button {
                        sheetAlso = false
                        phaseAlso = .ready
                        PropersLanguageStore.shared.chooseAlso ( nil )
                        alsoEpoch += 1
                        revision += 1
                    } label: {
                        if also == nil {
                            Label ( "Off", systemImage: "checkmark" )
                        } else {
                            Text ( "Off" )
                        }
                    }
                    languageChoices ( second: true )
                }
            } label: {
                Text ( menuTitle )
                    .font ( .subheadline.weight ( .semibold ) )
                    .lineLimit ( 1 )
                    .minimumScaleFactor ( 0.7 )
            }
            .accessibilityLabel ( "Propers language, \(menuTitle). Opens the language list." )
        }
    }

    @ViewBuilder
    private var creditHeader: some View {
        if showsMachineLabel || !sourceCredit.isEmpty {
            VStack ( alignment: .leading, spacing: 12 ) {
                if showsMachineLabel {
                    VStack ( alignment: .leading, spacing: 6 ) {
                        Text ( machineLabel )
                            .font ( .subheadline.weight ( .semibold ) )
                        Text ( "From the English of the Divinum Officium propers." )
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
                if !sourceCredit.isEmpty {
                    Text ( sourceCredit )
                        .font ( .caption )
                        .foregroundStyle ( .secondary )
                        .multilineTextAlignment ( .leading )
                        .frame ( maxWidth: .infinity, alignment: .leading )
                        .padding ( .horizontal, 32 )
                }
            }
        }
    }

    @ViewBuilder
    private func textColumn ( _ name: String, _ language: String, _ title: String, _ text: String ) -> some View {
        VStack ( alignment: .leading, spacing: 4 ) {
            Text ( name )
                .font ( .caption.weight ( .semibold ) )
                .foregroundStyle ( .secondary )
                .padding ( .horizontal, 16 )
            if columnPhase ( language ) == .downloading {
                LanguageStatusMessage ( text: statusText ( language ), showsProgress: true )
            } else if columnPhase ( language ) == .missing {
                LanguageStatusMessage ( text: statusText ( language ), retry: { retryDownload ( language ) } )
            } else if isLoading ( language, title: title ) {
                sectionProgress
            } else {
                RenderMarkdown ( text: text )
            }
        }
        .frame ( maxWidth: .infinity, alignment: .leading )
    }

    @ViewBuilder
    private func texts ( for title: String ) -> some View {
        let primary = shownPropers [ title ] ?? ""
        if let also, alsoPropers [ title ] != nil {
            let secondary = alsoPropers [ title ] ?? ""
            if sizeClass == .regular {
                HStack ( alignment: .top, spacing: 8 ) {
                    textColumn ( languageName ( for: lang ), lang, title, primary )
                    textColumn ( languageName ( for: also ), also, title, secondary )
                }
            } else {
                VStack ( alignment: .leading, spacing: 12 ) {
                    textColumn ( languageName ( for: lang ), lang, title, primary )
                    textColumn ( languageName ( for: also ), also, title, secondary )
                }
            }
        } else if isLoading ( lang, title: title ) {
            sectionProgress
        } else {
            RenderMarkdown ( text: primary )
        }
    }

    var body: some View {
        ScrollViewReader { proxy in
            ZStack ( alignment: .bottom ) {
                ScrollView ( .vertical, showsIndicators: false ) {
                    VStack ( spacing: 20 ) {
                        creditHeader
                        if pageBlocked {
                            ForEach ( shownLanguages, id: \.self ) { language in
                                LanguageStatusMessage (
                                    text: statusText ( language ),
                                    showsProgress: columnPhase ( language ) == .downloading,
                                    retry: columnPhase ( language ) == .missing ? { retryDownload ( language ) } : nil
                                )
                            }
                        } else if pageIsLoading {
                            translatingScreen
                        } else {
                        ForEach ( Array ( shownPropers.keys ), id: \.self ) { title in
                            VStack ( alignment: .leading, spacing: 8 ) {
                                Text ( title.uppercased ( ) )
                                    .font ( .system ( size: 13, weight: .bold, design: .serif ) )
                                    .foregroundStyle ( Color ( red: 0.65, green: 0.08, blue: 0.08 ) )
                                    .tracking ( 1.2 )
                                    .padding ( .top, 14 )
                                    .padding ( .horizontal, 16 )

                                Divider ( )
                                    .background ( Color ( red: 0.65, green: 0.08, blue: 0.08 ).opacity ( 0.15 ) )
                                    .padding ( .horizontal, 16 )

                                texts ( for: title )
                                    .padding ( .bottom, 14 )
                            }
                            .frame ( maxWidth: .infinity, alignment: .leading )
                            .background ( Color ( .secondarySystemBackground ) )
                            .clipShape ( RoundedRectangle ( cornerRadius: 16 ) )
                            .padding ( .horizontal, 16 )
                            .id ( title )
                        }
                        }
                    }
                    .padding ( .top, 16 )
                    .padding ( .bottom, celebrations.count > 1 ? 80 : 40 )
                    .background ( PageScrollFinder ( page: pageScroll ) )
                }
                .multilineTextAlignment ( .leading )
                .toolbar {
                    ToolbarItem ( placement: .automatic ) {
                        Toolbar ( scroll: proxy )
                    }
                }

                if celebrations.count > 1 {
                    PickCelebration ( )
                }
            }
        }
        .navigationBarTitleDisplayMode ( .inline )
        .background {
            ZStack {
                MachineLanguageHost (
                    choices: $machineChoices,
                    language: lang,
                    token: token,
                    epoch: epoch,
                    passages: hostPassages ( language: lang, phase: phase, sheet: sheet ),
                    promptsDownload: sheet,
                    watchesDownload: phase == .downloading && !sheet,
                    apply: applyPrimary,
                    fail: failPrimary,
                    unavailable: dropPrimary,
                    stopped: stopPrimary,
                    onInstalled: readyPrimary
                )
                MachineLanguageHost (
                    choices: $machineChoices,
                    language: also ?? LiturgicalLanguage.english,
                    token: alsoToken,
                    epoch: alsoEpoch,
                    passages: also.map { hostPassages ( language: $0, phase: phaseAlso, sheet: sheetAlso ) } ?? [ ],
                    promptsDownload: sheetAlso,
                    watchesDownload: phaseAlso == .downloading && !sheetAlso,
                    loadsChoices: false,
                    apply: applyAlso,
                    fail: failAlso,
                    unavailable: dropAlso,
                    stopped: stopAlso,
                    onInstalled: readyAlso
                )
            }
        }
        .onChange ( of: celebrations ) { _, newValue in
            celeb = newValue.firstIndex { $0.propers.count > 0 } ?? 0
            revision += 1
            if phase == .ready { token += 1 }
            if phaseAlso == .ready { alsoToken += 1 }
        }
        .onChange ( of: installSignature ) { _, _ in
            noteIfMissing ( )
        }
    }
}

/// Holds the scroll view of the page that is on screen, so a Go To jump can stop a coasting scroll first.
final class PageScroll {
    weak var view: UIScrollView?

    /// SwiftUI ignores scrollTo while the page is still moving. Stop that movement, then jump.
    func jump ( _ proxy: ScrollViewProxy, to id: String, anchor: UnitPoint = .top, animated: Bool = false ) {
        stopMoving ( )
        // The menu is still closing on the first turn, and a coasting page can swallow that jump.
        for delay in [ 0.0, 0.05, 0.16 ] {
            DispatchQueue.main.asyncAfter ( deadline: .now ( ) + delay ) {
                self.stopMoving ( )
                self.scroll ( proxy, to: id, anchor: anchor, animated: animated && delay == 0 )
            }
        }
    }

    private func scroll ( _ proxy: ScrollViewProxy, to id: String, anchor: UnitPoint, animated: Bool ) {
        if animated {
            withAnimation {
                proxy.scrollTo ( id, anchor: anchor )
            }
        } else {
            var transaction = Transaction ( )
            transaction.disablesAnimations = true
            withTransaction ( transaction ) {
                proxy.scrollTo ( id, anchor: anchor )
            }
        }
    }

    private func stopMoving ( ) {
        if let view {
            Self.halt ( view )
        }
        if let root = view?.window ?? view {
            Self.haltMoving ( in: root )
        }
    }

    private static func halt ( _ scroll: UIScrollView ) {
        scroll.setContentOffset ( scroll.contentOffset, animated: false )
    }

    private static func haltMoving ( in view: UIView ) {
        if let scroll = view as? UIScrollView, scroll.isTracking || scroll.isDragging || scroll.isDecelerating {
            halt ( scroll )
        }
        for child in view.subviews {
            haltMoving ( in: child )
        }
    }
}

struct PageScrollFinder: UIViewRepresentable {
    let page: PageScroll

    func makeUIView ( context: Context ) -> UIView {
        let view = UIView ( frame: .zero )
        view.isUserInteractionEnabled = false
        view.backgroundColor = .clear
        return view
    }

    func updateUIView ( _ uiView: UIView, context: Context ) {
        DispatchQueue.main.async {
            self.page.view = Self.scrollView ( from: uiView ) ?? Self.frontScroll ( in: uiView.window )
        }
    }

    private static func scrollView ( from view: UIView ) -> UIScrollView? {
        var current: UIView? = view
        while let node = current {
            if let scroll = node as? UIScrollView { return scroll }
            current = node.superview
        }
        return nil
    }

    /// The ordo list stays mounted under propers, so the first scroll view in the window is often the wrong one.
    private static func frontScroll ( in window: UIWindow? ) -> UIScrollView? {
        guard let window else { return nil }
        var found: [ UIScrollView ] = [ ]
        collect ( window, into: &found )
        return found.last { scroll in
            guard scroll.bounds.height > 200, !scroll.isHidden, scroll.alpha > 0.01, scroll.window != nil else { return false }
            let point = scroll.convert ( CGPoint ( x: scroll.bounds.midX, y: scroll.bounds.midY ), to: window )
            guard let hit = window.hitTest ( point, with: nil ) else { return false }
            return hit === scroll || hit.isDescendant ( of: scroll )
        }
    }

    private static func collect ( _ view: UIView, into found: inout [ UIScrollView ] ) {
        if let scroll = view as? UIScrollView { found.append ( scroll ) }
        for child in view.subviews {
            collect ( child, into: &found )
        }
    }
}
