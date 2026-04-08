//
//  testApp.swift
//  test
//
//  Created by aubergine on 2026/4/6.
//

import SwiftUI
import SwiftData

@main
struct testApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: TodoItem.self)
    }
}
