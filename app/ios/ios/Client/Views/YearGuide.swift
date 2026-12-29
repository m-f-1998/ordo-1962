//
//  YearGuide.swift
//  ordo-1962
//

import SwiftUI

struct YearGuide: View {
    @Environment(ActiveData.self) private var activeData
    @State private var year: Int = CurrentYear ( )

    private let firstYear = 2023
    private let lastYear = 2123

    var body: some View {
        List {
            Section {
                HStack ( spacing: 18 ) {
                    Button {
                        year = max ( firstYear, year - 1 )
                    } label: {
                        Image ( systemName: "chevron.left" )
                    }
                    .disabled ( year <= firstYear )
                    .accessibilityLabel ( "Previous year" )

                    Text ( verbatim: String ( year ) )
                        .font ( .headline.monospacedDigit ( ) )
                        .frame ( maxWidth: .infinity )

                    Button {
                        year = min ( lastYear, year + 1 )
                    } label: {
                        Image ( systemName: "chevron.right" )
                    }
                    .disabled ( year >= lastYear )
                    .accessibilityLabel ( "Next year" )
                }
                .buttonStyle ( .plain )
                .foregroundStyle ( .primary )
            }
            Section {
                NavigationLink {
                    EpiphanyProclamationPage ( year: year )
                } label: {
                    Text ( "Epiphany proclamation" )
                }
                NavigationLink {
                    MoveableFeastsPage ( year: year )
                } label: {
                    Text ( "Moveable feasts" )
                }
                NavigationLink {
                    VestmentsPage ( year: year )
                } label: {
                    Text ( "Vestments" )
                }
                NavigationLink {
                    FastingDaysPage ( year: year )
                } label: {
                    Text ( "Fasting days" )
                }
                if !YearPages.notes ( year: year, activeData: activeData ).isEmpty {
                    NavigationLink {
                        YearNotesPage ( year: year )
                    } label: {
                        Text ( "Rubrics" )
                    }
                }
            }
        }
        .navigationTitle ( "This year" )
        .navigationBarTitleDisplayMode ( .inline )
    }
}

private struct EpiphanyProclamationPage: View {
    @Environment(ActiveData.self) private var activeData
    @Environment(TabStateHandler.self) private var tabState
    let year: Int

    private var days: [ OrdoDay ] {
        YearPages.days ( year: year, activeData: activeData )
    }

    private var announced: [ ( name: String, day: OrdoDay ) ] {
        YearPages.proclamationFinders.compactMap { finder in
            guard let day = days.first ( where: { finder.match ( $0 ) } ) else { return nil }
            return ( finder.name, day )
        }
    }

    var body: some View {
        ScrollView ( .vertical, showsIndicators: false ) {
            VStack ( alignment: .leading, spacing: 14 ) {
                VStack ( alignment: .leading, spacing: 0 ) {
                    Text ( "THE DAYS" )
                        .font ( .system ( size: 12, weight: .bold ) )
                        .foregroundStyle ( Color ( red: 0.65, green: 0.08, blue: 0.08 ) )
                        .tracking ( 1.1 )
                        .padding ( .bottom, 8 )
                    ForEach ( announced, id: \.day.id ) { item in
                        Button {
                            YearPages.open ( item.day, tabState: tabState )
                        } label: {
                            HStack {
                                Text ( item.name )
                                    .font ( .body )
                                    .foregroundStyle ( .primary )
                                Spacer ( )
                                Text ( YearPages.pretty ( item.day ) )
                                    .font ( .body )
                                    .foregroundStyle ( .secondary )
                                Image ( systemName: "chevron.right" )
                                    .font ( .caption.weight ( .semibold ) )
                                    .foregroundStyle ( .tertiary )
                            }
                            .padding ( .vertical, 10 )
                        }
                        .buttonStyle ( .plain )
                    }
                }
                .padding ( 16 )
                .frame ( maxWidth: .infinity, alignment: .leading )
                .background ( Color ( .secondarySystemGroupedBackground ) )
                .clipShape ( RoundedRectangle ( cornerRadius: 16 ) )
                Text ( "English and Latin translations" )
                    .font ( .footnote )
                    .foregroundStyle ( .tertiary )
                    .padding ( .horizontal, 4 )
                proclamationBlock ( title: "Latin", text: latinText )
                proclamationBlock ( title: "English", text: englishText )
            }
            .padding ( .horizontal, 16 )
            .padding ( .top, 18 )
            .padding ( .bottom, 28 )
        }
        .background ( Color ( .systemGroupedBackground ) )
        .navigationTitle ( "Epiphany proclamation" )
        .navigationBarTitleDisplayMode ( .inline )
    }

    private func proclamationBlock ( title: String, text: String ) -> some View {
        VStack ( alignment: .leading, spacing: 10 ) {
            Text ( title.uppercased ( ) )
                .font ( .system ( size: 12, weight: .bold ) )
                .foregroundStyle ( Color ( red: 0.65, green: 0.08, blue: 0.08 ) )
                .tracking ( 1.1 )
            Text ( text )
                .font ( .body )
                .lineSpacing ( 4 )
                .frame ( maxWidth: .infinity, alignment: .leading )
        }
        .padding ( 16 )
        .frame ( maxWidth: .infinity, alignment: .leading )
        .background ( Color ( .secondarySystemGroupedBackground ) )
        .clipShape ( RoundedRectangle ( cornerRadius: 16 ) )
    }

    private var latinText: String {
        var lines = [
            "Noveritis, fratres carissimi, quod annuente Dei misericordia, sicut de Nativitate Domini nostri Jesu Christi gavisi sumus, ita et de Resurrectione ejusdem Salvatoris nostri gaudium vobis annuntiamus."
        ]
        if let day = day ( named: "Septuagesima Sunday" ) {
            lines.append ( "Die \(YearPages.latinDay ( day )) erit Dominica in Septuagesima." )
        }
        if let day = day ( named: "Ash Wednesday" ) {
            lines.append ( "\(YearPages.latinDayNominative ( day )) dies Cinerum, et initium jejunii sacratissimae Quadragesimae." )
        }
        if let day = day ( named: "Easter Sunday" ) {
            lines.append ( "\(YearPages.latinDayNominative ( day )) sanctum Pascha Domini nostri Jesu Christi cum gaudio celebrabitis." )
        }
        if let day = day ( named: "Ascension of the Lord" ) {
            lines.append ( "Die \(YearPages.latinDay ( day )) erit Ascensio Domini nostri Jesu Christi." )
        }
        if let day = day ( named: "Pentecost Sunday" ) {
            lines.append ( "Die \(YearPages.latinDay ( day )) festum Pentecostes." )
        }
        if let day = day ( named: "Corpus Christi" ) {
            lines.append ( "Die \(YearPages.latinDay ( day )) festum sacratissimi Corporis Christi." )
        }
        if let day = day ( named: "I Sunday of Advent" ) {
            lines.append ( "Die \(YearPages.latinDay ( day )) Dominica prima Adventus Domini nostri Jesu Christi, cui est honor et gloria in saecula saeculorum. Amen." )
        }
        return lines.joined ( separator: "\n\n" )
    }

    private var englishText: String {
        var lines = [
            "Know, dearly beloved brethren, that by the mercy of God, as we have rejoiced in the Nativity of our Lord Jesus Christ, so we announce to you the joy of the Resurrection of the same our Saviour."
        ]
        if let day = day ( named: "Septuagesima Sunday" ) {
            lines.append ( "Septuagesima Sunday will be on \(YearPages.spokenDate ( day ))." )
        }
        if let day = day ( named: "Ash Wednesday" ) {
            lines.append ( "Ash Wednesday, and the beginning of the fast of Lent, will be on \(YearPages.spokenDate ( day ))." )
        }
        if let day = day ( named: "Easter Sunday" ) {
            lines.append ( "On \(YearPages.spokenDate ( day )) we shall celebrate with joy the holy Pasch of our Lord Jesus Christ." )
        }
        if let day = day ( named: "Ascension of the Lord" ) {
            lines.append ( "The Ascension of our Lord Jesus Christ will be on \(YearPages.spokenDate ( day ))." )
        }
        if let day = day ( named: "Pentecost Sunday" ) {
            lines.append ( "The feast of Pentecost will be on \(YearPages.spokenDate ( day ))." )
        }
        if let day = day ( named: "Corpus Christi" ) {
            lines.append ( "The feast of Corpus Christi will be on \(YearPages.spokenDate ( day ))." )
        }
        if let day = day ( named: "I Sunday of Advent" ) {
            lines.append ( "On \(YearPages.spokenDate ( day )) will be the first Sunday of Advent of our Lord Jesus Christ, to whom are honour and glory for ever and ever. Amen." )
        }
        return lines.joined ( separator: "\n\n" )
    }

    private func day ( named title: String ) -> OrdoDay? {
        days.first { $0.celebrations.first?.title == title }
    }
}

private struct MoveableFeastsPage: View {
    @Environment(ActiveData.self) private var activeData
    @Environment(TabStateHandler.self) private var tabState
    let year: Int

    private var days: [ OrdoDay ] {
        YearPages.days ( year: year, activeData: activeData )
    }

    var body: some View {
        List {
            Section {
                NavigationLink {
                    EpiphanyProclamationPage ( year: year )
                } label: {
                    Text ( "Epiphany proclamation" )
                }
            }
            Section ( "The feasts" ) {
                ForEach ( YearPages.feastFinders, id: \.name ) { finder in
                    if let day = days.first ( where: { finder.match ( $0 ) } ) {
                        dayButton ( title: finder.name, day: day )
                    }
                }
            }
            Section ( "Ember weeks" ) {
                let ember = days.filter { $0.celebrations.first?.title.hasPrefix ( "Ember" ) == true }
                ForEach ( YearPages.emberGroups ( ember ), id: \.name ) { group in
                    Text ( group.name )
                        .font ( .subheadline.weight ( .semibold ) )
                    ForEach ( group.days ) { day in
                        dayButton ( title: day.celebrations.first?.title ?? "Ember day", day: day )
                    }
                }
            }
        }
        .navigationTitle ( "Moveable feasts" )
        .navigationBarTitleDisplayMode ( .inline )
    }

    private func dayButton ( title: String, day: OrdoDay ) -> some View {
        Button {
            YearPages.open ( day, tabState: tabState )
        } label: {
            HStack {
                Text ( title )
                    .foregroundStyle ( .primary )
                Spacer ( )
                Text ( YearPages.pretty ( day ) )
                    .foregroundStyle ( .secondary )
            }
        }
        .buttonStyle ( .plain )
    }
}

private struct VestmentsPage: View {
    @Environment(ActiveData.self) private var activeData
    @Environment(TabStateHandler.self) private var tabState
    let year: Int

    private var months: [ [ OrdoDay ] ] {
        activeData.GetYear ( year: year )?.ordo ?? [ ]
    }

    var body: some View {
        ScrollView ( .vertical, showsIndicators: false ) {
            VStack ( alignment: .leading, spacing: 18 ) {
                ForEach ( Array ( months.enumerated ( ) ), id: \.offset ) { _, month in
                    if let name = month.first?.date.month {
                        VStack ( alignment: .leading, spacing: 8 ) {
                            Text ( name )
                                .font ( .subheadline.weight ( .semibold ) )
                                .foregroundStyle ( .secondary )
                            vestmentMonth ( month )
                        }
                    }
                }
            }
            .padding ( 16 )
        }
        .navigationTitle ( "Vestments" )
        .navigationBarTitleDisplayMode ( .inline )
    }

    private func vestmentMonth ( _ month: [ OrdoDay ] ) -> some View {
        let names = [ "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" ]
        let blanks = names.firstIndex ( of: month.first?.date.weekday ?? "Mon" ) ?? 0
        let columns = Array ( repeating: GridItem ( .flexible ( ), spacing: 6 ), count: 7 )
        return LazyVGrid ( columns: columns, spacing: 6 ) {
            ForEach ( 0..<blanks, id: \.self ) { _ in
                Color.clear.frame ( height: 28 )
            }
            ForEach ( month ) { day in
                Button {
                    YearPages.open ( day, tabState: tabState )
                } label: {
                    YearPages.vestmentMark ( day )
                }
                .buttonStyle ( .plain )
                .accessibilityLabel ( "\(day.date.combined), \(day.celebrations.first?.title ?? "")" )
            }
        }
    }
}

private struct FastingDaysPage: View {
    @Environment(ActiveData.self) private var activeData
    @Environment(TabStateHandler.self) private var tabState
    let year: Int

    private var months: [ [ OrdoDay ] ] {
        activeData.GetYear ( year: year )?.ordo ?? [ ]
    }

    var body: some View {
        List {
            ForEach ( Array ( months.enumerated ( ) ), id: \.offset ) { _, month in
                let fasting = month.filter { !$0.fasting.isEmpty }
                if !fasting.isEmpty, let title = fasting.first?.date.month {
                    Section ( title ) {
                        ForEach ( fasting ) { day in
                            Button {
                                YearPages.open ( day, tabState: tabState )
                            } label: {
                                HStack ( alignment: .firstTextBaseline ) {
                                    VStack ( alignment: .leading, spacing: 2 ) {
                                        Text ( YearPages.pretty ( day ) )
                                            .foregroundStyle ( .primary )
                                        if let feast = day.celebrations.first?.title, !feast.isEmpty {
                                            Text ( feast )
                                                .font ( .subheadline )
                                                .foregroundStyle ( .secondary )
                                        }
                                    }
                                    Spacer ( minLength: 12 )
                                    Text ( day.fasting.joined ( separator: ", " ) )
                                        .foregroundStyle ( .secondary )
                                        .multilineTextAlignment ( .trailing )
                                }
                            }
                            .buttonStyle ( .plain )
                        }
                    }
                }
            }
        }
        .navigationTitle ( "Fasting days" )
        .navigationBarTitleDisplayMode ( .inline )
    }
}

private struct YearNotesPage: View {
    @Environment(ActiveData.self) private var activeData
    @Environment(TabStateHandler.self) private var tabState
    let year: Int

    private var notes: [ ( OrdoDay, String ) ] {
        YearPages.notes ( year: year, activeData: activeData )
    }

    var body: some View {
        List {
            Section {
                Text ( "A few days already carry a longer note, such as All Souls or a Sunday resumed after Epiphany. The note is the one stored with that day." )
                    .font ( .subheadline )
                    .foregroundStyle ( .secondary )
            }
            if notes.isEmpty {
                Text ( "This year has none of those notes." )
                    .foregroundStyle ( .secondary )
            } else {
                ForEach ( notes, id: \.0.id ) { item in
                    Button {
                        YearPages.open ( item.0, tabState: tabState )
                    } label: {
                        VStack ( alignment: .leading, spacing: 4 ) {
                            Text ( item.0.celebrations.first?.title ?? YearPages.pretty ( item.0 ) )
                                .foregroundStyle ( .primary )
                            Text ( item.1 )
                                .font ( .subheadline )
                                .foregroundStyle ( .secondary )
                                .multilineTextAlignment ( .leading )
                        }
                    }
                    .buttonStyle ( .plain )
                }
            }
        }
        .navigationTitle ( "Rubrics" )
        .navigationBarTitleDisplayMode ( .inline )
    }
}

@MainActor
private enum YearPages {
    struct EmberGroup {
        let name: String
        let days: [ OrdoDay ]
    }

    struct FeastFinder {
        let name: String
        let spoken: String
        let match: ( OrdoDay ) -> Bool
    }

    static let proclamationFinders: [ FeastFinder ] = [
        FeastFinder ( name: "Septuagesima Sunday", spoken: "Septuagesima", match: { $0.celebrations.first?.title == "Septuagesima Sunday" } ),
        FeastFinder ( name: "Ash Wednesday", spoken: "Ash Wednesday", match: { $0.celebrations.first?.title == "Ash Wednesday" } ),
        FeastFinder ( name: "Easter Sunday", spoken: "Easter", match: { $0.celebrations.first?.title == "Easter Sunday" } ),
        FeastFinder ( name: "Ascension", spoken: "The Ascension", match: { $0.celebrations.first?.title == "Ascension of the Lord" } ),
        FeastFinder ( name: "Pentecost", spoken: "Pentecost", match: { $0.celebrations.first?.title == "Pentecost Sunday" } ),
        FeastFinder ( name: "Corpus Christi", spoken: "Corpus Christi", match: { $0.celebrations.first?.title == "Corpus Christi" } ),
        FeastFinder ( name: "First Sunday of Advent", spoken: "The first Sunday of Advent", match: { $0.celebrations.first?.title == "I Sunday of Advent" } )
    ]

    static let feastFinders: [ FeastFinder ] = [
        FeastFinder ( name: "Septuagesima", spoken: "Septuagesima", match: { $0.celebrations.first?.title == "Septuagesima Sunday" } ),
        FeastFinder ( name: "Ash Wednesday", spoken: "Ash Wednesday", match: { $0.celebrations.first?.title == "Ash Wednesday" } ),
        FeastFinder ( name: "Palm Sunday", spoken: "Palm Sunday", match: { $0.celebrations.first?.title == "Palm Sunday" } ),
        FeastFinder ( name: "Good Friday", spoken: "Good Friday", match: { $0.celebrations.first?.title == "Good Friday" } ),
        FeastFinder ( name: "Easter", spoken: "Easter", match: { $0.celebrations.first?.title == "Easter Sunday" } ),
        FeastFinder ( name: "The Ascension", spoken: "The Ascension", match: { $0.celebrations.first?.title == "Ascension of the Lord" } ),
        FeastFinder ( name: "Pentecost", spoken: "Pentecost", match: { $0.celebrations.first?.title == "Pentecost Sunday" } ),
        FeastFinder ( name: "Corpus Christi", spoken: "Corpus Christi", match: { $0.celebrations.first?.title == "Corpus Christi" } ),
        FeastFinder ( name: "Christ the King", spoken: "Christ the King", match: { $0.celebrations.first?.title == "Christ the King" } ),
        FeastFinder ( name: "First Sunday of Advent", spoken: "The first Sunday of Advent", match: { $0.celebrations.first?.title == "I Sunday of Advent" } )
    ]

    static func days ( year: Int, activeData: ActiveData ) -> [ OrdoDay ] {
        activeData.GetYear ( year: year )?.ordo.flatMap { $0 } ?? [ ]
    }

    static func open ( _ day: OrdoDay, tabState: TabStateHandler ) {
        tabState.selected = TabService.ordo.rawValue
        tabState.openDayID = nil
        tabState.openDayID = day.date.combined
    }

    static func pretty ( _ day: OrdoDay ) -> String {
        let parser = DateFormatter ( )
        parser.locale = Locale ( identifier: "en_GB" )
        parser.dateFormat = "dd MMM yyyy"
        guard let date = parser.date ( from: day.date.combined ) else { return day.date.combined }
        let out = DateFormatter ( )
        out.locale = Locale ( identifier: "en_GB" )
        out.dateFormat = "d MMMM"
        return out.string ( from: date )
    }

    static func spokenDate ( _ day: OrdoDay ) -> String {
        pretty ( day )
    }

    static func latinDay ( _ day: OrdoDay ) -> String {
        "\(latinOrdinal ( day )) \(latinMonth ( day ))"
    }

    static func latinDayNominative ( _ day: OrdoDay ) -> String {
        "\(latinOrdinal ( day ).capitalized) \(latinMonth ( day ))"
    }

    private static func latinMonth ( _ day: OrdoDay ) -> String {
        switch day.date.month {
        case "Jan": return "Januarii"
        case "Feb": return "Februarii"
        case "Mar": return "Martii"
        case "Apr": return "Aprilis"
        case "May": return "Maii"
        case "Jun": return "Junii"
        case "Jul": return "Julii"
        case "Aug": return "Augusti"
        case "Sep", "Sept": return "Septembris"
        case "Oct": return "Octobris"
        case "Nov": return "Novembris"
        case "Dec": return "Decembris"
        default: return day.date.month
        }
    }

    private static func latinOrdinal ( _ day: OrdoDay ) -> String {
        let number = Int ( day.date.day ) ?? 0
        let ordinals = [
            "", "prima", "secunda", "tertia", "quarta", "quinta", "sexta", "septima", "octava", "nona", "decima",
            "undecima", "duodecima", "tertia decima", "quarta decima", "quinta decima", "sexta decima", "septima decima",
            "duodevicesima", "undevicesima", "vicesima", "vicesima prima", "vicesima secunda", "vicesima tertia",
            "vicesima quarta", "vicesima quinta", "vicesima sexta", "vicesima septima", "duodetricesima",
            "undetricesima", "tricesima", "tricesima prima"
        ]
        guard ordinals.indices.contains ( number ) else { return day.date.day }
        return ordinals [ number ]
    }

    static func notes ( year: Int, activeData: ActiveData ) -> [ ( OrdoDay, String ) ] {
        days ( year: year, activeData: activeData ).compactMap { day in
            let lines = day.celebrations.flatMap { celebration in
                celebration.options
                    .components ( separatedBy: .newlines )
                    .map { $0.trimmingCharacters ( in: .whitespacesAndNewlines ) }
                    .filter { !$0.isEmpty }
                    .dropFirst ( )
            }
            let note = lines.filter { $0.count > 40 }.joined ( separator: "\n" )
            guard !note.isEmpty else { return nil }
            return ( day, note )
        }
    }

    static func emberGroups ( _ ember: [ OrdoDay ] ) -> [ EmberGroup ] {
        let order = [ "Lent", "Pentecost", "September", "Advent" ]
        return order.compactMap { name in
            let matched = ember.filter { $0.celebrations.first?.title.contains ( name ) == true }
            guard !matched.isEmpty else { return nil }
            return EmberGroup ( name: name, days: matched )
        }
    }

    static func vestmentMark ( _ day: OrdoDay ) -> some View {
        let colors = ( day.celebrations.first?.colors ?? day.season.colors )
            .split ( separator: "," )
            .map { String ( $0 ) }
        let code = colors.first ?? "g"
        let primary = LiturgicalTheme ( colors: code ).mark
        let secondary = colors.count > 1 ? LiturgicalTheme ( colors: colors [ 1 ] ).mark : nil
        let dayNumber = String ( Int ( day.date.day ) ?? 0 )
        let lightInk = code == "w" || code == "y"
        return ZStack {
            RoundedRectangle ( cornerRadius: 4 )
                .fill ( primary )
            if let secondary {
                HStack ( spacing: 0 ) {
                    Color.clear
                    secondary
                }
                .clipShape ( RoundedRectangle ( cornerRadius: 4 ) )
            }
            Text ( dayNumber )
                .font ( .system ( size: 9, weight: .semibold, design: .serif ) )
                .foregroundStyle ( lightInk ? Color.black.opacity ( 0.75 ) : Color.white )
        }
        .frame ( height: 28 )
        .overlay (
            RoundedRectangle ( cornerRadius: 4 )
                .stroke ( Color.secondary.opacity ( 0.35 ), lineWidth: code == "w" ? 0.5 : 0 )
        )
    }
}
