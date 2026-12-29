//
//  MachineTranslation.swift
//  ordo-1962
//
//  On-device translations of the English propers and prayers.
//  Results are cached on this device. They are not written into the year files.
//

import CryptoKit
import Foundation
import SwiftUI
import Translation

/// What one language column is doing. The page shows this, and nothing else changes the text.
enum LanguageColumnPhase: Equatable {
    case ready
    case downloading
    case missing
}

enum LanguageStatusCopy {
    static let translating = "Translating on this device."

    static func downloading ( _ name: String ) -> String {
        "Downloading \(name)."
    }

    static func missing ( _ name: String ) -> String {
        "\(name) did not download."
    }
}

struct LanguageStatusMessage: View {
    let text: String
    var showsProgress: Bool = false
    var retry: ( ( ) -> Void )? = nil

    var body: some View {
        VStack ( spacing: 16 ) {
            if showsProgress {
                ProgressView ( )
            }
            Text ( text )
                .font ( .subheadline )
                .foregroundStyle ( .secondary )
                .multilineTextAlignment ( .center )
            if let retry {
                Button ( "Retry", action: retry )
                    .buttonStyle ( .bordered )
            }
        }
        .frame ( maxWidth: .infinity, minHeight: 280 )
        .padding ( .horizontal, 24 )
    }
}

struct PendingPassage: Identifiable, Equatable {
    var id: String { title }
    let title: String
    let english: String
}

enum CitationShield {
    /// A scripture reference, such as `Ps 8:2` or `Jn 15:26,27`. An italic heading is not one of these.
    static func isCitation ( _ inner: String ) -> Bool {
        let text = inner.trimmingCharacters ( in: .whitespacesAndNewlines )
        guard !text.isEmpty, text.count <= 80 else { return false }
        guard text.range ( of: #"\d+\s*[:,.\-]{1,2}\s*\d+"#, options: .regularExpression ) != nil else { return false }
        let words = text.split { $0.isWhitespace }
        guard words.count <= 12 else { return false }
        return text.range ( of: #"(?i)^(?:cf\.?\s*)?(?:[1-3]\s+)?[A-Za-z]"#, options: .regularExpression ) != nil
    }

    static func protect ( _ text: String ) -> ( String, [ String ] ) {
        var refs: [ String ] = [ ]
        var kept: [ String ] = [ ]
        var result = text
        for pattern in [ "\\*\\*[^*\\n]+\\*\\*", "\\*[^*\\n]+\\*" ] {
            guard let regex = try? NSRegularExpression ( pattern: pattern ) else { continue }
            while true {
                let length = ( result as NSString ).length
                guard let match = regex.firstMatch ( in: result, range: NSRange ( location: 0, length: length ) ) else { break }
                let raw = ( result as NSString ).substring ( with: match.range )
                let inner = raw.hasPrefix ( "**" ) ? String ( raw.dropFirst ( 2 ).dropLast ( 2 ) ) : String ( raw.dropFirst ( ).dropLast ( ) )
                if isCitation ( inner ) {
                    let token = "[[\(refs.count)]]"
                    refs.append ( raw )
                    result = ( result as NSString ).replacingCharacters ( in: match.range, with: token )
                } else {
                    let token = "⟦\(kept.count)⟧"
                    kept.append ( raw )
                    result = ( result as NSString ).replacingCharacters ( in: match.range, with: token )
                }
            }
        }
        for ( index, raw ) in kept.enumerated ( ) {
            result = result.replacingOccurrences ( of: "⟦\(index)⟧", with: raw )
        }
        return ( result, refs )
    }

    /// The words to translate, and the italic or bold marks to put back when the whole line is one heading or one spoken line.
    static func forTranslation ( _ protected: String ) -> ( String, String? ) {
        let trimmed = protected.trimmingCharacters ( in: .whitespacesAndNewlines )
        if let ( inner, wrapper ) = wholeEmphasis ( trimmed ) {
            return ( inner, wrapper )
        }
        return ( trimmed.replacingOccurrences ( of: "*", with: "" ), nil )
    }

    static func apply ( _ text: String, wrapper: String? ) -> String {
        guard let wrapper, !text.isEmpty else { return text }
        if text.hasPrefix ( wrapper ), text.hasSuffix ( wrapper ), text.count > wrapper.count * 2 {
            return text
        }
        return wrapper + text + wrapper
    }

    private static func wholeEmphasis ( _ text: String ) -> ( String, String )? {
        if text.hasPrefix ( "**" ), text.hasSuffix ( "**" ), text.count > 4 {
            let inner = String ( text.dropFirst ( 2 ).dropLast ( 2 ) )
            if !inner.contains ( "**" ) {
                return ( inner, "**" )
            }
        }
        if text.hasPrefix ( "*" ), text.hasSuffix ( "*" ), text.count > 2 {
            let inner = String ( text.dropFirst ( ).dropLast ( ) )
            if !inner.contains ( "*" ) {
                return ( inner, "*" )
            }
        }
        return nil
    }

    static func restore ( _ text: String, refs: [ String ] ) -> String {
        var text = text
        for ( index, ref ) in refs.enumerated ( ) {
            let exact = "[[\(index)]]"
            if text.contains ( exact ) {
                text = text.replacingOccurrences ( of: exact, with: ref )
                continue
            }
            let pattern = "\\[\\[\\s*\(index)\\s*\\]\\]"
            guard let regex = try? NSRegularExpression ( pattern: pattern ) else { continue }
            let matches = regex.matches ( in: text, range: NSRange ( location: 0, length: ( text as NSString ).length ) )
            for match in matches.reversed ( ) {
                text = ( text as NSString ).replacingCharacters ( in: match.range, with: ref )
            }
        }
        return text
    }

    /// A scripture reference on its own line should stay as written. The translator otherwise pulls it into the verse.
    static func shouldTranslate ( _ line: String ) -> Bool {
        let ( protected, _ ) = protect ( line )
        let stripped = protected.replacingOccurrences ( of: "\\[\\[\\d+\\]\\]", with: "", options: .regularExpression )
        return stripped.rangeOfCharacter ( from: .letters ) != nil
    }
}

final class TranslationCache: @unchecked Sendable {
    static let shared = TranslationCache ( )

    private let lock = NSLock ( )
    private var tables: [ String: [ String: String ] ] = [ : ]
    private var loaded: Set<String> = [ ]

    func translation ( language: String, source: String ) -> String? {
        lock.lock ( )
        defer { lock.unlock ( ) }
        load ( language )
        return tables [ language ]? [ key ( source ) ]
    }

    /// True when this language has been translated before. A cold start often reports that language as missing before the system has registered the download.
    func contains ( _ language: String ) -> Bool {
        lock.lock ( )
        defer { lock.unlock ( ) }
        load ( language )
        return tables [ language ]?.isEmpty == false
    }

    func savedLanguages ( ) -> [ String ] {
        let files = ( try? FileManager.default.contentsOfDirectory ( at: directory ( ), includingPropertiesForKeys: nil ) ) ?? [ ]
        return files
            .filter { $0.pathExtension == "json" }
            .map { $0.deletingPathExtension ( ).lastPathComponent }
            .sorted ( )
    }

    func remove ( language: String ) {
        lock.lock ( )
        tables [ language ] = nil
        loaded.remove ( language )
        lock.unlock ( )
        try? FileManager.default.removeItem ( at: file ( for: language ) )
    }

    func removeAll ( ) {
        lock.lock ( )
        tables = [ : ]
        loaded = [ ]
        lock.unlock ( )
        try? FileManager.default.removeItem ( at: directory ( ) )
    }

    func store ( language: String, source: String, translation: String ) {
        lock.lock ( )
        load ( language )
        var table = tables [ language ] ?? [ : ]
        table [ key ( source ) ] = translation
        tables [ language ] = table
        lock.unlock ( )
        persist ( language: language, table: table )
    }

    private func key ( _ text: String ) -> String {
        let marked = Data ( ( "lines-v2\n" + text ).utf8 )
        return SHA256.hash ( data: marked ).map { String ( format: "%02x", $0 ) }.joined ( )
    }

    private func directory ( ) -> URL {
        let base = FileManager.default.urls ( for: .applicationSupportDirectory, in: .userDomainMask ) [ 0 ]
            .appendingPathComponent ( "proper-translations", isDirectory: true )
        try? FileManager.default.createDirectory ( at: base, withIntermediateDirectories: true )
        return base
    }

    private func file ( for language: String ) -> URL {
        let safe = language.map { $0.isLetter || $0.isNumber || $0 == "-" ? $0 : "-" }
        return directory ( ).appendingPathComponent ( String ( safe ) + ".json" )
    }

    private func load ( _ language: String ) {
        guard !loaded.contains ( language ) else { return }
        loaded.insert ( language )
        guard let data = try? Data ( contentsOf: file ( for: language ) ),
              let table = try? JSONDecoder ( ).decode ( [ String: String ].self, from: data ) else { return }
        tables [ language ] = table
    }

    private func persist ( language: String, table: [ String: String ] ) {
        guard let data = try? JSONEncoder ( ).encode ( table ) else { return }
        try? data.write ( to: file ( for: language ), options: .atomic )
    }
}

struct MachineLanguageHost: View {
    @Binding var choices: [ LanguageChoice ]
    let language: String
    let token: Int
    let epoch: Int
    let passages: [ PendingPassage ]
    var promptsDownload: Bool = false
    /// The user already asked for this language, and the download is still expected.
    var watchesDownload: Bool = false
    var loadsChoices: Bool = true
    let apply: ( String, [ String: String ], Int ) -> Void
    let fail: ( String, Int ) -> Void
    var unavailable: ( String, Int ) -> Void = { _, _ in }
    /// The download will not finish: the sheet was dismissed, the language cannot be installed, or it has not arrived.
    var stopped: ( String, Int ) -> Void = { _, _ in }
    /// The language is already on the device, so the sheet is not shown.
    var onInstalled: ( String, Int ) -> Void = { _, _ in }

    var body: some View {
        if #available ( iOS 18, * ) {
            MachineTranslationTask (
                choices: $choices,
                language: language,
                token: token,
                epoch: epoch,
                passages: passages,
                promptsDownload: promptsDownload,
                watchesDownload: watchesDownload,
                loadsChoices: loadsChoices,
                apply: apply,
                fail: fail,
                unavailable: unavailable,
                stopped: stopped,
                onInstalled: onInstalled
            )
        } else {
            Color.clear.frame ( width: 0, height: 0 )
        }
    }
}

@available(iOS 18, *)
private struct MachineTranslationTask: View {
    @Binding var choices: [ LanguageChoice ]
    let language: String
    let token: Int
    let epoch: Int
    let passages: [ PendingPassage ]
    let promptsDownload: Bool
    let watchesDownload: Bool
    let loadsChoices: Bool
    let apply: ( String, [ String: String ], Int ) -> Void
    let fail: ( String, Int ) -> Void
    let unavailable: ( String, Int ) -> Void
    let stopped: ( String, Int ) -> Void
    let onInstalled: ( String, Int ) -> Void

    @State private var configuration: TranslationSession.Configuration?
    /// The session already started for this request. Starting it again dismisses the language download.
    @State private var preparedRequest: String?
    /// Set only while a download is still expected after the sheet has closed. Dismiss does not set this.
    @State private var waitingForPack = false

    var body: some View {
        Color.clear
            .frame ( width: 0, height: 0 )
            .onChange ( of: token ) { _, _ in
                guard promptsDownload, !LiturgicalLanguage.isEmbedded ( language ) else { return }
                let source = Locale.Language ( identifier: "en" )
                let target = Locale.Language ( identifier: language )
                if var existing = configuration {
                    existing.source = source
                    existing.target = target
                    existing.invalidate ( )
                    configuration = existing
                } else {
                    configuration = TranslationSession.Configuration ( source: source, target: target )
                }
            }
            .task {
                guard loadsChoices else { return }
                let fetched = await MachineLanguages.choices ( )
                var merged = fetched
                for index in merged.indices where choices.contains ( where: { $0.id == merged [ index ].id && $0.installed } ) {
                    merged [ index ].installed = true
                }
                choices = merged
            }
            .task ( id: "\(token)|\(language)|\(promptsDownload)|\(watchesDownload)" ) {
                await prepare ( )
            }
            .task ( id: "pack|\(token)|\(language)|\(promptsDownload)|\(waitingForPack)" ) {
                guard waitingForPack, !promptsDownload else { return }
                await watchForPack ( )
            }
            .translationTask ( configuration ) { session in
                await translate ( session )
            }
    }

    /// Starts a session only when this language can be translated. A tap arms the download sheet itself; this does not open a second one.
    private func prepare ( ) async {
        if promptsDownload {
            return
        }
        guard !LiturgicalLanguage.isEmbedded ( language ) else {
            configuration = nil
            return
        }
        let listed = choices.first { $0.id == language }
        let installed: Bool
        if listed?.installed == true {
            installed = true
        } else {
            installed = await MachineLanguages.isInstalled ( language )
        }
        guard !Task.isCancelled else { return }
        guard installed else {
            if watchesDownload {
                waitingForPack = true
            } else {
                waitingForPack = false
                unavailable ( language, epoch )
            }
            return
        }
        guard !passages.isEmpty else {
            configuration = nil
            return
        }
        let source = Locale.Language ( identifier: "en" )
        let target = Locale.Language ( identifier: language )
        let requestID = "\(token)|\(language)"
        if preparedRequest == requestID, configuration != nil {
            if installed, let index = choices.firstIndex ( where: { $0.id == language } ), !choices [ index ].installed {
                choices [ index ].installed = true
            }
            return
        }
        preparedRequest = requestID
        if var existing = configuration {
            existing.source = source
            existing.target = target
            existing.invalidate ( )
            configuration = existing
        } else {
            configuration = TranslationSession.Configuration ( source: source, target: target )
        }
        if installed, let index = choices.firstIndex ( where: { $0.id == language } ), !choices [ index ].installed {
            choices [ index ].installed = true
        }
    }

    private struct LineJob {
        let passageIndex: Int
        let lineIndex: Int
        let refs: [ String ]
        let wrapper: String?
    }

    /// Keeps the English line breaks. Each verse stays on its own line, and a citation that occupies a line is left as written.
    private func translate ( _ session: TranslationSession ) async {
        let language = language
        let started = epoch
        let prompted = promptsDownload
        let passages = passages.filter { !$0.english.isEmpty }
        guard !passages.isEmpty else { return }

        var sourceLines: [ [ String ] ] = [ ]
        var jobs: [ String: LineJob ] = [ : ]
        var waiting: [ Int: Int ] = [ : ]
        var translatedLines: [ Int: [ Int: String ] ] = [ : ]
        var requests: [ TranslationSession.Request ] = [ ]

        for ( passageIndex, passage ) in passages.enumerated ( ) {
            let lines = passage.english.components ( separatedBy: "\n" )
            sourceLines.append ( lines )
            var pending = 0
            for ( lineIndex, line ) in lines.enumerated ( ) {
                guard CitationShield.shouldTranslate ( line ) else { continue }
                let ( protected, refs ) = CitationShield.protect ( line )
                let ( source, wrapper ) = CitationShield.forTranslation ( protected )
                let requestID = "\(passageIndex)-\(lineIndex)"
                jobs [ requestID ] = LineJob ( passageIndex: passageIndex, lineIndex: lineIndex, refs: refs, wrapper: wrapper )
                requests.append ( TranslationSession.Request ( sourceText: source, clientIdentifier: requestID ) )
                pending += 1
            }
            if pending == 0 {
                await deliver ( passageIndex, passages: passages, sourceLines: sourceLines, translatedLines: translatedLines, language: language, epoch: started )
            } else {
                waiting [ passageIndex ] = pending
            }
        }

        guard !requests.isEmpty else { return }

        var delivered = false
        do {
            for try await response in session.translate ( batch: requests ) {
                guard let requestID = response.clientIdentifier, let job = jobs [ requestID ] else { continue }
                let restored = CitationShield.restore ( response.targetText, refs: job.refs )
                let line = CitationShield.apply ( Self.singleLine ( restored ), wrapper: job.wrapper )
                var lines = translatedLines [ job.passageIndex ] ?? [ : ]
                if lines [ job.lineIndex ] == nil, let remaining = waiting [ job.passageIndex ] {
                    lines [ job.lineIndex ] = line.isEmpty ? sourceLines [ job.passageIndex ] [ job.lineIndex ] : line
                    translatedLines [ job.passageIndex ] = lines
                    let left = remaining - 1
                    if left == 0 {
                        waiting [ job.passageIndex ] = nil
                        delivered = true
                        await deliver ( job.passageIndex, passages: passages, sourceLines: sourceLines, translatedLines: translatedLines, language: language, epoch: started )
                    } else {
                        waiting [ job.passageIndex ] = left
                    }
                }
            }
        } catch {
            guard started == epoch else { return }
            if prompted {
                waitingForPack = false
                stopped ( language, started )
                return
            }
            fail ( language, started )
            return
        }

        for passageIndex in waiting.keys.sorted ( ) {
            guard translatedLines [ passageIndex ]?.isEmpty == false else { continue }
            delivered = true
            await deliver ( passageIndex, passages: passages, sourceLines: sourceLines, translatedLines: translatedLines, language: language, epoch: started )
        }

        if !delivered {
            guard started == epoch else { return }
            await MainActor.run {
                fail ( language, started )
            }
        }
    }

    /// Polls only when a download is still expected with the sheet already closed. Dismissing the sheet does not start this.
    private func watchForPack ( ) async {
        var waits = 0
        var released = false
        while !Task.isCancelled {
            let status = await MachineLanguages.packStatus ( language )
            if status == .installed {
                guard !Task.isCancelled, waitingForPack, !promptsDownload else { return }
                if let index = choices.firstIndex ( where: { $0.id == language } ) {
                    choices [ index ].installed = true
                }
                onInstalled ( language, epoch )
                let requestID = "\(token)|\(language)"
                if preparedRequest != requestID || configuration == nil {
                    preparedRequest = requestID
                    configuration = TranslationSession.Configuration (
                        source: Locale.Language ( identifier: "en" ),
                        target: Locale.Language ( identifier: language )
                    )
                }
                waitingForPack = false
                return
            }
            if status == .unsupported {
                waitingForPack = false
                stopped ( language, epoch )
                return
            }
            waits += 1
            if waits == 40 && !released {
                released = true
                waitingForPack = false
                stopped ( language, epoch )
                return
            }
            do {
                try await Task.sleep ( nanoseconds: 3_000_000_000 )
            } catch {
                return
            }
        }
    }

    private static func singleLine ( _ text: String ) -> String {
        let flat = text.replacingOccurrences ( of: "\n", with: " " )
        let collapsed = flat.replacingOccurrences ( of: "\\s+", with: " ", options: .regularExpression )
        return collapsed.trimmingCharacters ( in: .whitespacesAndNewlines )
    }

    private func deliver (
        _ passageIndex: Int,
        passages: [ PendingPassage ],
        sourceLines: [ [ String ] ],
        translatedLines: [ Int: [ Int: String ] ],
        language: String,
        epoch: Int
    ) async {
        let passage = passages [ passageIndex ]
        let lines = sourceLines [ passageIndex ].enumerated ( ).map { index, original in
            translatedLines [ passageIndex ]? [ index ] ?? original
        }
        let text = lines.joined ( separator: "\n" )
        TranslationCache.shared.store ( language: language, source: passage.english, translation: text )
        await MainActor.run {
            apply ( language, [ passage.title: text ], epoch )
        }
    }
}

@available(iOS 18, *)
private enum MachineLanguages {
    static func choices ( ) async -> [ LanguageChoice ] {
        let availability = LanguageAvailability ( )
        let supported = await availability.supportedLanguages
        let english = Locale.Language ( identifier: "en" )
        var result: [ LanguageChoice ] = [ ]
        var seen: Set<String> = [ ]
        for language in supported {
            let code = language.minimalIdentifier
            if code == "en" || code.hasPrefix ( "en-" ) || code == "la" || code.hasPrefix ( "la-" ) {
                continue
            }
            let status = await availability.status ( from: english, to: language )
            switch status {
            case .installed, .supported:
                let name = ( Locale.current.localizedString ( forIdentifier: code ) ?? code ).localizedCapitalized
                guard seen.insert ( name ).inserted else { continue }
                result.append ( LanguageChoice ( id: code, name: name, installed: status == .installed ) )
            default:
                break
            }
        }
        // A restart often reports a downloaded language as missing. Recheck only languages this app has already translated, before the screen falls back to English.
        var pending = result.indices.filter { !result [ $0 ].installed && TranslationCache.shared.contains ( result [ $0 ].id ) }
        for _ in 0..<3 where !pending.isEmpty {
            try? await Task.sleep ( nanoseconds: 500_000_000 )
            var still: [ Int ] = [ ]
            for index in pending {
                let status = await availability.status ( from: english, to: Locale.Language ( identifier: result [ index ].id ) )
                if status == .installed {
                    result [ index ].installed = true
                } else {
                    still.append ( index )
                }
            }
            pending = still
        }
        return result.sorted {
            $0.name.localizedCaseInsensitiveCompare ( $1.name ) == .orderedAscending
        }
    }

    /// Languages whose translation pack is on the phone. One engine often reports a downloaded language as merely supported, so both engines are asked, and in both directions.
    static func installedPacks ( ) async -> [ LanguageChoice ] {
        let english = Locale.Language ( identifier: "en" )
        var availabilities = [ LanguageAvailability ( ) ]
        if #available ( iOS 26.4, * ) {
            availabilities = [
                LanguageAvailability ( preferredStrategy: .lowLatency ),
                LanguageAvailability ( preferredStrategy: .highFidelity )
            ]
        }
        var byCode: [ String: LanguageChoice ] = [ : ]
        func consider ( _ language: Locale.Language, availability: LanguageAvailability ) async {
            let code = language.minimalIdentifier
            if code == "en" || code.hasPrefix ( "en-" ) || code == "la" || code.hasPrefix ( "la-" ) { return }
            if byCode [ code ] != nil { return }
            let forward = await availability.status ( from: english, to: language )
            let backward = forward == .installed ? forward : await availability.status ( from: language, to: english )
            guard forward == .installed || backward == .installed else { return }
            let name = ( Locale.current.localizedString ( forIdentifier: code ) ?? code ).localizedCapitalized
            byCode [ code ] = LanguageChoice ( id: code, name: name, installed: true )
        }
        for availability in availabilities {
            for language in await availability.supportedLanguages {
                await consider ( language, availability: availability )
            }
            for identifier in Locale.preferredLanguages {
                await consider ( Locale.Language ( identifier: identifier ), availability: availability )
            }
        }
        try? await Task.sleep ( nanoseconds: 400_000_000 )
        for availability in availabilities {
            for language in await availability.supportedLanguages {
                await consider ( language, availability: availability )
            }
        }
        return byCode.values.sorted {
            $0.name.localizedCaseInsensitiveCompare ( $1.name ) == .orderedAscending
        }
    }

    static func isInstalled ( _ code: String ) async -> Bool {
        let availability = LanguageAvailability ( )
        let target = Locale.Language ( identifier: code )
        let english = Locale.Language ( identifier: "en" )
        if await availability.status ( from: english, to: target ) == .installed {
            return true
        }
        guard TranslationCache.shared.contains ( code ) else { return false }
        try? await Task.sleep ( nanoseconds: 500_000_000 )
        return await availability.status ( from: english, to: target ) == .installed
    }

    static func packStatus ( _ code: String ) async -> LanguageAvailability.Status {
        let availability = LanguageAvailability ( )
        return await availability.status (
            from: Locale.Language ( identifier: "en" ),
            to: Locale.Language ( identifier: code )
        )
    }
}

enum TranslationAvailability {
    struct InstalledLanguage: Identifiable, Hashable {
        let id: String
        let name: String
    }

    static func isInstalled ( _ code: String ) async -> Bool {
        guard #available ( iOS 18, * ) else { return false }
        return await MachineLanguages.isInstalled ( code )
    }

    static func installed ( ) async -> [ InstalledLanguage ] {
        guard #available ( iOS 18, * ) else { return [ ] }
        let found = await MachineLanguages.installedPacks ( )
        return found.map { InstalledLanguage ( id: $0.id, name: $0.name ) }
    }
}
