import SwiftUI

enum AppDestination: String, CaseIterable, Identifiable {
    case dashboard
    case transactions
    case planner
    case coach

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dashboard:
            return "Home"
        case .transactions:
            return "Activity"
        case .planner:
            return "Plan"
        case .coach:
            return "Coach"
        }
    }

    var symbol: String {
        switch self {
        case .dashboard:
            return "square.grid.2x2.fill"
        case .transactions:
            return "list.bullet.rectangle.portrait.fill"
        case .planner:
            return "slider.horizontal.3"
        case .coach:
            return "sparkles"
        }
    }

    var tint: Color {
        switch self {
        case .dashboard:
            return FinanceTheme.info
        case .transactions:
            return FinanceTheme.positive
        case .planner:
            return FinanceTheme.warning
        case .coach:
            return FinanceTheme.accentLavender
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var store: FinanceStore
    @State private var selectedDestination = ContentView.initialDestination
    @State private var showingComposer = false
    @State private var composerDraft = TransactionEditorDraft.empty

    private static var initialDestination: AppDestination {
        guard let rawValue = AppLaunchConfiguration.initialDestinationRawValue,
              let destination = AppDestination(rawValue: rawValue) else {
            return .dashboard
        }
        return destination
    }

    var body: some View {
        ZStack {
            FinanceBackground()

            Group {
                switch selectedDestination {
                case .dashboard:
                    DashboardView(
                        onOpenTransactions: { selectedDestination = .transactions },
                        onOpenCoach: { selectedDestination = .coach },
                        onAddTransaction: { showingComposer = true }
                    )
                case .transactions:
                    TransactionsView()
                case .planner:
                    PlannerView()
                case .coach:
                    AICoachView()
                }
            }
        }
        .preferredColorScheme(.dark)
        .safeAreaInset(edge: .bottom) {
            bottomBar
        }
        .fullScreenCover(isPresented: $showingComposer) {
            TransactionComposerScreen(
                draft: $composerDraft,
                onCancel: { showingComposer = false },
                onSave: { draft in
                    saveTransaction(draft)
                    showingComposer = false
                }
            )
        }
    }

    private var bottomBar: some View {
        ZStack(alignment: .top) {
            HStack(alignment: .bottom, spacing: 8) {
                tabBarButton(for: .dashboard)
                tabBarButton(for: .transactions)
                tabBarButton(for: .planner)
                tabBarButton(for: .coach)
            }
            .padding(.horizontal, FinanceSpacing.screenPadding)
            .padding(.top, 16)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            .background(.ultraThinMaterial)
            .background(FinanceTheme.tabBarBackground.opacity(0.94))
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(FinanceTheme.divider)
                    .frame(height: 1)
            }

            Button {
                composerDraft = .empty
                showingComposer = true
            } label: {
                VStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 23, style: .continuous)
                        .fill(FinanceTheme.primaryAction)
                        .frame(width: 62, height: 62)
                        .overlay {
                            Image(systemName: "plus")
                                .font(.system(size: 21, weight: .bold))
                                .foregroundStyle(FinanceTheme.background)
                        }
                        .shadow(color: FinanceTheme.info.opacity(0.16), radius: 14, y: 8)

                    Text("Add")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(FinanceTheme.secondaryInk)
                }
                .padding(.top, 6)
            }
            .buttonStyle(.plain)
            .offset(y: -26)
            .accessibilityIdentifier("compose.add")
        }
        .frame(height: 94)
    }

    private func tabBarButton(for destination: AppDestination) -> some View {
        Button {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.86)) {
                selectedDestination = destination
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: destination.symbol)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(selectedDestination == destination ? destination.tint : FinanceTheme.subtleInk)

                Text(destination.title)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(selectedDestination == destination ? FinanceTheme.ink : FinanceTheme.subtleInk)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("tab.\(destination.rawValue)")
    }

    private func saveTransaction(_ draft: TransactionEditorDraft) {
        let formatter = CurrencyFormatting()
        let cleanTitle = draft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNote = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        let amount = formatter.number(from: draft.amount)

        guard !cleanTitle.isEmpty, amount > 0 else { return }

        store.addTransaction(
            title: cleanTitle,
            amount: amount,
            date: draft.date,
            category: draft.category,
            kind: draft.kind,
            note: cleanNote
        )
    }
}

#Preview {
    ContentView()
        .environmentObject(FinanceStore())
        .environmentObject(AuthStore())
}
