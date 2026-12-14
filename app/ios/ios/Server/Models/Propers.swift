//
//  Propers.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 15/12/2023.
//

import Foundation

struct PropersData: Codable {
    private let title: String?
    public let english: String
    public let latin: String
    private var prayers: [ String: String ]
    
    init ( title: String?, english: String, latin: String ) {
        self.title = title
        self.english = english
        self.latin = latin
        self.prayers = [ "English": english, "Latin": latin ]
    }
    
    init ( from decoder: Decoder ) throws {
        let values = try decoder.container ( keyedBy: CodingKeys.self )
        self.title = try values.decodeIfPresent ( String.self, forKey: .title )
        self.english = try values.decode ( String.self, forKey: .english )
        self.latin = try values.decode ( String.self, forKey: .latin )
        self.prayers = [ "English": self.english, "Latin": self.latin ]
    }
    
    enum CodingKeys: String, CodingKey {
        case title, english, latin
    }
    
    func GetTitle ( ) -> String? {
        return self.title
    }
    
    func GetPrayer ( lang: String ) -> String {
        if let prayer = self.prayers [ lang ] {
            return prayer
        }
        return ""
    }
}

struct LanguageChoice: Identifiable, Hashable {
    let id: String
    let name: String
    var installed: Bool = true
}

/// The last language the user chose, and an optional second text. Nothing else writes them.
final class PropersLanguageStore {
    static let shared = PropersLanguageStore ( )
    private let key = "propers-lang"
    private let alsoKey = "propers-also"
    private(set) var current: String
    private(set) var also: String?

    private init ( ) {
        current = UserDefaults.standard.string ( forKey: key ) ?? LiturgicalLanguage.english
        let saved = UserDefaults.standard.string ( forKey: alsoKey )
        also = ( saved?.isEmpty == false && saved != current ) ? saved : nil
    }

    func choose ( _ language: String ) {
        current = language
        UserDefaults.standard.set ( language, forKey: key )
        if also == language {
            chooseAlso ( nil )
        }
    }

    func chooseAlso ( _ language: String? ) {
        let language = ( language?.isEmpty == false && language != current ) ? language : nil
        also = language
        if let language {
            UserDefaults.standard.set ( language, forKey: alsoKey )
        } else {
            UserDefaults.standard.removeObject ( forKey: alsoKey )
        }
    }
}

enum LiturgicalLanguage {
    static let english = "English"
    static let latin = "Latin"

    static func isEmbedded ( _ language: String ) -> Bool {
        language == english || language == latin
    }

    /// Latin is read from the missal text. Every other language is produced from the English.
    static func source ( for language: String ) -> String {
        language == latin ? latin : english
    }

    static var embeddedChoices: [ LanguageChoice ] {
        [
            LanguageChoice ( id: english, name: english ),
            LanguageChoice ( id: latin, name: latin )
        ]
    }

    static func propersCredit ( for language: String, name _: String ) -> String {
        switch language {
        case latin:
            return "Latin from the Missale Romanum, 1962."
        case english:
            return "English from the Divinum Officium propers."
        default:
            return "Machine translation from the English of the Divinum Officium propers. Not a liturgical translation."
        }
    }

    static func prayerCredit ( for language: String, name _: String ) -> String? {
        guard !isEmbedded ( language ) else { return nil }
        return "From the English, for reference."
    }
}
