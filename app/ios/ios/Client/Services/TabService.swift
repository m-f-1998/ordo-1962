//
//  TabbedItems.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 21/01/2024.
//

import SwiftUI

@Observable
class TabStateHandler {
    var selected: Int = 0
    var isSearching: Bool = false
    /// Day id from a widget tap, such as "14 Dec 2026". The ordo opens it and clears this.
    var openDayID: String? = nil

    private func IsSelected ( tab: Int ) -> Bool {
        return selected == tab
    }
    
    public func SchemeColor ( item: Int, isDarkMode: Bool ) -> Color {
        if self.IsSelected ( tab: item ) {
            return isDarkMode ? .white : .black
        }
        return .gray
    }
}

enum TabService: Int, CaseIterable {
    case ordo = 0
    case prayer
    case info
    case settings
    
    var systemImage: Bool {
        switch self {
            case .prayer:
                return false
            default:
                return true
        }
    }
    
    var title: String {
        switch self {
            case .ordo:
                return "Ordo"
            case .prayer:
                return "Prayer"
            case .info:
                return "Info"
            case .settings:
                return "Settings"
        }
    }
    
    var icon: String{
        switch self {
            case .ordo:
                return "calendar"
            case .prayer:
                return "pray"
            case .info:
                return "info.circle"
            case .settings:
                return "gear"
        }
    }
}
