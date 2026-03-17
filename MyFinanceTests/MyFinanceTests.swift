//
//  MyFinanceTests.swifth
//  MyFinanceTests
//
//  Created by Chris on 11/3/2026.
//

import Foundation
import Testing
@testable import MyFinance

struct MyFinanceTests {

    @MainActor @Test func sampleDashboardStartsEmpty() async throws {
        let dashboard = FinanceDashboard.sample

        #expect(dashboard.totalIncome == 0)
        #expect(dashboard.totalSpending == 0)
        #expect(dashboard.fixedBills == 0)
        #expect(dashboard.netBalance == 0)
    }

    @MainActor @Test func dashboardCalculatesTotalsFromInput() async throws {
        let mortgageDueDate = Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 18))!
        let carLeaseDueDate = Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 22))!
        let referenceMonth = Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 1))!

        let input = FinanceInput(
            wages: 7_800,
            sideIncome: 1_250,
            mortgage: 2_150,
            carLease: 540,
            groceries: 760,
            utilities: 410,
            lifestyle: 620,
            mortgageDueDate: mortgageDueDate,
            carLeaseDueDate: carLeaseDueDate,
            referenceMonth: referenceMonth
        )

        let dashboard = FinanceDashboard(input: input)

        #expect(dashboard.totalIncome == 9_050)
        #expect(dashboard.totalSpending == 4_480)
        #expect(dashboard.fixedBills == 2_690)
        #expect(dashboard.netBalance == 4_570)
    }

    @MainActor @Test func storeUpdatesExistingTransaction() async throws {
        let existing = LoggedTransaction(
            title: "Coles",
            amount: 80,
            date: .financeDate(2026, 3, 10),
            category: .groceries,
            kind: .expense,
            note: "Weekly shop"
        )

        let store = FinanceStore(
            workspace: FinanceWorkspace(
                input: .sample,
                transactions: [existing],
                coachMessages: [],
                coachAPIBaseURL: ""
            ),
            storageKey: "MyFinanceTests.transactionUpdate",
            persistChanges: false
        )

        store.updateTransaction(
            id: existing.id,
            title: "Woolworths",
            amount: 95,
            date: .financeDate(2026, 3, 11),
            category: .groceries,
            kind: .expense,
            note: "Revised"
        )

        #expect(store.transactions.count == 1)
        #expect(store.transactions[0].title == "Woolworths")
        #expect(store.transactions[0].amount == 95)
        #expect(store.transactions[0].note == "Revised")
    }

    @MainActor @Test func archiveGroupsTransactionsBySelectedMonth() async throws {
        let marchExpense = LoggedTransaction(
            title: "Apple Store",
            amount: 1_299,
            date: .financeDate(2026, 3, 14),
            category: .lifestyle,
            kind: .expense
        )

        let marchIncome = LoggedTransaction(
            title: "Stripe Payout",
            amount: 4_200,
            date: .financeDate(2026, 3, 13),
            category: .sideIncome,
            kind: .income
        )

        let februaryExpense = LoggedTransaction(
            title: "Flights",
            amount: 840,
            date: .financeDate(2026, 2, 21),
            category: .travel,
            kind: .expense
        )

        let store = FinanceStore(
            workspace: FinanceWorkspace(
                input: .sample,
                transactions: [marchExpense, marchIncome, februaryExpense],
                coachMessages: [],
                coachAPIBaseURL: ""
            ),
            storageKey: "MyFinanceTests.archiveMonth",
            persistChanges: false
        )

        let marchMonth = Calendar.current.monthAnchor(for: .financeDate(2026, 3, 1))
        let februaryMonth = Calendar.current.monthAnchor(for: .financeDate(2026, 2, 1))

        let marchMetrics = store.archiveMetrics(for: marchMonth)
        let februarySections = store.transactionSections(in: februaryMonth)

        #expect(store.availableArchiveMonths.count == 2)
        #expect(marchMetrics.income == 4_200)
        #expect(marchMetrics.expenses == 1_299)
        #expect(marchMetrics.net == 2_901)
        #expect(februarySections.count == 1)
        #expect(februarySections[0].entries.count == 1)
        #expect(februarySections[0].entries[0].title == "Flights")
    }

    @MainActor @Test func authStoreSignsUpAndRestoresSession() async throws {
        let sessionKey = "MyFinanceTests.auth.\(UUID().uuidString)"

        let service = MockAuthService()
        let store = AuthStore(
            apiBaseURLString: "https://example.com",
            sessionKey: sessionKey,
            authService: service
        )
        await store.signUp(
            name: "Chris",
            email: "chris@example.com",
            password: "password123",
            confirmPassword: "password123"
        )

        #expect(store.session?.email == "chris@example.com")

        store.signOut()
        #expect(store.session == nil)

        let restored = AuthStore(
            apiBaseURLString: "https://example.com",
            sessionKey: sessionKey,
            authService: service
        )
        await restored.signIn(email: "chris@example.com", password: "password123")

        #expect(restored.session?.name == "Chris")
        #expect(restored.isAuthenticated)
    }
}

private final class MockAuthService: AuthServicing {
    private var accounts: [String: AuthSession] = [:]
    private var currentSession: AuthSession?

    func restoreSession(baseURLString: String) async throws -> AuthSession? {
        currentSession
    }

    func signIn(baseURLString: String, email: String, password: String) async throws -> AuthSession {
        if let stored = accounts[email] {
            currentSession = stored
            return stored
        }

        throw AuthError.invalidCredentials
    }

    func signUp(baseURLString: String, name: String, email: String, password: String) async throws -> AuthSession {
        let session = AuthSession(accountID: "test-user", name: name, email: email)
        accounts[email] = session
        currentSession = session
        return session
    }

    func signOut(baseURLString: String) async {
        currentSession = nil
    }
}
