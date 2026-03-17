import SwiftUI
import UIKit

private enum AuthMode: String, CaseIterable, Identifiable {
    case signIn = "Log in"
    case signUp = "Sign up"

    var id: String { rawValue }
}

struct AppRootView: View {
    @EnvironmentObject private var authStore: AuthStore

    var body: some View {
        Group {
            if !authStore.hasResolvedInitialSession && !AppLaunchConfiguration.isRunningUIScenario {
                AuthLoadingView()
            } else if let session = authStore.session {
                AuthenticatedFinanceRoot(session: session, apiBaseURLString: authStore.apiBaseURLString)
            } else {
                AuthGateView()
            }
        }
        .animation(.easeInOut(duration: 0.32), value: authStore.isAuthenticated)
        .preferredColorScheme(.dark)
    }
}

private struct AuthenticatedFinanceRoot: View {
    let session: AuthSession
    let apiBaseURLString: String
    @EnvironmentObject private var authStore: AuthStore
    @StateObject private var store: FinanceStore

    init(session: AuthSession, apiBaseURLString: String) {
        self.session = session
        self.apiBaseURLString = apiBaseURLString
        _store = StateObject(
            wrappedValue: FinanceStore(
                storageKey: "MyFinance.workspace.\(session.accountID)",
                transactionDatabase: TransactionArchiveDatabase(fileURL: AuthenticatedFinanceRoot.archiveURL(for: session)),
                remoteBaseURLString: apiBaseURLString,
                remoteAccountID: session.accountID
            )
        )
    }

    var body: some View {
        ContentView()
            .environmentObject(store)
            .environmentObject(authStore)
    }

    private static func archiveURL(for session: AuthSession) -> URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("MyFinance", isDirectory: true)
            .appendingPathComponent("accounts", isDirectory: true)
            .appendingPathComponent(session.accountID, isDirectory: true)
            .appendingPathComponent("transaction-archive.json")
            ?? URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("transaction-archive.json")
    }
}

struct AuthGateView: View {
    @EnvironmentObject private var authStore: AuthStore
    @State private var mode: AuthMode = .signIn
    @State private var showForm = AppLaunchConfiguration.shouldLaunchAuthForm
    @State private var animateBackdrop = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""

    var body: some View {
        ZStack {
            FinanceBackground()
            animatedBackdrop

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: FinanceSpacing.sectionGap) {
                    welcomeHeader

                    if showForm {
                        authForm
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        welcomePanel
                            .transition(.opacity.combined(with: .scale(scale: 0.98)))
                    }
                }
                .padding(.horizontal, FinanceSpacing.screenPadding)
                .padding(.top, 28)
                .padding(.bottom, 32)
            }
        }
        .accessibilityIdentifier("auth.gate")
        .onAppear {
            withAnimation(.easeInOut(duration: 6).repeatForever(autoreverses: true)) {
                animateBackdrop = true
            }
        }
    }

    private var animatedBackdrop: some View {
        ZStack {
            Circle()
                .fill(FinanceTheme.info.opacity(0.16))
                .frame(width: 260, height: 260)
                .blur(radius: 74)
                .offset(x: animateBackdrop ? 116 : 40, y: animateBackdrop ? -250 : -198)

            Circle()
                .fill(FinanceTheme.accentMint.opacity(0.12))
                .frame(width: 220, height: 220)
                .blur(radius: 64)
                .offset(x: animateBackdrop ? -92 : -24, y: animateBackdrop ? 210 : 128)

            RoundedRectangle(cornerRadius: 46, style: .continuous)
                .fill(FinanceTheme.surfaceHigh.opacity(0.38))
                .frame(height: 180)
                .blur(radius: 34)
                .scaleEffect(animateBackdrop ? 1.03 : 0.98)
                .offset(y: -24)
        }
        .allowsHitTesting(false)
    }

    private var welcomeHeader: some View {
        VStack(alignment: .leading, spacing: 14) {
            StatusBadge(title: "Private by default", tint: FinanceTheme.accentLavender)

            Text("MyFinance")
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(FinanceTheme.ink)

            Text("See your month clearly.")
                .font(FinanceType.heroTitle())
                .foregroundStyle(FinanceTheme.ink)
                .fixedSize(horizontal: false, vertical: true)

            Text("Track spending, plan bills, ask AI.")
                .font(.subheadline)
                .foregroundStyle(FinanceTheme.secondaryInk)
                .lineSpacing(4)

            HStack(spacing: 10) {
                AuthTrustPoint(
                    title: "Plan cash flow",
                    detail: "Bills, buffer, and flexible spending in one view."
                )
                AuthTrustPoint(
                    title: "One account",
                    detail: "Use the same MyFinance login across web and app."
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var welcomePanel: some View {
        DarkSurfaceCard {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Your workspace")
                        .font(FinanceType.label())
                        .tracking(2)
                        .foregroundStyle(FinanceTheme.accentLavender)

                    Text("Cash flow, bills, and AI in one place.")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)

                    Text("Open your month and see what needs attention.")
                        .font(.subheadline)
                        .foregroundStyle(FinanceTheme.secondaryInk)
                }

                welcomeMotionCard

                HStack(spacing: 12) {
                    FinanceMetricBadge(
                        title: "Available after bills",
                        value: "$4,570",
                        tint: FinanceTheme.accentMint
                    )
                    FinanceMetricBadge(
                        title: "Next due",
                        value: "Mar 16",
                        tint: FinanceTheme.warning
                    )
                }

                Button("Open workspace") {
                    withAnimation(.spring(response: 0.5, dampingFraction: 0.92)) {
                        authStore.errorMessage = nil
                        showForm = true
                    }
                }
                .buttonStyle(FinancePrimaryButtonStyle())
            }
        }
    }

    private var welcomeMotionCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("FINANCIAL PREVIEW")
                    .font(FinanceType.label())
                    .tracking(2)
                    .foregroundStyle(FinanceTheme.mutedInk)

                Spacer()
                StatusBadge(title: "Live coach ready", tint: FinanceTheme.accentLavender)
            }

            HStack(alignment: .bottom, spacing: 12) {
                ForEach(Array([0.34, 0.56, 0.46, 0.72, 0.66].enumerated()), id: \.offset) { index, ratio in
                    Capsule()
                        .fill(index < 3 ? FinanceTheme.cyanGradient : FinanceTheme.chartGradient)
                        .frame(width: 14, height: animateBackdrop ? 34 + ratio * 62 : 26 + ratio * 40)
                        .animation(.easeInOut(duration: 0.9).delay(Double(index) * 0.08), value: animateBackdrop)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 8) {
                    Text("$4,570")
                        .financeMetricText(color: .white, size: 30)

                    Text("available after fixed bills")
                        .font(.caption)
                        .foregroundStyle(FinanceTheme.secondaryInk)

                    Text("AI flags when this buffer is at risk.")
                        .font(.caption)
                        .foregroundStyle(FinanceTheme.mutedInk)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 126)
                }
            }
        }
        .padding(18)
        .background(FinanceTheme.surfaceLow, in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous)
                .stroke(FinanceTheme.border, lineWidth: 1)
        )
    }

    private var authForm: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(mode == .signIn ? "Welcome back" : "Create your workspace")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(FinanceTheme.ink)

                    Text(
                        mode == .signIn
                            ? "Open your saved workspace."
                            : "Create your live MyFinance account."
                    )
                    .font(.subheadline)
                    .foregroundStyle(FinanceTheme.secondaryInk)
                }

                Picker("Mode", selection: $mode) {
                    ForEach(AuthMode.allCases) { authMode in
                        Text(authMode.rawValue).tag(authMode)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: mode) { _, _ in
                    authStore.errorMessage = nil
                }

                VStack(alignment: .leading, spacing: 14) {
                    if mode == .signUp {
                        authField(
                            "Full name",
                            text: $name,
                            keyboard: .default,
                            contentType: .name,
                            capitalization: .words
                        )
                    }

                    authField(
                        "Email",
                        text: $email,
                        keyboard: .emailAddress,
                        contentType: .emailAddress,
                        capitalization: .never
                    )

                    secureField("Password", text: $password)

                    if mode == .signUp {
                        secureField("Confirm password", text: $confirmPassword)
                    }
                }

                if let errorMessage = authStore.errorMessage {
                    Text(errorMessage)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(FinanceTheme.negative)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Button(mode == .signIn ? "Open my workspace" : "Create private workspace") {
                    Task {
                        await submit()
                    }
                }
                .buttonStyle(FinancePrimaryButtonStyle())
                .disabled(authStore.isSubmitting)

                HStack {
                    Button("Back") {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.9)) {
                            authStore.errorMessage = nil
                            showForm = false
                        }
                    }
                    .buttonStyle(FinanceGhostButtonStyle(tint: FinanceTheme.secondaryInk))

                    Spacer()

                    Text("Secured with your MyFinance account")
                        .font(.caption)
                        .foregroundStyle(FinanceTheme.mutedInk)
                }
            }
        }
    }

    private func authField(
        _ title: String,
        text: Binding<String>,
        keyboard: UIKeyboardType,
        contentType: UITextContentType?,
        capitalization: TextInputAutocapitalization?
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(FinanceTheme.secondaryInk)

            TextField(title, text: text)
                .keyboardType(keyboard)
                .textInputAutocapitalization(capitalization)
                .autocorrectionDisabled()
                .textContentType(contentType)
                .padding(.horizontal, 16)
                .padding(.vertical, 15)
                .background(FinanceTheme.surfaceHigh, in: RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous))
                .foregroundStyle(FinanceTheme.ink)
                .overlay(
                    RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous)
                        .stroke(FinanceTheme.border, lineWidth: 1)
                )
        }
    }

    private func secureField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(FinanceTheme.secondaryInk)

            SecureField(title, text: text)
                .textContentType(.password)
                .padding(.horizontal, 16)
                .padding(.vertical, 15)
                .background(FinanceTheme.surfaceHigh, in: RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous))
                .foregroundStyle(FinanceTheme.ink)
                .overlay(
                    RoundedRectangle(cornerRadius: FinanceRadius.field, style: .continuous)
                        .stroke(FinanceTheme.border, lineWidth: 1)
                )
        }
    }

    private func submit() async {
        authStore.errorMessage = nil

        switch mode {
        case .signIn:
            await authStore.signIn(email: email, password: password)
        case .signUp:
            await authStore.signUp(name: name, email: email, password: password, confirmPassword: confirmPassword)
        }

        if authStore.isAuthenticated {
            password = ""
            confirmPassword = ""
        }
    }
}

private struct AuthBenefitRow: View {
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(FinanceTheme.accentMint.opacity(0.14))
                .frame(width: 28, height: 28)
                .overlay {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FinanceTheme.accentMint)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(FinanceTheme.ink)

                Text(detail)
                    .font(.caption)
                    .foregroundStyle(FinanceTheme.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct AuthTrustPoint: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(FinanceTheme.ink)

            Text(detail)
                .font(.caption2)
                .foregroundStyle(FinanceTheme.mutedInk)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(FinanceTheme.surface.opacity(0.72), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(FinanceTheme.border, lineWidth: 1)
        )
    }
}

struct AccountMenuButton: View {
    @EnvironmentObject private var authStore: AuthStore

    var body: some View {
        if let session = authStore.session {
            Menu {
                Text(session.name)
                Text(session.email)

                Button(role: .destructive) {
                    authStore.signOut()
                } label: {
                    Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                }
            } label: {
                HStack(spacing: 8) {
                    Circle()
                        .fill(FinanceTheme.infoSoft)
                        .frame(width: 32, height: 32)
                        .overlay {
                            Text(initials(for: session.name))
                                .font(.caption.weight(.bold))
                                .foregroundStyle(FinanceTheme.info)
                        }

                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(FinanceTheme.subtleInk)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(FinanceTheme.surfaceHigh, in: Capsule())
                .overlay(
                    Capsule()
                        .stroke(FinanceTheme.border, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private func initials(for name: String) -> String {
        let parts = name.split(separator: " ")
        let initials = parts.prefix(2).compactMap { $0.first }.map(String.init).joined()
        return initials.isEmpty ? "MF" : initials.uppercased()
    }
}

private struct AuthLoadingView: View {
    var body: some View {
        ZStack {
            FinanceBackground()

            VStack(spacing: 18) {
                ProgressView()
                    .tint(FinanceTheme.accentLavender)
                    .scaleEffect(1.1)

                Text("Connecting to MyFinance")
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(FinanceTheme.ink)

                Text("Restoring your secure workspace session.")
                    .font(.subheadline)
                    .foregroundStyle(FinanceTheme.secondaryInk)
            }
            .padding(28)
            .background(FinanceTheme.surfaceHigh.opacity(0.9), in: RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: FinanceRadius.panel, style: .continuous)
                    .stroke(FinanceTheme.border, lineWidth: 1)
            )
            .padding(FinanceSpacing.screenPadding)
        }
    }
}
