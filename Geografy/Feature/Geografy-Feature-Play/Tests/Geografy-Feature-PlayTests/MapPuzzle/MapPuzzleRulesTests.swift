import Geografy_Core_Common
@testable import Geografy_Feature_Play
import Testing

@Suite("MapPuzzleRules")
struct MapPuzzleRulesTests {
    @Test("A region is playable only with enough countries for every option", arguments: [
        (0, false),
        (3, false),
        (4, true),
        (54, true),
    ])
    func playable(countryCount: Int, expected: Bool) {
        #expect(MapPuzzleRules.isPlayable(countryCount: countryCount) == expected)
    }

    @Test("A round asks the chosen number, capped by the region, and none in a region too small", arguments: [
        (QuestionCount.ten, 0, 0),
        (.ten, 3, 0),
        (.ten, 4, 4),
        (.ten, 54, 10),
        (.five, 54, 5),
        (.fifty, 54, 50),
        (.fifty, 12, 12),
    ])
    func questionCount(requested: QuestionCount, countryCount: Int, expected: Int) {
        #expect(MapPuzzleRules.questionCount(requested: requested, countryCount: countryCount) == expected)
    }

    @Test("A typed name counts by its own spelling or a common other name", arguments: [
        ("United States", true),
        ("united states", true),
        ("USA", true),
        ("u.s.", true),
        ("  america ", true),
        ("Canada", false),
        ("United", false),
    ])
    func typedName(input: String, expected: Bool) {
        let unitedStates = SpeedRunNameIndexTests.makeCountry("US", "United States")
        #expect(MapPuzzleRules.accepts(input, for: unitedStates) == expected)
    }

    @Test("A typed name ignores accents and punctuation", arguments: ["Côte d'Ivoire", "cote divoire", "Ivory Coast"])
    func typedNameFolding(input: String) {
        let ivoryCoast = SpeedRunNameIndexTests.makeCountry("CI", "Côte d'Ivoire")
        #expect(MapPuzzleRules.accepts(input, for: ivoryCoast))
    }

    @Test("A country goes by its newer or shorter name too", arguments: [
        ("CZ", "Czech Republic", "Czechia"),
        ("TR", "Turkey", "Türkiye"),
        ("SZ", "Eswatini", "Swaziland"),
        ("LC", "Saint Lucia", "St. Lucia"),
    ])
    func otherNames(code: String, name: String, typed: String) {
        #expect(MapPuzzleRules.accepts(typed, for: SpeedRunNameIndexTests.makeCountry(code, name)))
    }

    @Test("The time estimate rounds up to whole minutes", arguments: [
        (0, 0),
        (1, 1),
        (5, 1),
        (10, 2),
    ])
    func estimatedMinutes(questionCount: Int, expected: Int) {
        #expect(MapPuzzleRules.estimatedMinutes(forQuestionCount: questionCount) == expected)
    }
}
