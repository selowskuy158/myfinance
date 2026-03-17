import SwiftUI

struct TransactionsView: View {
    @EnvironmentObject private var store: FinanceStore
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var showingComposer = false
    @State private var draft = TransactionEditorDraft.empty
    @State private var selectedArchiveMonth = Calendar.current.monthAnchor(for: .now)
    @State private var searchText = ""

    private let formatter = CurrencyFormatting()

    private var summaryCards: [(String, String, String, Color, String, Color)] {
        [
            (
                "Income logged",
                formatter.string(from: archiveMetrics.income),
                "Saved deposits this month",
                FinanceTheme.accentMint,
                "arrow.down.circle.fill",
                FinanceTheme.ink
            ),
            (
                "Spent",
                formatter.string(from: archiveMetrics.expenses),
                "Saved outflows this month",
                FinanceTheme.negative,
                "arrow.up.circle.fill",
                FinanceTheme.ink
            ),
            (
                "Balance",
                formatter.string(from: archiveMetrics.net),
                trackedDeltaText,
                FinanceTheme.info,
                "waveform.path.ecg",
                archiveMetrics.net >= 0 ? FinanceTheme.ink : FinanceTheme.negative
            )
        ]
    }

    private var availableMonths: [Date] {
        store.availableArchiveMonths
    }

    private var activeMonth: Date {
        let calendar = Calendar.current
        if availableMonths.contains(where: { calendar.isDate($0, equalTo: selectedArchiveMonth, toGranularity: .month) }) {
            return selectedArchiveMonth
        }
        return store.defaultArchiveMonth
    }

    private var archiveMetrics: TransactionArchiveMetrics {
        store.archiveMetrics(for: activeMonth)
    }

    private var archiveSections: [TransactionArchiveSection] {
        store.transactionSections(in: activeMonth, matching: searchText)
    }

    private var selectedMonthLabel: String {
        store.archiveMonthLabel(for: activeMonth)
    }

    private var trackedDeltaText: String {
        if archiveMetrics.transactionCount == 0 {
            return "No saved activity"
        }
        return archiveMetrics.net >= 0 ? "Net positive" : "Net negative"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: FinanceSpacing.sectionGap) {
                FinanceTopBar(title: "Activity", subtitle: selectedMonthLabel) {
                    AccountMenuButton()
                }

                heroCard
                summaryStrip
                ledgerCard
            }
            .padding(.horizontal, FinanceSpacing.screenPadding)
            .padding(.top, 18)
            .padding(.bottom, 110)
        }
        .accessibilityIdentifier("screen.transactions")
        .onAppear {
            selectedArchiveMonth = store.defaultArchiveMonth
        }
        .fullScreenCover(isPresented: $showingComposer) {
            TransactionComposerScreen(
                draft: $draft,
                onCancel: { showingComposer = false },
                onSave: { updatedDraft in
                    save(updatedDraft)
                    showingComposer = false
                }
            )
        }
    }

    private var heroCard: some View {
        DarkSurfaceCard {
            VStack(alignment: .leading, spacing: 18) {
                SectionHeader(
                    eyebrow: "This month",
                    title: "Saved money movement",
                    detail: archiveMetrics.transactionCount == 0
                        ? "Your ledger is empty for \(selectedMonthLabel). Add real activity to build a trustworthy monthly record."
                        : "Every transaction here is saved locally so the app can compare plan versus reality with context.",
                    accent: FinanceTheme.accentMint,
                    titleColor: .white,
                    detailColor: FinanceTheme.secondaryInk
                )

                Text(formatter.string(from: archiveMetrics.expenses))
                    .financeMetricText(
                        color: .white,
                        size: horizontalSizeClass == .compact ? 34 : 40
                    )

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        velocityBlock
                        Spacer(minLength: 12)
                        addTransactionButton
                            .frame(maxWidth: 190)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        velocityBlock
                        addTransactionButton
                    }
                }
                .padding(16)
                .background(FinanceTheme.surfaceLow, in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
            }
        }
    }

    private var velocityBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("MONTHLY POSITION")
                .font(FinanceType.label())
                .tracking(2.0)
                .foregroundStyle(FinanceTheme.mutedInk)

            Text(activityDeltaDescription)
                .font(.headline.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
                .foregroundStyle(activityDeltaColor)
        }
    }

    private var addTransactionButton: some View {
        Button("Add transaction") {
            prepareNewDraft()
        }
        .buttonStyle(FinancePrimaryButtonStyle())
    }

    private var summaryStrip: some View {
        Group {
            if horizontalSizeClass == .compact {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(summaryCards, id: \.0) { card in
                            MetricTile(
                                title: card.0,
                                value: card.1,
                                subtitle: card.2,
                                tint: card.3,
                                symbol: card.4,
                                valueColor: card.5
                            )
                            .frame(width: 150)
                        }
                    }
                    .padding(.vertical, 2)
                }
            } else {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(summaryCards, id: \.0) { card in
                        MetricTile(
                            title: card.0,
                            value: card.1,
                            subtitle: card.2,
                            tint: card.3,
                            symbol: card.4,
                            valueColor: card.5
                        )
                    }
                }
            }
        }
    }

    private var ledgerCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    SectionHeader(
                        eyebrow: "Ledger",
                        title: archiveSections.isEmpty ? "No activity saved for this month" : "Review the month with context",
                        detail: archiveSections.isEmpty
                            ? "Try another month or add a dated transaction. Once activity exists, the coach and dashboard become much more grounded."
                            : "Search by merchant, note, or category, then open any row to edit the original entry.",
                        accent: FinanceTheme.accentMint
                    )

                    Spacer(minLength: 10)

                    Button("New", action: prepareNewDraft)
                        .buttonStyle(FinanceGhostButtonStyle(tint: FinanceTheme.info))
                }

                archiveControls

                if archiveSections.isEmpty {
                    EmptyStateCard(
                        title: "Nothing saved for \(selectedMonthLabel)",
                        message: "Try another month or add a transaction dated in this period. Everything you save remains grouped by day for later review.",
                        actionTitle: "Add transaction",
                        tint: FinanceTheme.info,
                        action: prepareNewDraft
                    )
                } else {
                    VStack(spacing: 18) {
                        ForEach(archiveSections) { section in
                            VStack(alignment: .leading, spacing: 12) {
                                Text(sectionHeaderText(for: section.date))
                                    .font(FinanceType.label())
                                    .tracking(2.2)
                                    .foregroundStyle(FinanceTheme.mutedInk)

                                VStack(spacing: 12) {
                                    ForEach(section.entries) { transaction in
                                        TransactionRowView(
                                            transaction: transaction,
                                            amountText: signedAmountText(for: transaction),
                                            onEdit: {
                                                draft = draft(for: transaction)
                                                showingComposer = true
                                            }
                                        )
                                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                            Button(role: .destructive) {
                                                store.deleteTransactions(ids: [transaction.id])
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var archiveControls: some View {
        VStack(alignment: .leading, spacing: 14) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(availableMonths, id: \.self) { month in
                        ArchiveMonthChip(
                            title: store.archiveMonthLabel(for: month, abbreviated: true),
                            isSelected: Calendar.current.isDate(month, equalTo: activeMonth, toGranularity: .month)
                        ) {
                            selectedArchiveMonth = month
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(FinanceTheme.mutedInk)

                TextField("Search merchant, notes, or category", text: $searchText)
                    .submitLabel(.search)
                    .textInputAutocapitalization(.words)
                    .foregroundStyle(FinanceTheme.ink)

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(FinanceTheme.mutedInk)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .background(FinanceTheme.surfaceHigh, in: RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous))
        }
    }

    private var activityDeltaDescription: String {
        if archiveMetrics.transactionCount == 0 {
            return "No activity logged yet"
        }
        if archiveMetrics.net >= 0 {
            return "\(formatter.signedString(from: archiveMetrics.net)) left after logged activity"
        }
        return "\(formatter.signedString(from: archiveMetrics.net)) after logged activity"
    }

    private var activityDeltaColor: Color {
        archiveMetrics.net >= 0 ? FinanceTheme.positive : FinanceTheme.negative
    }

    private func prepareNewDraft() {
        draft = .empty
        showingComposer = true
    }

    private func save(_ updatedDraft: TransactionEditorDraft) {
        let cleanTitle = updatedDraft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanNote = updatedDraft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        let amount = formatter.number(from: updatedDraft.amount)

        if let id = updatedDraft.id {
            store.updateTransaction(
                id: id,
                title: cleanTitle,
                amount: amount,
                date: updatedDraft.date,
                category: updatedDraft.category,
                kind: updatedDraft.kind,
                note: cleanNote
            )
        } else {
            store.addTransaction(
                title: cleanTitle,
                amount: amount,
                date: updatedDraft.date,
                category: updatedDraft.category,
                kind: updatedDraft.kind,
                note: cleanNote
            )
        }
    }

    private func draft(for transaction: LoggedTransaction) -> TransactionEditorDraft {
        TransactionEditorDraft(
            id: transaction.id,
            title: transaction.title,
            amount: formatter.editingString(from: transaction.amount),
            date: transaction.date,
            kind: transaction.kind,
            category: transaction.category,
            note: transaction.note
        )
    }

    private func signedAmountText(for transaction: LoggedTransaction) -> String {
        let prefix = transaction.kind == .income ? "+" : "-"
        return prefix + formatter.string(from: transaction.amount)
    }

    private func sectionHeaderText(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return "TODAY — \(date.formatted(.dateTime.month(.abbreviated).day()))"
        }
        if calendar.isDateInYesterday(date) {
            return "YESTERDAY — \(date.formatted(.dateTime.month(.abbreviated).day()))"
        }
        return date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()).uppercased()
    }
}

private struct ArchiveMonthChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .bold))
                .tracking(1.6)
                .foregroundStyle(isSelected ? FinanceTheme.ink : FinanceTheme.secondaryInk)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    (isSelected ? FinanceTheme.info.opacity(0.18) : FinanceTheme.surfaceHigh),
                    in: Capsule()
                )
                .overlay {
                    Capsule()
                        .stroke(isSelected ? FinanceTheme.info.opacity(0.34) : FinanceTheme.border, lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
    }
}

struct TransactionComposerScreen: View {
    @EnvironmentObject private var store: FinanceStore
    @Binding var draft: TransactionEditorDraft

    let onCancel: () -> Void
    let onSave: (TransactionEditorDraft) -> Void

    private let formatter = CurrencyFormatting()

    private var categories: [TransactionCategory] {
        draft.kind == .income ? TransactionCategory.incomeCases : TransactionCategory.expenseCases
    }

    private var canSave: Bool {
        !draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        formatter.number(from: draft.amount) > 0
    }

    var body: some View {
        ZStack {
            FinanceBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: FinanceSpacing.sectionGap) {
                    FinanceTopBar(
                        title: draft.isEditing ? "Edit transaction" : "Add transaction",
                        subtitle: "Amount first"
                    ) {
                        Button("Close", action: onCancel)
                            .buttonStyle(FinanceGhostButtonStyle(tint: FinanceTheme.secondaryInk))
                    }

                    amountSection
                    detailSection
                }
                .padding(.horizontal, FinanceSpacing.screenPadding)
                .padding(.top, 18)
                .padding(.bottom, 36)
            }
        }
        .preferredColorScheme(.dark)
        .safeAreaInset(edge: .bottom) {
            VStack {
                Button(draft.isEditing ? "Update Transaction" : "Add Transaction") {
                    onSave(draft)
                }
                .buttonStyle(FinancePrimaryButtonStyle())
                .disabled(!canSave)
                .opacity(canSave ? 1 : 0.55)
                .padding(.horizontal, FinanceSpacing.screenPadding)
                .padding(.top, 8)
                .padding(.bottom, 10)
                .background(.ultraThinMaterial)
            }
        }
    }

    private var amountSection: some View {
        DarkSurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("TRANSACTION AMOUNT")
                    .font(FinanceType.label())
                    .tracking(2.4)
                    .foregroundStyle(FinanceTheme.secondaryInk)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("$")
                        .font(FinanceType.displayMedium())
                        .foregroundStyle(FinanceTheme.info)

                    TextField("0.00", text: Binding(
                        get: { draft.amount },
                        set: { draft.amount = formatter.sanitizedInput($0) }
                    ))
                    .keyboardType(.decimalPad)
                    .font(FinanceType.displayLarge())
                    .monospacedDigit()
                    .foregroundStyle(FinanceTheme.info)
                }

                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [FinanceTheme.info.opacity(0.45), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(height: 1)
            }
        }
    }

    private var detailSection: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 20) {
                Picker("Type", selection: $draft.kind) {
                    ForEach(TransactionKind.allCases) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: draft.kind) { _, newKind in
                    let validCategories = newKind == .income ? TransactionCategory.incomeCases : TransactionCategory.expenseCases
                    if !validCategories.contains(draft.category) {
                        draft.category = validCategories.first ?? .groceries
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Category")
                            .font(.headline.weight(.bold))
                            .foregroundStyle(FinanceTheme.ink)
                        Spacer()
                        Text("SELECT ONE")
                            .font(FinanceType.label())
                            .tracking(2.0)
                            .foregroundStyle(FinanceTheme.mutedInk)
                    }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 96), spacing: 12)], spacing: 12) {
                        ForEach(categories) { category in
                            TransactionCategoryChip(
                                category: category,
                                isSelected: draft.category == category
                            ) {
                                draft.category = category
                            }
                        }
                    }
                }

                VStack(spacing: 14) {
                    inputField("Merchant / title", placeholder: "Where was this spent?", text: $draft.title)
                    dateRow
                    notesField
                }
            }
        }
    }

    private func inputField(_ title: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(FinanceType.label())
                .tracking(2.0)
                .foregroundStyle(FinanceTheme.mutedInk)

            TextField(placeholder, text: text)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(FinanceTheme.surfaceHigh, in: RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous))
                .foregroundStyle(FinanceTheme.ink)
        }
    }

    private var dateRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("DATE")
                .font(FinanceType.label())
                .tracking(2.0)
                .foregroundStyle(FinanceTheme.mutedInk)

            DatePicker("", selection: $draft.date, displayedComponents: .date)
                .labelsHidden()
                .datePickerStyle(.compact)
                .tint(FinanceTheme.info)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(FinanceTheme.surfaceHigh, in: RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous))
        }
    }

    private var notesField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("NOTES")
                .font(FinanceType.label())
                .tracking(2.0)
                .foregroundStyle(FinanceTheme.mutedInk)

            TextField("Optional note", text: $draft.note, axis: .vertical)
                .lineLimit(3, reservesSpace: true)
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(FinanceTheme.surfaceHigh, in: RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous))
                .foregroundStyle(FinanceTheme.ink)
        }
    }
}

private struct TransactionCategoryChip: View {
    let category: TransactionCategory
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        let fillColor = isSelected ? category.tint.opacity(0.12) : FinanceTheme.surfaceHigh

        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: category.symbol)
                    .font(.headline)
                    .foregroundStyle(isSelected ? category.tint : FinanceTheme.secondaryInk)

                Text(category.title)
                    .font(.caption.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(isSelected ? FinanceTheme.ink : FinanceTheme.secondaryInk)
            }
            .frame(maxWidth: .infinity, minHeight: 88)
            .padding(.horizontal, 8)
            .background(fillColor, in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous)
                    .stroke(isSelected ? category.tint.opacity(0.45) : FinanceTheme.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    TransactionsView()
        .environmentObject(FinanceStore())
        .environmentObject(AuthStore())
}
