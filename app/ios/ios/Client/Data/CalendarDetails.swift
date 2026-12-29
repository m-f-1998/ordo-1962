//
//  Info.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 30/12/2023.
//

import Foundation

enum InfoBlock: Hashable {
    case heading ( String )
    case paragraph ( String )
    case bullets ( [ String ] )
    case license ( String )
}

struct InfoEssay: Identifiable, Hashable {
    let id: String
    let title: String
    let blocks: [ InfoBlock ]
}

let sourcesEssay = InfoEssay (
    id: "Sources",
    title: "Sources of the texts",
    blocks: [
        .heading ( "Latin" ),
        .paragraph ( "Latin of the Mass is from the Missale Romanum, 1962." ),
        .heading ( "English" ),
        .paragraph ( "English of the Mass is from the Divinum Officium propers, used under the MIT licence. This app does not claim them." ),
        .heading ( "Prayers" ),
        .paragraph ( "The prayers are shown in English, and in Latin where a Latin text is kept. This app does not claim them." ),
        .heading ( "Other languages" ),
        .paragraph ( "Other languages are translated on the device from the English. They are not a liturgical translation." ),
        .heading ( "The calendar" ),
        .paragraph ( "The notes on fasting, solemnities, certain places, prefaces, and votive Masses are written for this app. They are not texts of the Missal." ),
        .heading ( "The Epiphany proclamation" ),
        .paragraph ( "The Latin is the traditional proclamation. The English is a rendering of that proclamation for the year." ),
        .heading ( "This app" ),
        .paragraph ( "The software is © 2026 Matthew Frankland. The liturgical texts are not claimed." ),
        .heading ( "MIT licence" ),
        .license ( """
        MIT License

        Copyright (c) 2026 Divinum Officium

        Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

        The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

        THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
        """ )
    ]
)

let calendarEssays: [ InfoEssay ] = [
    InfoEssay (
        id: "Fasting",
        title: "Fasting and abstinence",
        blocks: [
            .heading ( "Complete abstinence" ),
            .bullets ( [
                "All Fridays of the year",
                "Ash Wednesday",
                "The Vigil of the Immaculate Conception",
                "The Vigil of Christmas"
            ] ),
            .heading ( "Partial abstinence" ),
            .bullets ( [
                "Ember Wednesdays and Saturdays",
                "The Vigil of Pentecost"
            ] ),
            .heading ( "Days of fast" ),
            .bullets ( [
                "All the weekdays of Lent",
                "Ember Days",
                "The Vigil of Pentecost"
            ] ),
            .heading ( "A vigil on a Sunday" ),
            .paragraph ( "When a vigil falls on a Sunday, the fast and abstinence of that vigil are dispensed for that year. They are not moved to the Saturday. On Christmas Eve, custom allows a double portion at the collation, the jejunium gaudiosum." ),
            .heading ( "The Vigil of the Immaculate Conception" ),
            .paragraph ( "In 1957 the fast and abstinence of the Vigil of the Assumption were moved to 7 December, the Vigil of the Immaculate Conception. That day remains a day of fasting and abstinence under the law in force in 1962. The Mass of that vigil had already been suppressed." )
        ]
    ),
    InfoEssay (
        id: "External Solemnities",
        title: "External solemnities",
        blocks: [
            .paragraph ( "In the 1962 Missal a feast keeps its own day. The Mass and the Office are not moved to another date. An external solemnity is a separate Mass of the feast, without the Office, when a reasonable number of the faithful cannot keep the feast on its own day. It may be held. It is not obligatory." ),
            .paragraph ( "By the rubrics, an external solemnity belongs of itself to the Sacred Heart of Jesus and to Our Lady of the Rosary." )
        ]
    ),
    InfoEssay (
        id: "Feasts In Certain Locations",
        title: "Feasts kept in certain places",
        blocks: [
            .heading ( "The supplement" ),
            .paragraph ( "The 1962 Missal has a supplement of Masses for certain places. Some local feasts were suppressed under Pope John XXIII, and that change is reflected there. A Mass from the supplement may now be said anywhere on a day of the fourth class. Where a saint is also in the general calendar, the proper Mass in the supplement may be said ad libitum in place of the Mass in the body of the Missal." ),
            .heading ( "A diocesan calendar" ),
            .paragraph ( "Each diocese has its own calendar. The rubrics require the principal patron, duly consecrated, as a feast of the first class; the anniversary of the dedication of the cathedral, of the first class; and the secondary patron, duly consecrated, of the second class. Some feasts are kept only in a country, a diocese, or a religious congregation, or are kept there at a higher rank. This app lists those feasts when a 1962 list for that place is in hand. They are not part of the universal calendar, and the list is not yet complete. The mark does not change the Mass of the day." )
        ]
    ),
    InfoEssay (
        id: "Neo-Gallican Prefaces",
        title: "Neo-Gallican prefaces",
        blocks: [
            .paragraph ( "The Neo-Gallican prefaces come from French altar missals of the seventeenth century, though the texts themselves are older. They were once proper to France. Some editions of the 1962 Missal print them." ),
            .paragraph ( "They are ad libitum: the priest may choose them. This app shows them by default, and the other preface is listed among the options for that day's feast." )
        ]
    )
]

let votiveRulesEssay = InfoEssay (
    id: "Votive Masses",
    title: "When a votive Mass may be offered",
    blocks: [
        .paragraph ( "A votive Mass is never obligatory. Most votive Masses are of the fourth class. They are not offered on a day of the first or second class. On a day of the third class they are offered only where one of these exceptions applies:" ),
        .heading ( "First Thursday or First Saturday" ),
        .paragraph ( "The Mass of Our Lord Jesus Christ, Supreme and Eternal Priest, may be offered as a votive Mass of the third class where special exercises for the sanctification of the clergy are held." ),
        .heading ( "First Friday" ),
        .paragraph ( "The Mass of the Most Sacred Heart of Jesus may be offered as a votive Mass of the third class where special exercises in honour of the Sacred Heart are held." ),
        .heading ( "First Saturday" ),
        .paragraph ( "The Mass of the Immaculate Heart of Mary may be offered as a votive Mass of the third class where special exercises in honour of the Immaculate Heart are held." ),
        .paragraph ( "In Advent, by indult in some regions or institutes, the Mass Roráte cœli désuper is a votive Mass of the third class." ),
        .paragraph ( "A votive Mass may be offered on any day by indult." ),
        .heading ( "Saturday of Our Lady" ),
        .paragraph ( "The Mass Saturday of Our Lady is not a votive Mass. It belongs to every Saturday that is not of the first, second, or third class. If a commemoration of the fourth class also falls on that Saturday, the priest may say Saturday of Our Lady and add the commemoration, or say the Mass of that saint from the Proper." ),
        .heading ( "Daily Mass for the Dead" ),
        .paragraph ( "The Daily Mass for the Dead is of the third class from 3 November through 8 November, and on those days it may be offered on a day of the third or fourth class. On other days of the year it is of the fourth class, and it is offered only on a feria of the fourth class." )
    ]
)
