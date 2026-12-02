@testable import Geografy_Core_Common
import Testing

@Suite("Count options")
struct CountOptionsTests {
    @Test("With 11 to play, 10 stays and 20 goes, since 20 plays the same as All")
    func dropsCountsThatCoverEverything() {
        let offered = [10, 20, nil].filter { CountOptions.isOffered($0, available: 11) }
        #expect(offered == [10, nil])
    }

    @Test("A count equal to what there is plays the same as All")
    func equalCountGoes() {
        #expect(!CountOptions.isOffered(12, available: 12))
    }

    @Test("All is always offered, even with nothing to play")
    func allStays() {
        #expect(CountOptions.isOffered(nil, available: 0))
        #expect(!CountOptions.isOffered(5, available: 0))
    }

    @Test("A saved count shows as All while it covers everything, and as itself once there are more")
    func savedCountFollowsWhatThereIs() {
        #expect(CountOptions.shown(20, available: 11) == nil)
        #expect(CountOptions.shown(20, available: 45) == 20)
        #expect(CountOptions.shown(nil, available: 45) == nil)
    }
}
