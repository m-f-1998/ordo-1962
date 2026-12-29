//
//  PlaceStore.swift
//  ordo-1962
//

import Foundation

enum PlaceStore {
    static let placeKey = "ordo-place"
    static let dioceseKey = "ordo-place-diocese"
    static let certainKey = "ordo-place-certain"
    static let allDioceses = "All Dioceses"

    static let choices: [ ( id: String, name: String ) ] = [
        ( "", "Universal" ),
        ( "England & Wales", "England & Wales" ),
        ( "Scotland", "Scotland" ),
        ( "USA", "United States" )
    ]

    static var placeID: String {
        UserDefaults.standard.string ( forKey: placeKey ) ?? ""
    }

    static var dioceseID: String {
        UserDefaults.standard.string ( forKey: dioceseKey ) ?? allDioceses
    }

    static var displayName: String {
        if !placeID.isEmpty, dioceseID != allDioceses, !dioceseID.isEmpty {
            return dioceseID
        }
        return choices.first { $0.id == placeID }?.name ?? "Universal"
    }

    /// Keeps a diocese chosen before the lists were named, and starts everyone else on the whole country.
    static func prepare ( ) {
        let defaults = UserDefaults.standard
        guard defaults.object ( forKey: dioceseKey ) == nil else { return }
        if defaults.bool ( forKey: certainKey ), placeID == "USA" {
            defaults.set ( "In Certain Dioceses", forKey: dioceseKey )
        } else {
            defaults.set ( allDioceses, forKey: dioceseKey )
        }
    }

    struct PlaceMark: Hashable {
        var name: String
        var feasts: [ LocaleData ]
    }

    /// Country feasts under the country name, then one named diocese, or every named diocese when All dioceses is chosen.
    static func marks ( in locale: LocaleOrdo? ) -> [ PlaceMark ] {
        guard let locale, !placeID.isEmpty else { return [ ] }
        guard let country = locale.feasts.locale [ placeID ] else { return [ ] }
        let countryName = choices.first { $0.id == placeID }?.name ?? placeID
        let national = country.locale [ allDioceses ] ?? [ ]
        if dioceseID != allDioceses {
            let own = country.locale [ dioceseID ] ?? [ ]
            let nationalKept = droppingLocalFeast ( national, coveredBy: own )
            var result: [ PlaceMark ] = [ ]
            if !nationalKept.isEmpty {
                result.append ( PlaceMark ( name: countryName, feasts: nationalKept ) )
            }
            if !own.isEmpty {
                result.append ( PlaceMark ( name: dioceseID, feasts: own ) )
            }
            return result
        }
        var result: [ PlaceMark ] = [ ]
        if !national.isEmpty {
            result.append ( PlaceMark ( name: countryName, feasts: national ) )
        }
        for name in country.dioceses where name != allDioceses {
            let list = droppingSameFeast ( country.locale [ name ] ?? [ ], coveredBy: national )
            if !list.isEmpty {
                result.append ( PlaceMark ( name: name, feasts: list ) )
            }
        }
        return result
    }

    static func feasts ( in locale: LocaleOrdo? ) -> [ LocaleData ] {
        marks ( in: locale ).flatMap ( \.feasts )
    }

    /// Fixed-date feasts of the chosen place. All dioceses names each see beside its own feasts.
    static func line ( for day: OrdoDay, locale: LocaleOrdo? ) -> String? {
        let parts = marks ( in: locale ).compactMap { mark -> String? in
            let titles = mark.feasts.compactMap { feast -> String? in
                guard let parts = fixedMonthDay ( feast.date ) else { return nil }
                guard parts.month == day.date.month, parts.day == Int ( day.date.day ) else { return nil }
                return feast.title
            }
            guard !titles.isEmpty else { return nil }
            return "\(mark.name): \(titles.joined ( separator: ", " ))"
        }
        guard !parts.isEmpty else { return nil }
        return parts.joined ( separator: "\n" )
    }

    /// A named diocese keeps its own date. The country copy is left out, including when the diocese has moved the feast.
    private static func droppingLocalFeast ( _ feasts: [ LocaleData ], coveredBy later: [ LocaleData ] ) -> [ LocaleData ] {
        feasts.filter { feast in
            !later.contains { sameFeastName ( feast, $0 ) }
        }
    }

    /// All dioceses drops a diocesan copy only when the country already lists that feast on the same date.
    private static func droppingSameFeast ( _ feasts: [ LocaleData ], coveredBy later: [ LocaleData ] ) -> [ LocaleData ] {
        feasts.filter { feast in
            !later.contains { sameFeast ( feast, $0 ) }
        }
    }

    private static func sameFeast ( _ a: LocaleData, _ b: LocaleData ) -> Bool {
        guard sameDate ( a.date, b.date ) else { return false }
        return sameFeastName ( a, b )
    }

    private static func sameFeastName ( _ a: LocaleData, _ b: LocaleData ) -> Bool {
        !feastKeys ( a.title ).isDisjoint ( with: feastKeys ( b.title ) )
    }

    /// Patron, place, and alias wording can differ while the feast stays the same. A slash title matches either name.
    private static func feastKeys ( _ title: String ) -> Set<String> {
        let cleaned = stripNotes ( title )
        let aliases = cleaned.split ( separator: "/" ).map { canonicalFeast ( String ( $0 ) ) }.filter { !$0.isEmpty }
        if aliases.count > 1 {
            let lead = aliases [ 0 ]
            let prefix = lead.split ( separator: " " ).dropLast ( ).joined ( separator: " " )
            return Set ( aliases.enumerated ( ).map { index, alias in
                if index == 0 || prefix.isEmpty || alias.contains ( " " ) { return alias }
                return "\(prefix) \(alias)"
            } )
        }
        let key = canonicalFeast ( cleaned )
        return key.isEmpty ? [ ] : [ key ]
    }

    private static func stripNotes ( _ title: String ) -> String {
        var text = title
        while let start = text.firstIndex ( of: "(" ), let end = text [ start... ].firstIndex ( of: ")" ) {
            text.removeSubrange ( start...end )
        }
        while let start = text.firstIndex ( of: "[" ), let end = text [ start... ].firstIndex ( of: "]" ) {
            text.removeSubrange ( start...end )
        }
        return text
    }

    private static func canonicalFeast ( _ title: String ) -> String {
        var text = title.lowercased ( )
        text = text.replacingOccurrences ( of: "&", with: " and " )
        text = text.replacingOccurrences ( of: ",", with: " " )
        let phrases = [
            "patroness of the americas",
            "patroness of scotland",
            "patron of scotland",
            "patron of the diocese",
            "titular of the cathedral",
            "principal patroness",
            "principal patron",
            "secondary patron",
            "of kildare",
            "of ireland",
            "proper mass"
        ]
        for phrase in phrases {
            text = text.replacingOccurrences ( of: phrase, with: " " )
        }
        text = text.replacingOccurrences ( of: "blessed virgin mary", with: "our lady" )
        text = text.replacingOccurrences ( of: "perpetual help", with: "perpetual succor" )
        text = text.replacingOccurrences ( of: "bridget", with: "brigid" )
        text = text.replacingOccurrences ( of: "farmer and confessor", with: "farmer" )
        let drop: Set<String> = [ "st", "ss", "bl", "saint", "saints", "blessed", "the", "on", "and", "companions" ]
        let words = text.split { !$0.isLetter && !$0.isNumber }.map ( String.init ).filter { !drop.contains ( $0 ) }
        return words.sorted ( ).joined ( separator: " " )
    }

    private static func sameDate ( _ a: String, _ b: String ) -> Bool {
        if let left = fixedMonthDay ( a ), let right = fixedMonthDay ( b ) {
            return left.month == right.month && left.day == right.day
        }
        return a.caseInsensitiveCompare ( b ) == .orderedSame
    }

    private static func fixedMonthDay ( _ raw: String ) -> ( month: String, day: Int )? {
        let parts = raw.split ( separator: " " )
        guard parts.count >= 2, let day = Int ( parts [ 0 ] ) else { return nil }
        var month = String ( parts [ 1 ] )
        if month == "Sept" { month = "Sep" }
        var calendar = Calendar ( identifier: .gregorian )
        calendar.locale = Locale ( identifier: "en_GB" )
        guard calendar.shortMonthSymbols.contains ( month ) else { return nil }
        return ( month, day )
    }
}
