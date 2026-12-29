//
//  Calendar.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 26/05/2023.
//

import SwiftUI
import EventKit
import AlertToast

struct OrdoCalendarStatus {
    var present: Bool = false
    var account: String = ""
    var yearAdded: Bool = false
    var denied: Bool = false
    var sources: [ ( id: String, title: String ) ] = [ ]
}

@MainActor
class OrdoCalendar {
    static let title = "Liturgical Ordo (1962)"
    static let idKey = "calendar_id"
    static let sourceKey = "calendar_source_id"
    private let scheme = "ordo1962"

    private let store = EKEventStore ( )
    var status: AlertViewModel

    init ( alert: AlertViewModel ) {
        self.status = alert
    }

    func inspect ( year: Int ) async -> OrdoCalendarStatus {
        var report = OrdoCalendarStatus ( )
        let access = EKEventStore.authorizationStatus ( for: .event )
        if access == .denied || access == .restricted {
            report.denied = true
            return report
        }
        guard access == .fullAccess else {
            report.sources = availableSources ( )
            return report
        }
        report.sources = availableSources ( )
        guard let calendar = savedCalendar ( ) else { return report }
        report.present = true
        report.account = calendar.source.title
        report.yearAdded = yearIsPresent ( year, calendar: calendar )
        return report
    }

    func unlock ( ) async -> Bool {
        let granted = await requestAccess ( )
        if !granted { openSettings ( ) }
        return granted
    }

    func addOrUpdate ( year: Int, sourceID: String, activeData: ActiveData ) async {
        let granted = await requestAccess ( )
        guard granted else {
            openSettings ( )
            return
        }
        do {
            let calendar = try calendarForWriting ( sourceID: sourceID )
            guard let ordo = activeData.GetYear ( year: year ) else {
                fail ( "This year could not be read" )
                return
            }
            try replaceYear ( year, calendar: calendar, ordo: ordo, locale: activeData.locale )
            self.status.alertToast = AlertToast ( type: .complete ( .green ), title: "\(String ( year )) saved to Calendar" )
        } catch {
            fail ( "Calendar could not be saved" )
        }
    }

    func remove ( year: Int ) {
        guard let calendar = savedCalendar ( ) else {
            UserDefaults.standard.removeObject ( forKey: Self.idKey )
            return
        }
        do {
            try removeYear ( year, calendar: calendar )
            if anyYearPresent ( calendar ) {
                self.status.alertToast = AlertToast ( type: .complete ( .green ), title: "\(String ( year )) removed from Calendar" )
            } else {
                try store.removeCalendar ( calendar, commit: true )
                UserDefaults.standard.removeObject ( forKey: Self.idKey )
                self.status.alertToast = AlertToast ( type: .complete ( .green ), title: "Calendar removed" )
            }
        } catch {
            fail ( "Calendar could not be removed" )
        }
    }

    private func requestAccess ( ) async -> Bool {
        let access = EKEventStore.authorizationStatus ( for: .event )
        if access == .fullAccess { return true }
        if access == .denied || access == .restricted { return false }
        return await withCheckedContinuation { continuation in
            store.requestFullAccessToEvents { granted, _ in
                continuation.resume ( returning: granted )
            }
        }
    }

    private func openSettings ( ) {
        guard let settings = URL ( string: UIApplication.openSettingsURLString ) else { return }
        UIApplication.shared.open ( settings )
    }

    private func availableSources ( ) -> [ ( id: String, title: String ) ] {
        store.sources.compactMap { source in
            switch source.sourceType {
            case .local, .calDAV, .exchange, .mobileMe:
                return ( source.sourceIdentifier, source.title )
            default:
                return nil
            }
        }
        .sorted { $0.title.localizedCaseInsensitiveCompare ( $1.title ) == .orderedAscending }
    }

    private func savedCalendar ( ) -> EKCalendar? {
        guard let id = UserDefaults.standard.string ( forKey: Self.idKey ) else { return nil }
        if let calendar = store.calendar ( withIdentifier: id ) { return calendar }
        UserDefaults.standard.removeObject ( forKey: Self.idKey )
        return nil
    }

    private func calendarForWriting ( sourceID: String ) throws -> EKCalendar {
        if let calendar = savedCalendar ( ) { return calendar }
        let calendar = EKCalendar ( for: .event, eventStore: store )
        calendar.title = Self.title
        let source = store.source ( withIdentifier: sourceID )
            ?? store.defaultCalendarForNewEvents?.source
            ?? store.sources.first { $0.sourceType == .local }
        guard let source else { throw CocoaError ( .fileNoSuchFile ) }
        calendar.source = source
        calendar.cgColor = UIColor ( red: 0.55, green: 0.08, blue: 0.10, alpha: 1 ).cgColor
        try store.saveCalendar ( calendar, commit: true )
        UserDefaults.standard.set ( calendar.calendarIdentifier, forKey: Self.idKey )
        UserDefaults.standard.set ( source.sourceIdentifier, forKey: Self.sourceKey )
        return calendar
    }

    private func yearIsPresent ( _ year: Int, calendar: EKCalendar ) -> Bool {
        guard let interval = yearInterval ( year ) else { return false }
        let predicate = store.predicateForEvents ( withStart: interval.start, end: interval.end, calendars: [ calendar ] )
        return store.events ( matching: predicate ).contains { $0.url?.scheme == scheme }
    }

    /// EventKit will not search more than four years at once, so the saved years are checked one at a time.
    private func anyYearPresent ( _ calendar: EKCalendar ) -> Bool {
        for year in 2023...2123 where yearIsPresent ( year, calendar: calendar ) {
            return true
        }
        return false
    }

    private func removeYear ( _ year: Int, calendar: EKCalendar ) throws {
        guard let interval = yearInterval ( year ) else { return }
        let predicate = store.predicateForEvents ( withStart: interval.start, end: interval.end, calendars: [ calendar ] )
        for event in store.events ( matching: predicate ) where event.url?.scheme == scheme {
            try store.remove ( event, span: .thisEvent, commit: false )
        }
        try store.commit ( )
    }

    private func replaceYear ( _ year: Int, calendar: EKCalendar, ordo: OrdoYear, locale: LocaleOrdo? ) throws {
        if let interval = yearInterval ( year ) {
            let predicate = store.predicateForEvents ( withStart: interval.start, end: interval.end, calendars: [ calendar ] )
            for event in store.events ( matching: predicate ) where event.url?.scheme == scheme {
                try store.remove ( event, span: .thisEvent, commit: false )
            }
        }
        let calendarDays = Self.dayCalendar ( )
        for month in ordo.ordo {
            for day in month {
                guard let start = date ( of: day, year: year, calendar: calendarDays ) else { continue }
                for ( index, feast ) in day.celebrations.enumerated ( ) {
                    let event = EKEvent ( eventStore: store )
                    event.calendar = calendar
                    event.title = "\(feast.title) (Class \(feast.rank))"
                    event.isAllDay = true
                    event.timeZone = nil
                    event.startDate = start
                    event.endDate = Self.endOfAllDay ( start, calendar: calendarDays )
                    event.notes = notes ( day: day, feast: feast, locale: locale )
                    event.url = URL ( string: "\(scheme)://\(year)/\(day.date.month)/\(day.date.day)/\(index)" )
                    try store.save ( event, span: .thisEvent, commit: false )
                }
            }
        }
        try store.commit ( )
    }

    private func notes ( day: OrdoDay, feast: CelebrationData, locale: LocaleOrdo? ) -> String {
        var lines = feast.commemorations.map { "Commemoration: \($0.title)" }
        if !day.fasting.isEmpty {
            lines.append ( day.fasting.joined ( separator: ", " ) )
        }
        if let local = PlaceStore.line ( for: day, locale: locale ) {
            lines.append ( local )
        }
        return lines.joined ( separator: "\n" )
    }

    /// On this iOS, an all-day event ends at the last second of its own day. Midnight of the next day makes Calendar show two days.
    private static func dayCalendar ( ) -> Calendar {
        var calendar = Calendar ( identifier: .gregorian )
        calendar.locale = Locale ( identifier: "en_GB" )
        calendar.timeZone = .current
        return calendar
    }

    private static func endOfAllDay ( _ start: Date, calendar: Calendar ) -> Date {
        calendar.date ( bySettingHour: 23, minute: 59, second: 59, of: start ) ?? start
    }

    private func yearInterval ( _ year: Int ) -> ( start: Date, end: Date )? {
        let calendar = Self.dayCalendar ( )
        guard let start = calendar.date ( from: DateComponents ( year: year, month: 1, day: 1 ) ),
              let end = calendar.date ( from: DateComponents ( year: year + 1, month: 1, day: 1 ) ) else { return nil }
        return ( start, end )
    }

    private func date ( of day: OrdoDay, year: Int, calendar: Calendar ) -> Date? {
        guard let month = calendar.shortMonthSymbols.firstIndex ( of: day.date.month ),
              let dayNumber = Int ( day.date.day ) else { return nil }
        var parts = DateComponents ( )
        parts.timeZone = calendar.timeZone
        parts.year = year
        parts.month = month + 1
        parts.day = dayNumber
        return calendar.date ( from: parts )
    }

    func prompt ( _ title: String ) {
        status.alertToast = AlertToast ( type: .regular, title: title )
    }

    private func fail ( _ title: String ) {
        status.alertToast = AlertToast ( type: .error ( .red ), title: title )
    }
}
