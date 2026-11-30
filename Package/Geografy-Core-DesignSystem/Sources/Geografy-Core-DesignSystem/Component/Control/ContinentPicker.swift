import Geografy_Core_Common
import SwiftUI

/// A continent filter's choices, alike on every menu: All Continents, a line, then each continent with its own
/// globe. Two pickers on one selection, because a menu drops a divider or section inside a single picker.
public struct ContinentPicker: View {
    // MARK: - Properties
    @Binding private var selection: Country.Continent?
    private let continents: [Country.Continent]

    // MARK: - Init
    /// - Parameter continents: The ones to offer; every continent by default.
    public init(selection: Binding<Country.Continent?>, continents: [Country.Continent] = Country.Continent.allCases) {
        self._selection = selection
        self.continents = continents
    }

    // MARK: - Body
    public var body: some View {
        Picker(selection: $selection) {
            Label {
                Text("All Continents", bundle: .module)
            } icon: {
                Image(systemName: "globe")
            }
            .tag(Country.Continent?.none)
        } label: {
            Text("Continent", bundle: .module)
        }
        Divider()
        Picker(selection: $selection) {
            ForEach(continents, id: \.self) { continent in
                Label(continent.displayName, systemImage: continent.icon)
                    .tag(Optional(continent))
            }
        } label: {
            Text("Continent", bundle: .module)
        }
    }
}

// MARK: - Submenu
/// The continent filter inside a larger menu: a Continent submenu with the current choice under its name.
public struct ContinentSubmenu: View {
    // MARK: - Properties
    @Binding private var selection: Country.Continent?

    // MARK: - Init
    public init(selection: Binding<Country.Continent?>) {
        self._selection = selection
    }

    // MARK: - Body
    public var body: some View {
        Menu {
            ContinentPicker(selection: $selection)
        } label: {
            Label {
                Text("Continent", bundle: .module)
                Text(selection?.displayName ?? String(localized: "All Continents", bundle: .module))
            } icon: {
                Image(systemName: "globe.americas")
            }
        }
    }
}
