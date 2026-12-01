import Geografy_Core_Common
#if !os(tvOS)
import Geografy_Core_Map

// MARK: - Game Setup
/// The rounds the host picks for games played on the map, once its shapes are loaded.
extension LocalMultiplayerCoordinator {
    /// Picks the countries the same way a solo game does.
    func makePinDropSetup() async -> LocalGameSetup? {
        let shapes = await geoJSONCache.loadShapes()
        var generator = SystemRandomNumberGenerator()
        let rounds = PinDropGame.makeRounds(
            for: pinDropConfiguration,
            countries: countryDataService.countries,
            shapes: shapes,
            using: &generator
        )
        return rounds.isEmpty ? nil : .pinDrop(countryCodes: rounds.map(\.country.code))
    }

    /// Asks only about countries drawn on the puzzle's map, as a solo puzzle does.
    func makeMapPuzzleSetup() async -> LocalGameSetup? {
        let shapes = await geoJSONCache.loadShapes()
        guard let outline = await ContinentOutline.puzzleOutline(for: mapPuzzleContinent, shapes: shapes) else {
            return nil
        }
        let countries = MapPuzzleRules.countries(
            in: mapPuzzleContinent,
            from: countryDataService.countries,
            drawn: Set(outline.countryPaths.keys)
        )
        let rounds = MapPuzzleRules.makeRounds(from: countries, requested: mapPuzzleQuestionCount)
        return rounds.isEmpty ? nil : .mapPuzzle(rounds: rounds)
    }
}
#endif
