#if !os(tvOS)
import Geografy_Core_DesignSystem
import SwiftUI

/// The rooms open on phones nearby, each with its host, its game, and who's in, so joining is picking a room rather
/// than a person. A room in a match or full shows so, and can't be joined.
struct NearbyRoomsSection: View {
    // MARK: - Properties
    @Environment(\.openURL) private var openURL

    let coordinator: LocalMultiplayerCoordinator
    /// False until this player has a name for the others to see.
    let canJoin: Bool
    let onJoin: (RoomListing) -> Void

    // MARK: - Body
    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            SectionHeaderView(title: "Rooms Nearby", icon: "dot.radiowaves.left.and.right")
            if coordinator.transport.isDiscoveryBlocked {
                localNetworkCallout
            } else if listed.isEmpty {
                LoadingView(String(localized: "Looking for rooms nearby…", bundle: .module))
                    .padding(.vertical, DesignSystem.Spacing.lg)
            } else {
                RowListCard(
                    listed,
                    dividerInset: RowListCardLayout.dividerInset(after: RowListCardLayout.iconBadgeWidth),
                    menu: menu
                ) { listing in
                    roomButton(listing)
                }
            }
            if let unreachable = coordinator.unreachableRoomName {
                Text("Couldn't reach \(unreachable). Move closer and try again.")
                    .font(DesignSystem.Font.caption)
                    .foregroundStyle(DesignSystem.Color.textSecondary)
            }
        }
    }
}

// MARK: - Subviews
private extension NearbyRoomsSection {
    var localNetworkCallout: some View {
        Callout(tint: DesignSystem.Color.warning, action: openSettings) {
            Label(
                "Turn on Local Network for Geografy in Settings to see rooms nearby.",
                systemImage: "wifi.exclamationmark"
            )
                .font(DesignSystem.Font.subheadline)
                .foregroundStyle(DesignSystem.Color.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    func roomButton(_ listing: RoomListing) -> some View {
        Button {
            onJoin(listing)
        } label: {
            RoomListingRow(listing: listing, status: status(of: listing))
                .rowListCardRow()
        }
        .buttonStyle(PressButtonStyle())
        .disabled(!isJoinable(listing))
        .accessibilityLabel(listing.title)
        .accessibilityValue(Text("\(listing.gameTitle), \(status(of: listing))"))
        .accessibilityHint(isJoinable(listing) ? "Joins the room" : "")
    }
}

// MARK: - Helpers
private extension NearbyRoomsSection {
    /// While joining, only the room being joined, since looking for others stops meanwhile.
    var listed: [RoomListing] {
        coordinator.joiningRoom.map { [$0] } ?? coordinator.transport.rooms
    }

    func isJoinable(_ listing: RoomListing) -> Bool {
        canJoin && listing.canJoin && coordinator.joiningRoom == nil
    }

    func status(of listing: RoomListing) -> String {
        if coordinator.joiningRoom?.id == listing.id { return String(localized: "Joining…", bundle: .module) }
        if !listing.isOpen { return String(localized: "In a Game", bundle: .module) }
        if listing.isFull { return String(localized: "Full", bundle: .module) }
        return String(localized: "Join", bundle: .module)
    }

    var menu: RowListMenu<RoomListing> {
        RowListMenu(
            open: { listing in
                guard isJoinable(listing) else { return }
                onJoin(listing)
            },
            text: { "\($0.title) · \($0.gameTitle)" },
            preview: { listing in
                RoomListingRow(listing: listing, status: nil)
                    .padding(DesignSystem.Spacing.md)
            }
        )
    }

    func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}

// MARK: - Row
/// A room as the list shows it: its game's mark, whose room it is, what it plays and how full it is.
struct RoomListingRow: View {
    let listing: RoomListing
    /// Join, Joining…, Full, or In a Game; nil in a preview.
    let status: String?

    var body: some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            IconBadge(listing.gameIcon, color: LocalMultiplayerEntryScreen.color, size: .small)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                Text(listing.title)
                    .font(DesignSystem.Font.headline)
                    .foregroundStyle(DesignSystem.Color.textPrimary)
                Text(subtitle)
                    .font(DesignSystem.Font.caption)
                    .foregroundStyle(DesignSystem.Color.textSecondary)
            }
            Spacer(minLength: DesignSystem.Spacing.xs)
            if let status {
                Text(status)
                    .font(DesignSystem.Font.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(
                        listing.canJoin ? LocalMultiplayerEntryScreen.color : DesignSystem.Color.textSecondary
                    )
            }
        }
    }

    private var subtitle: String {
        let players = String(
            localized: "\(listing.playerCount) of \(RoomSnapshot.capacity) players",
            bundle: .module
        )
        return "\(listing.gameTitle) · \(players)"
    }
}
#endif
