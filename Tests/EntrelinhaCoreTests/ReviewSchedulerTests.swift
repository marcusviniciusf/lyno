import XCTest
@testable import EntrelinhaCore

final class ReviewSchedulerTests: XCTestCase {
    func testResponseRenders() {
        XCTAssertEqual(next(hasResponse: true, requestInFlight: false, attempted: false, local: false, stable: 0), .render)
        XCTAssertEqual(next(hasResponse: true, requestInFlight: true, attempted: true, local: false, stable: 0), .render)
    }

    func testInFlightShowsBadgeOnlyWhenNothingLocalIsKnown() {
        XCTAssertEqual(next(requestInFlight: true, local: false), .showBadge)
        XCTAssertEqual(next(requestInFlight: true, local: true), .render)
    }

    func testAttemptedTextNeverReanalyzes() {
        XCTAssertEqual(next(attempted: true, local: false), .showBadge)
        XCTAssertEqual(next(attempted: true, local: true), .render)
        XCTAssertEqual(next(attempted: true, local: false, stable: 10), .showBadge)
    }

    func testLocalSuggestionsDoNotBlockTheAIAnalysis() {
        XCTAssertEqual(next(local: true, stable: 1.3), .analyze)
        XCTAssertEqual(next(local: false, stable: 1.3), .analyze)
    }

    func testWaitsForThePauseBeforeAnalyzing() {
        XCTAssertEqual(next(local: false, stable: 1.19), .wait)
        XCTAssertEqual(next(local: true, stable: 1.19), .render)
        XCTAssertEqual(next(local: true, stable: 1.21), .analyze)
    }

    private func next(
        hasResponse: Bool = false,
        requestInFlight: Bool = false,
        attempted: Bool = false,
        local: Bool = false,
        stable: Double = 2
    ) -> ReviewScheduler.Next {
        ReviewScheduler.next(hasResponse: hasResponse, requestInFlight: requestInFlight,
                             attemptedCurrentText: attempted, hasLocal: local, stableSeconds: stable)
    }
}
