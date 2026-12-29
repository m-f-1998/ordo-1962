//
//  TodayMassReminder.swift
//  ordo-1962
//

import SwiftUI
import UserNotifications
import BackgroundTasks

enum RetiredFastingNotice {
    static func clear ( ) {
        let center = UNUserNotificationCenter.current ( )
        center.removePendingNotificationRequests ( withIdentifiers: [ "Fasting_Notification" ] )
        center.removeDeliveredNotifications ( withIdentifiers: [ "Fasting_Notification" ] )
        #if !targetEnvironment(simulator)
        BGTaskScheduler.shared.cancel ( taskRequestWithIdentifier: "com.mfrankland.ordo1962.fasting" )
        #endif
    }
}

enum TodayMassScheduler {
    static let enabledKey = "today_mass_enabled"
    static let hourKey = "today_mass_hour"
    static let minuteKey = "today_mass_minute"

    @MainActor
    static func refresh ( using activeData: ActiveData ) {
        let center = UNUserNotificationCenter.current ( )
        let identifiers = ( 0..<30 ).map { "TodayMass-\( $0 )" }
        center.removePendingNotificationRequests ( withIdentifiers: identifiers )
        guard UserDefaults.standard.bool ( forKey: enabledKey ) else { return }
        center.getNotificationSettings { settings in
            let allowed = settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional
                || settings.authorizationStatus == .ephemeral
            guard allowed else { return }
            let hour = UserDefaults.standard.object ( forKey: hourKey ) as? Int ?? 7
            let minute = UserDefaults.standard.object ( forKey: minuteKey ) as? Int ?? 0
            Task { @MainActor in
                schedule ( using: activeData, hour: hour, minute: minute )
            }
        }
    }

    @MainActor
    private static func schedule ( using activeData: ActiveData, hour: Int, minute: Int ) {
        let center = UNUserNotificationCenter.current ( )
        let calendar = Calendar.current
        let now = Date ( )
        let start = calendar.startOfDay ( for: now )
        for offset in 0..<30 {
            guard let day = calendar.date ( byAdding: .day, value: offset, to: start ) else { continue }
            var parts = calendar.dateComponents ( [ .year, .month, .day ], from: day )
            parts.hour = hour
            parts.minute = minute
            guard let fire = calendar.date ( from: parts ), fire > now else { continue }
            let year = parts.year ?? CurrentYear ( )
            let monthIndex = ( parts.month ?? 1 ) - 1
            guard monthIndex >= 0, monthIndex < calendar.shortMonthSymbols.count else { continue }
            let ordoDay = activeData.GetYear ( year: year )?.getDay ( month: calendar.shortMonthSymbols [ monthIndex ], day: parts.day ?? 1 )
            guard let feast = ordoDay?.celebrations.first, !feast.title.contains ( "*" ), !feast.title.isEmpty else { continue }
            let content = UNMutableNotificationContent ( )
            content.title = feast.title
            var body = "Class \(feast.rank)"
            if let fasting = ordoDay?.fasting, !fasting.isEmpty {
                body += ". " + fasting.joined ( separator: ", " )
            }
            content.body = body
            content.sound = .default
            let trigger = UNCalendarNotificationTrigger ( dateMatching: parts, repeats: false )
            center.add ( UNNotificationRequest ( identifier: "TodayMass-\(offset)", content: content, trigger: trigger ) )
        }
    }
}

struct TodayMassReminder: View {
    @Environment(ActiveData.self) private var activeData
    @AppStorage(TodayMassScheduler.enabledKey) private var enabled = false
    @AppStorage(TodayMassScheduler.hourKey) private var hour = 7
    @AppStorage(TodayMassScheduler.minuteKey) private var minute = 0

    var body: some View {
        Toggle ( "Morning reminder", isOn: $enabled )
            .onChange ( of: enabled ) { _, on in
                if on {
                    requestAccess { granted in
                        if granted {
                            TodayMassScheduler.refresh ( using: activeData )
                        } else {
                            enabled = false
                        }
                    }
                } else {
                    TodayMassScheduler.refresh ( using: activeData )
                }
            }
        if enabled {
            DatePicker ( "Time", selection: time, displayedComponents: .hourAndMinute )
                .datePickerStyle ( .compact )
                .onChange ( of: hour ) { _, _ in
                    TodayMassScheduler.refresh ( using: activeData )
                }
                .onChange ( of: minute ) { _, _ in
                    TodayMassScheduler.refresh ( using: activeData )
                }
        }
    }

    private var time: Binding<Date> {
        Binding (
            get: {
                Calendar.current.date ( from: DateComponents ( hour: hour, minute: minute ) ) ?? .now
            },
            set: { new in
                hour = Calendar.current.component ( .hour, from: new )
                minute = Calendar.current.component ( .minute, from: new )
            }
        )
    }

    private func requestAccess ( result: @escaping ( Bool ) -> Void ) {
        let center = UNUserNotificationCenter.current ( )
        center.getNotificationSettings { previous in
            let notDetermined = previous.authorizationStatus == .notDetermined
            center.requestAuthorization ( options: [ .alert, .badge, .sound ] ) { granted, _ in
                if granted {
                    DispatchQueue.main.async { result ( true ) }
                } else {
                    if !notDetermined, let settings = URL ( string: UIApplication.openNotificationSettingsURLString ) {
                        DispatchQueue.main.async { UIApplication.shared.open ( settings ) }
                    }
                    DispatchQueue.main.async { result ( false ) }
                }
            }
        }
    }
}
