import SwiftUI

struct AICoachView: View {
    @EnvironmentObject private var store: FinanceStore
    @State private var prompt = ""
    @State private var draftAPIBaseURL = ""
    @State private var showingConnectionDetails = false

    private var dashboard: FinanceDashboard {
        store.dashboard
    }

    private let quickPrompts = [
        "Can I afford this purchase this month?",
        "What category is drifting off plan?",
        "How much buffer should I keep untouched?",
        "What should I reduce this week?",
        "What bill hits next?"
    ]

    private var objectiveProgress: Double {
        if dashboard.totalIncome == 0 && dashboard.totalSpending == 0 {
            return 0.18
        }

        if dashboard.netBalance >= 0 {
            let denominator = max(dashboard.totalIncome, 1)
            return min(max(dashboard.netBalance / denominator + 0.28, 0.12), 0.92)
        }

        let pressure = abs(dashboard.netBalance) / max(dashboard.totalSpending, 1)
        return min(max(0.72 - pressure, 0.12), 0.72)
    }

    private var objectiveTitle: String {
        dashboard.netBalance >= 0 ? "Protect your monthly buffer" : "Recover control of the month"
    }

    private var objectiveTint: Color {
        dashboard.netBalance >= 0 ? FinanceTheme.accentMint : FinanceTheme.warning
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: FinanceSpacing.sectionGap) {
                    FinanceTopBar(title: "AI Coach", subtitle: "Plan-aware guidance") {
                        HStack(spacing: 10) {
                            StatusBadge(title: store.usingRemoteCoach ? "Live" : "Fallback", tint: store.usingRemoteCoach ? FinanceTheme.accentMint : FinanceTheme.warning)
                            AccountMenuButton()
                        }
                    }

                    overviewCard
                    conversationCard
                }
                .padding(.horizontal, FinanceSpacing.screenPadding)
                .padding(.top, 18)
                .padding(.bottom, 140)
            }
            .onAppear {
                if draftAPIBaseURL.isEmpty {
                    draftAPIBaseURL = store.coachAPIBaseURL
                }
            }
            .onChange(of: store.coachMessages.count) { _, _ in
                scrollToBottom(proxy: proxy)
            }
            .onChange(of: store.isStreamingCoachReply) { _, _ in
                scrollToBottom(proxy: proxy)
            }
        }
        .accessibilityIdentifier("screen.coach")
        .safeAreaInset(edge: .bottom) {
            composerBar
        }
    }

    private var overviewCard: some View {
        DarkSurfaceCard {
            VStack(alignment: .leading, spacing: 18) {
                SectionHeader(
                    eyebrow: "Finance coach",
                    title: "Ask what is safe, what is drifting, and what to do next.",
                    detail: "The coach reads your monthly plan and saved activity before it answers, so guidance stays tied to your actual numbers.",
                    accent: FinanceTheme.accentMint,
                    titleColor: .white,
                    detailColor: FinanceTheme.secondaryInk
                )

                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("CURRENT PRIORITY")
                                .font(FinanceType.label())
                                .tracking(1.8)
                                .foregroundStyle(FinanceTheme.mutedInk)

                            Text(objectiveTitle)
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(.white)
                        }

                        Spacer()

                        Text(objectiveProgress.formatted(.percent.precision(.fractionLength(0))))
                            .font(.headline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(objectiveTint)
                    }

                    ProgressTrack(ratio: objectiveProgress, color: objectiveTint)

                    Text("Use the coach for purchase decisions, category corrections, or a quick read on how much monthly room is really left.")
                        .font(.caption)
                        .foregroundStyle(FinanceTheme.secondaryInk)
                }

                HStack(spacing: 10) {
                    FinanceMetricBadge(
                        title: "Available after bills",
                        value: formatter.string(from: dashboard.flexibleSpendingRoom),
                        tint: FinanceTheme.accentMint
                    )
                    FinanceMetricBadge(
                        title: "Next due",
                        value: dashboard.nextDueDateText,
                        tint: FinanceTheme.warning
                    )
                    FinanceMetricBadge(
                        title: "Coach mode",
                        value: store.usingRemoteCoach ? "Live" : "Fallback",
                        tint: store.usingRemoteCoach ? FinanceTheme.info : FinanceTheme.warning
                    )
                }

                if let recommendation = FinanceCoachEngine.suggestions(for: dashboard).first {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("TOP RECOMMENDATION")
                            .font(FinanceType.label())
                            .tracking(1.8)
                            .foregroundStyle(FinanceTheme.accentMint)

                        Text(recommendation.action)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.white)

                        Text(recommendation.detail)
                            .font(.subheadline)
                            .foregroundStyle(FinanceTheme.secondaryInk)
                            .lineSpacing(4)
                    }
                    .padding(16)
                    .background(FinanceTheme.surfaceLow, in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous)
                            .stroke(FinanceTheme.border, lineWidth: 1)
                    )
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Suggested prompts")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(FinanceTheme.secondaryInk)

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 148), spacing: 10)], spacing: 10) {
                        ForEach(quickPrompts, id: \.self) { value in
                            CoachPromptChip(title: value) {
                                prompt = value
                                sendPrompt()
                            }
                        }
                    }
                }

                DisclosureGroup(isExpanded: $showingConnectionDetails) {
                    VStack(alignment: .leading, spacing: 10) {
                        if let status = store.coachStatusMessage, !status.isEmpty {
                            Text(status)
                                .font(.caption)
                                .foregroundStyle(FinanceTheme.secondaryInk)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        TextField(CoachAPIConfiguration.placeholder, text: $draftAPIBaseURL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(FinanceTheme.surfaceLow, in: RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous)
                                    .stroke(FinanceTheme.border, lineWidth: 1)
                            )

                        Button("Save live coach endpoint") {
                            store.updateCoachAPIBaseURL(draftAPIBaseURL)
                        }
                        .buttonStyle(FinanceSecondaryButtonStyle())

                        Text("Use `http://127.0.0.1:3000` in Simulator for local testing. For real usage, enter your deployed HTTPS domain, for example `https://your-domain.vercel.app`.")
                            .font(.caption)
                            .foregroundStyle(FinanceTheme.mutedInk)
                            .lineSpacing(3)

                        if let error = store.coachErrorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(FinanceTheme.negative)
                        }
                    }
                    .padding(.top, 8)
                } label: {
                    HStack {
                        Text("Live coach connection")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(FinanceTheme.secondaryInk)

                        Spacer()

                        Text(store.usingRemoteCoach ? "Connected" : "Optional")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(store.usingRemoteCoach ? FinanceTheme.accentMint : FinanceTheme.mutedInk)
                    }
                }
            }
        }
    }

    private var conversationCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                SectionHeader(
                    eyebrow: "Coach thread",
                    title: "Ask about buffer, spending, bills, or what you can afford",
                    detail: "This thread stays tied to the current workspace so questions build on the same financial context.",
                    accent: FinanceTheme.info
                )

                ForEach(store.coachMessages) { message in
                    coachMessageCard(message)
                        .id(message.id)
                }

                if store.isStreamingCoachReply {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(FinanceTheme.accentMint)
                            .frame(width: 10, height: 10)

                        Text("Streaming a response…")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(FinanceTheme.secondaryInk)
                    }
                }
            }
        }
    }

    private var composerBar: some View {
        VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 12) {
                TextField("Ask about buffer, bills, spending, or a purchase decision", text: $prompt, axis: .vertical)
                    .lineLimit(1...4)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(FinanceTheme.surfaceHigh.opacity(0.94), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(FinanceTheme.border, lineWidth: 1)
                    )
                    .foregroundStyle(FinanceTheme.ink)

                Button {
                    sendPrompt()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(FinanceTheme.background)
                        .frame(width: 50, height: 50)
                        .background(FinanceTheme.primaryAction, in: Circle())
                        .shadow(color: FinanceTheme.info.opacity(0.16), radius: 14, y: 8)
                }
                .disabled(prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || store.isStreamingCoachReply)
                .opacity(prompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || store.isStreamingCoachReply ? 0.6 : 1)
            }
            .padding(.horizontal, FinanceSpacing.screenPadding)
            .padding(.top, 10)
            .padding(.bottom, 10)
            .background(.ultraThinMaterial)
            .background(FinanceTheme.tabBarBackground.opacity(0.92))
        }
    }

    private var formatter: CurrencyFormatting {
        CurrencyFormatting()
    }

    private func coachMessageCard(_ message: CoachMessage) -> some View {
        HStack {
            if message.role == .assistant {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("MYFINANCE COACH")
                            .font(FinanceType.label())
                            .tracking(1.8)
                            .foregroundStyle(FinanceTheme.accentMint)

                        Spacer(minLength: 8)

                        if message.usedStreaming {
                            StatusBadge(title: "Live", tint: FinanceTheme.info)
                        }
                    }

                    Text(message.content.isEmpty ? " " : message.content)
                        .font(.subheadline)
                        .foregroundStyle(.white)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .background(FinanceTheme.heroGradient, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(FinanceTheme.border, lineWidth: 1)
                )

                Spacer(minLength: 34)
            } else {
                Spacer(minLength: 34)

                VStack(alignment: .leading, spacing: 10) {
                    Text("YOU")
                        .font(FinanceType.label())
                        .tracking(1.8)
                        .foregroundStyle(FinanceTheme.info)

                    Text(message.content)
                        .font(.subheadline)
                        .foregroundStyle(FinanceTheme.ink)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(18)
                .background(FinanceTheme.surfaceHigh, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .stroke(FinanceTheme.border, lineWidth: 1)
                )
            }
        }
    }

    private func sendPrompt() {
        let currentPrompt = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !currentPrompt.isEmpty else { return }
        prompt = ""

        Task {
            await store.askCoach(prompt: currentPrompt)
        }
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        guard let id = store.coachMessages.last?.id else { return }
        withAnimation(.easeOut(duration: 0.24)) {
            proxy.scrollTo(id, anchor: .bottom)
        }
    }
}

#Preview {
    AICoachView()
        .environmentObject(FinanceStore())
        .environmentObject(AuthStore())
}
