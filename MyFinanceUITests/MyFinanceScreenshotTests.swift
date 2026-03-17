import XCTest

private enum ScreenshotScenario: String {
    case login
    case dashboard
    case transactions
    case planner
    case coach
}

final class MyFinanceScreenshotTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testCaptureLogin() throws {
        captureScenario(
            .login,
            waitingFor: "auth.gate",
            attachmentName: "login"
        )
    }

    @MainActor
    func testCaptureDashboard() throws {
        captureScenario(
            .dashboard,
            waitingFor: "screen.dashboard",
            attachmentName: "dashboard"
        )
    }

    @MainActor
    func testCaptureTransactions() throws {
        captureScenario(
            .transactions,
            waitingFor: "screen.transactions",
            attachmentName: "transactions"
        )
    }

    @MainActor
    func testCapturePlanner() throws {
        captureScenario(
            .planner,
            waitingFor: "screen.planner",
            attachmentName: "planner"
        )
    }

    @MainActor
    func testCaptureCoach() throws {
        captureScenario(
            .coach,
            waitingFor: "screen.coach",
            attachmentName: "coach"
        )
    }

    private func captureScenario(
        _ scenario: ScreenshotScenario,
        waitingFor identifier: String,
        attachmentName: String
    ) {
        let app = XCUIApplication()
        app.launchEnvironment["MYFINANCE_UI_SCENARIO"] = scenario.rawValue
        app.launchEnvironment["MYFINANCE_UI_RESET"] = "1"
        app.launch()

        let screen = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        XCTAssertTrue(screen.waitForExistence(timeout: 6))

        XCUIDevice.shared.orientation = .portrait
        sleep(1)

        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = attachmentName
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
