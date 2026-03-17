//
//  MyFinanceApp.swift
//  MyFinance
//
//  Created by Chris on 11/3/2026.
//

import SwiftUI

@main
struct MyFinanceApp: App {
    @StateObject private var authStore = AuthStore()

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environmentObject(authStore)
        }
    }
}
