//
//  DateView.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 26/05/2023.
//

import SwiftUI

private let todayString: String = {
    let formatter = DateFormatter ( )
    formatter.locale = Locale ( identifier: "en_GB" )
    formatter.dateFormat = "dd MMM yyyy"
    return formatter.string ( from: .now )
} ( )

struct DisplayDate: View {
    @Environment(ActiveData.self) var activeData

    let day, date, month: String
    var today: Bool = false

    init ( date: DateInfo ) {
        self.day = date.weekday
        self.date = date.day
        self.month = date.month
        self.today = ( date.combined == todayString )
    }

    private var theme: LiturgicalTheme {
        if today, let day = activeData.GetYear ( )?.getDay ( month: CurrentMonth ( ), day: CurrentDay ( ) ) {
            return LiturgicalTheme ( day: day )
        }
        return LiturgicalTheme ( colors: "g" )
    }

    var body: some View {
        VStack ( spacing: 2 ) {
            Text ( today ? "Today" : self.day )
                .font ( .system ( size: 11, weight: today ? .semibold : .regular ) )
                .foregroundStyle ( Color.secondary )
            Text ( self.date )
                .font ( .system ( size: 22, weight: .bold ) )
                .foregroundStyle ( .primary )
            Text ( self.month )
                .font ( .system ( size: 11 ) )
                .foregroundStyle ( Color.secondary )
        }
            .frame ( maxWidth: 52, maxHeight: .infinity )
            .padding ( .vertical, 6 )
            .multilineTextAlignment ( .center )
            .background ( today ? theme.mark.opacity ( 0.14 ) : Color.clear )
            .clipShape ( RoundedRectangle ( cornerRadius: 8 ) )
            .overlay (
                RoundedRectangle ( cornerRadius: 8 )
                    .stroke ( today ? theme.mark.opacity ( 0.85 ) : Color.clear, lineWidth: 1.5 )
            )
    }
}
