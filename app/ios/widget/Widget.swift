//
//  CalendarWidget.swift
//  ordo-1962-widget
//
//  Created by Matthew Frankland on 10/06/2023.
//

import WidgetKit
import SwiftUI

// MARK: - Timeline Provider

struct Provider: TimelineProvider {
    func placeholder ( in context: Context ) -> SimpleEntry {
        .gallery
    }

    func getSnapshot ( in context: Context, completion: @escaping ( SimpleEntry ) -> Void ) {
        if context.isPreview {
            completion ( .gallery )
            return
        }
        Task {
            completion ( SimpleEntry ( date: .now, day: await fetchToday ( ) ) )
        }
    }

    func getTimeline ( in context: Context, completion: @escaping ( Timeline<SimpleEntry> ) -> Void ) {
        Task {
            let day = await fetchToday ( )
            let entry = SimpleEntry ( date: .now, day: day )
            // Refresh at midnight so the widget updates to the new day automatically
            let midnight = Calendar.current.startOfDay ( for: Date ( timeIntervalSinceNow: 86400 ) )
            completion ( Timeline ( entries: [ entry ], policy: .after ( midnight ) ) )
        }
    }

    private func fetchToday ( ) async -> OrdoDay? {
        let activeData = await ActiveData ( )
        let api = API ( activeData: activeData )
        do {
            let current = CurrentYear ( )
            let data = try await api.FetchOrdo ( year: String ( current ) )
            return data.getDay ( month: CurrentMonth ( ), day: CurrentDay ( ) )
        } catch {
            print ( "Widget local fetch failed: \(error)" )
            return nil
        }
    }
}

// MARK: - Entry

struct SimpleEntry: TimelineEntry {
    let date: Date
    let day: OrdoDay?

    var feast: CelebrationData { day?.celebrations.first ?? CelebrationData ( ) }
    var isLoading: Bool { day == nil }
    var theme: LiturgicalTheme { day.map { LiturgicalTheme ( day: $0 ) } ?? LiturgicalTheme ( colors: "g" ) }
    var seasonTitle: String { day?.season.title ?? "" }
    var fast: String? { day?.fasting.first }
    var commemoration: String? { day?.celebrations.first?.commemorations.first?.title }

    /// Gaudete Sunday, so the widget gallery has a finished feast, colour, and class.
    static var gallery: SimpleEntry {
        let date = Calendar ( identifier: .gregorian ).date ( from: DateComponents ( year: 2026, month: 12, day: 13 ) ) ?? .now
        let day = OrdoDay (
            date: DateInfo ( weekday: "Sun", day: "13", month: "Dec", combined: "13 Dec 2026" ),
            celebrations: [ CelebrationData ( rank: 1, title: "III Sunday of Advent", colors: "p,v" ) ],
            season: SeasonData ( title: "Advent", colors: "v" )
        )
        return SimpleEntry ( date: date, day: day )
    }
}

// MARK: - Widget Views

struct SystemWidgetView: View {
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.widgetFamily) var family
    let entry: SimpleEntry

    private var mark: Color {
        ( colorScheme == .light && entry.theme.isWhite ) ? Color.primary : entry.theme.mark
    }

    private var background: Color {
        if family == .systemMedium {
            return Color ( uiColor: .systemBackground )
        }
        return ( colorScheme == .light && entry.theme.isWhite ) ? Color.white : entry.theme.accentSubtle
    }

    private var railText: Color {
        entry.theme.isWhite ? Color ( red: 0.28, green: 0.18, blue: 0.04 ) : .white
    }

    var body: some View {
        Group {
            if family == .systemMedium {
                medium
            } else {
                small
            }
        }
        .frame ( maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading )
        .padding ( family == .systemMedium ? 0 : 14 )
        .containerBackground ( background, for: .widget )
    }

    private var small: some View {
        VStack ( alignment: .leading, spacing: 6 ) {
            Text ( entry.date.formatted ( .dateTime.weekday ( .abbreviated ).day ( ).month ( .abbreviated ) ).uppercased ( ) )
                .font ( .system ( size: 10, weight: .bold, design: .serif ) )
                .foregroundStyle ( mark )
                .tracking ( 1.2 )
            Divider ( )
                .background ( mark.opacity ( 0.25 ) )
            Text ( entry.feast.title )
                .font ( .system ( size: 13, weight: .semibold, design: .serif ) )
                .foregroundStyle ( .primary )
                .lineLimit ( 3 )
                .redacted ( reason: entry.isLoading ? .placeholder : [ ] )
            Spacer ( minLength: 0 )
            Text ( "CLASS \(entry.feast.rank)" )
                .font ( .system ( size: 10, weight: .bold, design: .serif ) )
                .foregroundStyle ( mark )
                .redacted ( reason: entry.isLoading ? .placeholder : [ ] )
        }
    }

    private var medium: some View {
        HStack ( spacing: 0 ) {
            VStack ( alignment: .leading, spacing: 0 ) {
                Text ( entry.date.formatted ( .dateTime.weekday ( .abbreviated ) ).uppercased ( ) )
                    .font ( .system ( size: 11, weight: .bold, design: .serif ) )
                    .tracking ( 1.2 )
                Text ( entry.date.formatted ( .dateTime.day ( ) ) )
                    .font ( .system ( size: 32, weight: .semibold, design: .serif ) )
                Text ( entry.date.formatted ( .dateTime.month ( .abbreviated ) ).uppercased ( ) )
                    .font ( .system ( size: 11, weight: .bold, design: .serif ) )
                    .tracking ( 1.2 )
                Spacer ( minLength: 0 )
            }
            .foregroundStyle ( railText )
            .padding ( .horizontal, 12 )
            .padding ( .vertical, 12 )
            .frame ( width: 84 )
            .frame ( maxHeight: .infinity, alignment: .topLeading )
            .background ( entry.theme.mark )

            VStack ( alignment: .leading, spacing: 5 ) {
                Text ( entry.feast.title )
                    .font ( .system ( size: 17, weight: .semibold, design: .serif ) )
                    .foregroundStyle ( .primary )
                    .lineLimit ( 2 )
                    .redacted ( reason: entry.isLoading ? .placeholder : [ ] )
                if !entry.seasonTitle.isEmpty {
                    Text ( entry.seasonTitle )
                        .font ( .system ( size: 13, design: .serif ) )
                        .foregroundStyle ( .secondary )
                        .redacted ( reason: entry.isLoading ? .placeholder : [ ] )
                }
                if let commemoration = entry.commemoration, !commemoration.isEmpty {
                    Text ( commemoration )
                        .font ( .system ( size: 12, design: .serif ) )
                        .foregroundStyle ( .secondary )
                        .lineLimit ( 1 )
                        .redacted ( reason: entry.isLoading ? .placeholder : [ ] )
                }
                Spacer ( minLength: 0 )
                HStack ( spacing: 8 ) {
                    Text ( "CLASS \(entry.feast.rank)" )
                        .font ( .system ( size: 10, weight: .bold, design: .serif ) )
                        .foregroundStyle ( mark )
                    if let fast = entry.fast, !fast.isEmpty {
                        Text ( fast )
                            .font ( .system ( size: 10, weight: .medium, design: .serif ) )
                            .foregroundStyle ( mark )
                            .lineLimit ( 1 )
                    }
                }
                .redacted ( reason: entry.isLoading ? .placeholder : [ ] )
            }
            .padding ( 14 )
            .frame ( maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading )
        }
    }
}

struct RectangularWidgetView: View {
    let entry: SimpleEntry

    var body: some View {
        VStack ( alignment: .leading, spacing: 2 ) {
            Text ( entry.date.formatted ( .dateTime.weekday ( .abbreviated ).day ( ).month ( .abbreviated ) ).uppercased ( ) )
                .font ( .caption2 )
                .foregroundStyle ( entry.theme.mark )
            Text ( entry.feast.title )
                .font ( .system ( .caption, design: .serif ) )
                .fontWeight ( .semibold )
                .lineLimit ( 2 )
                .redacted ( reason: entry.isLoading ? .placeholder : [ ] )
            Text ( "Class \(entry.feast.rank)" )
                .font ( .caption2 )
                .foregroundStyle ( .secondary )
                .redacted ( reason: entry.isLoading ? .placeholder : [ ] )
        }
        .frame ( maxWidth: .infinity, alignment: .leading )
        .containerBackground ( .clear, for: .widget )
    }
}

struct InlineWidgetView: View {
    let entry: SimpleEntry

    var body: some View {
        Text ( "\(entry.date.formatted ( .dateTime.day ( ).month ( .abbreviated ) ) )  \(entry.feast.title)" )
            .font ( .system ( .caption2, design: .serif ) )
            .redacted ( reason: entry.isLoading ? .placeholder : [ ] )
            .containerBackground ( .clear, for: .widget )
    }
}

struct CircularWidgetView: View {
    let entry: SimpleEntry

    var body: some View {
        ZStack {
            AccessoryWidgetBackground ( )
            VStack ( spacing: 0 ) {
                Text ( entry.date.formatted ( .dateTime.day ( ) ) )
                    .font ( .system ( size: 18, weight: .semibold, design: .serif ) )
                Text ( entry.date.formatted ( .dateTime.month ( .abbreviated ) ).uppercased ( ) )
                    .font ( .system ( size: 8, weight: .bold, design: .serif ) )
            }
            .foregroundStyle ( entry.theme.mark )
        }
        .containerBackground ( .clear, for: .widget )
    }
}

// MARK: - Entry Router

struct EntryView: View {
    @Environment( \.widgetFamily ) var family
    let entry: SimpleEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryRectangular:
                RectangularWidgetView ( entry: entry )
            case .accessoryInline:
                InlineWidgetView ( entry: entry )
            case .accessoryCircular:
                CircularWidgetView ( entry: entry )
            default:
                SystemWidgetView ( entry: entry )
            }
        }
        .widgetURL ( entry.day.flatMap { OrdoLink.url ( id: $0.date.combined ) } )
    }
}

// MARK: - Widget Declaration

struct CalendarWidget: Widget {
    let kind: String = "CalendarWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration ( kind: kind, provider: Provider ( ) ) { entry in
            EntryView ( entry: entry )
        }
        .supportedFamilies ( [ .systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline, .accessoryCircular ] )
        .configurationDisplayName ( "Liturgical Calendar" )
        .description ( "Today's feast from the 1962 Roman Rite." )
        .contentMarginsDisabled ( )
    }
}

@main
struct OrdoWidget: WidgetBundle {
    var body: some Widget {
        CalendarWidget ( )
    }
}
