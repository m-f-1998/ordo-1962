//
//  Extensions.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 24/06/2023.
//

import SwiftUI

enum OrdoLink {
    static let scheme = "ordo1962"

    static func url ( id: String ) -> URL? {
        var parts = URLComponents ( )
        parts.scheme = scheme
        parts.host = "day"
        parts.path = "/" + id
        return parts.url
    }

    static func dayID ( from url: URL ) -> String? {
        guard url.scheme == scheme, url.host == "day" else { return nil }
        let raw = url.path.trimmingCharacters ( in: CharacterSet ( charactersIn: "/" ) )
        let id = raw.removingPercentEncoding ?? raw
        return id.isEmpty ? nil : id
    }
}

extension Bundle {
    // The widget is inside the iPhone app and reads that app's year files.
    static var ordoData: Bundle {
        let bundle = Bundle.main
        guard bundle.bundleURL.pathExtension == "appex" else { return bundle }
        let appURL = bundle.bundleURL.deletingLastPathComponent ( ).deletingLastPathComponent ( )
        return Bundle ( url: appURL ) ?? bundle
    }
}

extension Color {
    init? ( word: String ) {
        switch word {
        case "y":
            self = Color ( red: 0.9882352941, green: 0.7607843137, blue: 0 )
        case "b":
            self = .black
        case "w":
            self = .white
        case "r":
            self = .red
        case "o":
            self = .orange
        case "g":
            self = .green
        case "v":
            self = Color ( red: 191/255, green: 139/255, blue: 1 )
        case "p":
            self = Color ( red: 0.78, green: 0.36, blue: 0.60 )
        default:
            return nil
        }
    }
}
