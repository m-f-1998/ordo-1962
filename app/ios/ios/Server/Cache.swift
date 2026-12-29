//
//  Cache.swift
//  ordo-1962
//
//  Created by Matthew Frankland on 13/12/2023.
//

import SwiftUI
import SwiftData

class Cache {
    /// Bump when bundled locale or prayers change, so a same-version build reloads them.
    static let dataRevision = "dioceses-2"
    static let dataRevisionKey = "ordo-data-revision"
    private var container: ModelContainer!
    private var context: ModelContext!
    init ( ) {
        do {
            let configuration = ModelConfiguration ( )
            self.container = try ModelContainer ( for: OrdoYear.self, PrayerLanguageData.self, LocaleOrdo.self, VotiveData.self, configurations: configuration )
            self.context = ModelContext ( container )
        } catch {
            print ( error )
            print ( "Error: Cache Couldn't Be Created" )
        }
    }
    
    func GetOrdo ( predicate: Predicate<OrdoYear> ) throws -> [ OrdoYear ] {
        let descriptor = FetchDescriptor <OrdoYear> ( predicate: predicate, sortBy: [ SortDescriptor ( \.year ) ] )
        let data = try self.context.fetch ( descriptor )
        return data
    }
    
    func GetPrayers ( ) throws -> PrayerLanguageData? {
        let descriptor = FetchDescriptor <PrayerLanguageData> ( )
        let data = try self.context.fetch ( descriptor )
        if data.count > 0 {
            return data [ 0 ]
        }
        return nil
    }
    
    func GetLocale ( ) throws -> LocaleOrdo?  {
        let descriptor = FetchDescriptor <LocaleOrdo> ( )
        let data = try self.context.fetch ( descriptor )
        if data.count > 0 {
            return data [ 0 ]
        }
        return nil
    }
    
    func GetVotives ( ) throws -> [VotiveData]? {
        let descriptor = FetchDescriptor <VotiveData> ( )
        let data = try self.context.fetch ( descriptor )
        return data.isEmpty ? nil : data
    }
    
    func GetContainer ( ) -> ModelContainer {
        return container
    }
    
    func CacheExists ( predicate: Predicate<OrdoYear> ) throws -> Bool {
        if UserDefaults.standard.string ( forKey: Self.dataRevisionKey ) != Self.dataRevision {
            return false
        }
        if let version = UserDefaults.standard.string ( forKey: "version" ) {
            print ( "Version: \(version)" )
            if !version.isEmpty && version == Bundle.main.infoDictionary? [ "CFBundleShortVersionString" ] as? String ?? "" {
                if try GetPrayers ( ) != nil {
                    if try GetLocale ( ) != nil {
                        if try GetVotives ( ) != nil {
                            return true
                        }
                    }
                }
            }
        }
        return false
    }
    
    func CurrentCacheExists ( predicate: Predicate<OrdoYear> ) throws -> Bool {
        let ordo = try GetOrdo ( predicate: predicate )
        return ordo.count > 0 && ordo [ 0 ].year == CurrentYear ( )
    }

    func DeleteAll ( ) throws {
        do {
            try self.context.delete ( model: PrayerLanguageData.self )
            try self.context.delete ( model: OrdoYear.self )
            try self.context.delete ( model: LocaleOrdo.self )
            try self.context.delete ( model: VotiveData.self )
        } catch {
            print ( "Failed to clear all data" )
        }
        self.Save ( )
    }

    func Insert ( prayers: PrayerLanguageData ) {
        self.context.insert ( prayers )
    }
    
    func Insert ( ordo: OrdoYear ) {
        self.context.insert ( ordo )
    }
    
    func Insert ( locale: LocaleOrdo ) {
        self.context.insert ( locale )
    }
    
    func Insert ( votives: [ VotiveData ] ) {
        votives.forEach { self.context.insert($0) }
    }
    
    func Save ( ) {
        do {
            try self.context.save()
        } catch {
            print ( "Could Not Save Cache State" )
            print ( error )
        }
    }
}
