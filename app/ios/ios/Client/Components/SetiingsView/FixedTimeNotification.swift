//
//  FixedTimeNotification.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 28/01/2024.
//

import SwiftUI
import UserNotifications

struct FixedTimeNotification: View {
    public var label: String
    public var title: String
    public var hour: Int
    public var minute: Int
    
    public var id: String

    private var notifications: LocalPushNoifications

    init ( label: String, title: String, hour: Int, minute: Int = 0, id: String ) {
        self.label = label
        self.title = title
        self.hour = hour
        self.minute = minute
        self.id = id
        self.notifications = LocalPushNoifications ( )
        
    }

    @State private var toggled = false

    var body: some View {
        Toggle ( self.title, isOn: $toggled )
        .onAppear {
            self.toggled = UserDefaults.standard.bool ( forKey: self.id )
        }
        .onChange ( of: self.toggled ) { old, new in
            UserDefaults.standard.set ( new, forKey: self.id )
            if new {
                self.notifications.RequestNotification ( title: self.title, body: self.label, hour: self.hour, minute: self.minute, id: self.id, repeats: true ) { res in
                    Task { @MainActor in self.toggled = res }
                }
            } else {
                UNUserNotificationCenter.current ( ).removePendingNotificationRequests ( withIdentifiers: [ self.id ] )
            }
        }
    }
}

enum AngelusReminder {
    struct Slot: Identifiable {
        let hour: Int
        let id: String
        let title: String
    }

    static let slots = [
        Slot ( hour: 6, id: "Angelus_Six", title: "6 am" ),
        Slot ( hour: 12, id: "Angelus_Noon", title: "Noon" ),
        Slot ( hour: 18, id: "Angelus_Eighteen", title: "6 pm" )
    ]

    static func prepare ( ) {
        let defaults = UserDefaults.standard
        if defaults.object ( forKey: "angelus_hours" ) == nil {
            var hours: [ Int ] = [ ]
            if defaults.bool ( forKey: "Angelus_Six" ) { hours.append ( 6 ) }
            if defaults.bool ( forKey: "Angelus_Noon" ) { hours.append ( 12 ) }
            if defaults.bool ( forKey: "Angelus_Eighteen" ) { hours.append ( 18 ) }
            if hours.isEmpty, let single = defaults.object ( forKey: "angelus_hour" ) as? Int, [ 6, 12, 18 ].contains ( single ) {
                hours = [ single ]
            }
            defaults.set ( hours.map ( String.init ).joined ( separator: "," ), forKey: "angelus_hours" )
            if defaults.object ( forKey: "angelus_on" ) == nil {
                defaults.set ( !hours.isEmpty, forKey: "angelus_on" )
            }
        }
        guard defaults.object ( forKey: "angelus_rows" ) == nil else { return }
        let on = defaults.bool ( forKey: "angelus_on" )
        let hours = Set ( ( defaults.string ( forKey: "angelus_hours" ) ?? "" ).split ( separator: "," ).compactMap { Int ( $0 ) } )
        defaults.set ( on && hours.contains ( 6 ), forKey: "Angelus_Six" )
        defaults.set ( on && hours.contains ( 12 ), forKey: "Angelus_Noon" )
        defaults.set ( on && hours.contains ( 18 ), forKey: "Angelus_Eighteen" )
        defaults.set ( true, forKey: "angelus_rows" )
    }

    static func sync ( on: Bool, hours: String, finished: @escaping ( Bool ) -> Void ) {
        let chosen = parsed ( hours )
        guard on, !chosen.isEmpty else {
            clear ( )
            finished ( true )
            return
        }
        let center = UNUserNotificationCenter.current ( )
        center.getNotificationSettings { settings in
            if allowed ( settings.authorizationStatus ) {
                write ( chosen, center: center )
                DispatchQueue.main.async { finished ( true ) }
            } else {
                let first = slots.first { chosen.contains ( $0.hour ) }!
                LocalPushNoifications ( ).RequestNotification ( title: "Angelus", body: "Oremus", hour: first.hour, id: first.id, repeats: true ) { granted in
                    if granted { write ( chosen, center: UNUserNotificationCenter.current ( ) ) }
                    DispatchQueue.main.async { finished ( granted ) }
                }
            }
        }
    }

    static func reconcile ( on: Bool, hours: String ) {
        let chosen = parsed ( hours )
        let center = UNUserNotificationCenter.current ( )
        center.getNotificationSettings { settings in
            guard allowed ( settings.authorizationStatus ) else { return }
            write ( on ? chosen : [ ], center: center )
        }
    }

    private static func parsed ( _ raw: String ) -> Set<Int> {
        Set ( raw.split ( separator: "," ).compactMap { Int ( $0 ) } )
    }

    private static func allowed ( _ status: UNAuthorizationStatus ) -> Bool {
        status == .authorized || status == .provisional || status == .ephemeral
    }

    private static func clear ( ) {
        write ( [ ], center: UNUserNotificationCenter.current ( ) )
    }

    private static func write ( _ chosen: Set<Int>, center: UNUserNotificationCenter ) {
        let ids = slots.map ( \.id ) + [ "Angelus" ]
        center.removePendingNotificationRequests ( withIdentifiers: ids )
        for slot in slots where chosen.contains ( slot.hour ) {
            let content = UNMutableNotificationContent ( )
            content.title = "Angelus"
            content.body = "Oremus"
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger ( dateMatching: DateComponents ( hour: slot.hour, minute: 0 ), repeats: true )
            center.add ( UNNotificationRequest ( identifier: slot.id, content: content, trigger: trigger ) )
        }
    }
}

struct AngelusHourRow: View {
    @Binding var hours: String

    private var selected: Set<Int> {
        Set ( hours.split ( separator: "," ).compactMap { Int ( $0 ) } )
    }

    var body: some View {
        HStack ( spacing: 0 ) {
            ForEach ( AngelusReminder.slots ) { slot in
                let on = selected.contains ( slot.hour )
                Button {
                    var next = selected
                    if on { next.remove ( slot.hour ) } else { next.insert ( slot.hour ) }
                    hours = [ 6, 12, 18 ].filter { next.contains ( $0 ) }.map ( String.init ).joined ( separator: "," )
                    AngelusReminder.sync ( on: true, hours: hours ) { _ in }
                } label: {
                    VStack ( spacing: 6 ) {
                        Text ( slot.title )
                            .font ( .subheadline )
                        Image ( systemName: on ? "checkmark.square.fill" : "square" )
                            .font ( .title3 )
                    }
                    .frame ( maxWidth: .infinity )
                    .foregroundStyle ( on ? Color.accentColor : Color.secondary )
                }
                .buttonStyle ( .plain )
                .accessibilityLabel ( slot.title )
                .accessibilityAddTraits ( on ? .isSelected : [ ] )
            }
        }
        .accessibilityElement ( children: .contain )
    }
}
