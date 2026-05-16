//
//  ConnectVPNApp.swift
//  ConnectVPN
//
//  Created by James Chu on 2026/5/16.
//

import SwiftUI
import CoreData

@main
struct ConnectVPNApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
