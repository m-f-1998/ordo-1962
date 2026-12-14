//
//  GoToDateSheet.swift
//  ordo-1962
//

import SwiftUI

struct GoToDateSheet: View {
    let onSelect: ( Int, Date ) -> Void

    @State private var selectedDate: Date
    @Environment( \.dismiss ) private var dismiss

    private let minYear = 2023
    private let maxYear = 2123

    init ( initialDate: Date, onSelect: @escaping ( Int, Date ) -> Void ) {
        self.onSelect = onSelect
        _selectedDate = State ( initialValue: initialDate )
    }

    private var selectedYear: Int {
        Calendar.current.component ( .year, from: selectedDate )
    }

    private var isInRange: Bool {
        selectedYear >= minYear && selectedYear <= maxYear
    }

    private var minDate: Date {
        Calendar.current.date ( from: DateComponents ( year: minYear, month: 1, day: 1 ) ) ?? .now
    }

    private var maxDate: Date {
        Calendar.current.date ( from: DateComponents ( year: maxYear, month: 12, day: 31 ) ) ?? .now
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                DatePicker (
                    "Date",
                    selection: $selectedDate,
                    in: minDate...maxDate,
                    displayedComponents: .date
                )
                .datePickerStyle ( .graphical )
                .labelsHidden ( )
                .tint ( .red )
                .fixedSize ( horizontal: false, vertical: true )
                .frame ( maxWidth: .infinity )
                .padding ( .horizontal )
            }
            .scrollBounceBehavior ( .basedOnSize )
            .navigationTitle ( "Go To Date" )
            .navigationBarTitleDisplayMode ( .inline )
            .toolbar {
                ToolbarItem ( placement: .cancellationAction ) {
                    Button ( "Cancel" ) { dismiss ( ) }
                }
                ToolbarItem ( placement: .confirmationAction ) {
                    Button ( "Go" ) { confirm ( ) }
                        .fontWeight ( .bold )
                        .disabled ( !isInRange )
                }
            }
        }
        .presentationDetents ( [ .large ] )
        .presentationDragIndicator ( .visible )
        .presentationContentInteraction ( .scrolls )
    }

    private func confirm ( ) {
        let year = Calendar.current.component ( .year, from: selectedDate )
        dismiss ( )
        onSelect ( year, selectedDate )
    }
}
