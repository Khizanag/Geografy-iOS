#if !os(tvOS)
import Geografy_Core_DesignSystem
import SwiftUI

/// Who's in the room: the host first, crowned, then everyone who joined, each ready, getting ready, or reconnecting.
struct RoomPlayersSection: View {
    // MARK: - Properties
    let room: RoomSnapshot
    /// This phone's player, marked as You.
    let playerID: UUID

    // MARK: - Body
    var body: some View {
        VStack(alignment: .leading, spacing: DesignSystem.Spacing.sm) {
            SectionHeaderView(title: title, icon: "person.3.fill")
            RowListCard(
                room.players,
                dividerInset: RowListCardLayout.dividerInset(after: RowListCardLayout.iconBadgeWidth)
            ) { player in
                row(player)
            }
            if room.players.count == 1 {
                Text("Friends nearby see this room in Multiplayer and can join until the match starts.")
                    .font(DesignSystem.Font.caption)
                    .foregroundStyle(DesignSystem.Color.textSecondary)
            }
        }
    }
}

// MARK: - Subviews
private extension RoomPlayersSection {
    func row(_ player: RoomPlayer) -> some View {
        HStack(spacing: DesignSystem.Spacing.sm) {
            IconBadge(
                isHost(player) ? "crown.fill" : "person.fill",
                color: isHost(player) ? DesignSystem.Color.orange : LocalMultiplayerEntryScreen.color,
                size: .small
            )
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DesignSystem.Spacing.xxs) {
                Text(player.name)
                    .font(DesignSystem.Font.headline)
                    .foregroundStyle(DesignSystem.Color.textPrimary)
                Text(status(of: player))
                    .font(DesignSystem.Font.caption)
                    .foregroundStyle(DesignSystem.Color.textSecondary)
            }
            Spacer(minLength: DesignSystem.Spacing.xs)
            statusMark(player)
        }
        .rowListCardRow()
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    func statusMark(_ player: RoomPlayer) -> some View {
        if !player.isConnected {
            Image(systemName: "wifi.exclamationmark")
                .font(DesignSystem.Font.headline)
                .foregroundStyle(DesignSystem.Color.warning)
                .accessibilityHidden(true)
        } else if player.isReady, !isHost(player) {
            Image(systemName: "checkmark.circle.fill")
                .font(DesignSystem.Font.headline)
                .foregroundStyle(DesignSystem.Color.success)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Helpers
private extension RoomPlayersSection {
    var title: String {
        String(localized: "Players · \(room.players.count) of \(RoomSnapshot.capacity)", bundle: .module)
    }

    func isHost(_ player: RoomPlayer) -> Bool {
        player.id == room.hostID
    }

    func status(of player: RoomPlayer) -> String {
        let state: String = if !player.isConnected {
            String(localized: "Reconnecting…", bundle: .module)
        } else if isHost(player) {
            String(localized: "Host", bundle: .module)
        } else if player.isReady {
            String(localized: "Ready", bundle: .module)
        } else {
            String(localized: "Getting ready…", bundle: .module)
        }
        guard player.id == playerID else { return state }
        return String(localized: "You · \(state)", bundle: .module)
    }
}
#endif
