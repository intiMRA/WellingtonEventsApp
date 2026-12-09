import Testing
import SwiftUI
@testable import WellingtonEvents

struct PullToRefreshTriggerTests {
    private let pastThreshold = PullToRefreshTrigger.refreshDistance + 1
    private let belowThreshold = PullToRefreshTrigger.refreshDistance - 1

    @Test(arguments: [ScrollPhase.idle, .decelerating, .animating])
    func refreshesWhenReleasedPastThreshold(releasedTo phase: ScrollPhase) {
        #expect(PullToRefreshTrigger.shouldRefresh(from: .interacting, to: phase, pullDistance: pastThreshold))
    }

    @Test func refreshesWhenReleasedExactlyAtThreshold() {
        #expect(PullToRefreshTrigger.shouldRefresh(from: .interacting, to: .decelerating, pullDistance: PullToRefreshTrigger.refreshDistance))
    }

    @Test func doesNotRefreshWhileStillDragging() {
        #expect(!PullToRefreshTrigger.shouldRefresh(from: .interacting, to: .interacting, pullDistance: pastThreshold))
    }

    @Test func doesNotRefreshWhenReleasedBelowThreshold() {
        #expect(!PullToRefreshTrigger.shouldRefresh(from: .interacting, to: .decelerating, pullDistance: belowThreshold))
    }

    @Test func doesNotRefreshWhenPhaseChangeIsNotARelease() {
        #expect(!PullToRefreshTrigger.shouldRefresh(from: .animating, to: .idle, pullDistance: pastThreshold))
    }
}
