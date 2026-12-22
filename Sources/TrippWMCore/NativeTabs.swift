import CoreGraphics

/// Tells native tabs apart from windows. AppKit keeps every tab of a window as
/// a window of its own: selecting or closing a tab takes one window off screen
/// and shows another at the same place. The incoming one takes over the
/// outgoing one's slot, so a tab group stays one window in the layout.
public enum NativeTabs {
    /// A window in the layout, with the frames it was last known at.
    public struct Tile: Equatable, Sendable {
        public let id: WindowID
        public let frames: [CGRect]

        public init(id: WindowID, frames: [CGRect]) {
            self.id = id
            self.frames = frames
        }
    }

    /// A window on screen that is not in the layout.
    public struct Candidate: Equatable, Sendable {
        public let id: WindowID
        public let frame: CGRect

        public init(id: WindowID, frame: CGRect) {
            self.id = id
            self.frame = frame
        }
    }

    /// Pairs the tiles of one app whose windows left the screen with the tabs
    /// that took their place. Only origins have to match, because an app may
    /// not accept the exact size of its tile. When several candidates match a
    /// tile, only the focused one is accepted.
    public static func replacements(
        for gone: [Tile],
        candidates: [Candidate],
        focused: WindowID?
    ) -> [(old: WindowID, new: WindowID)] {
        var free = candidates
        var result: [(old: WindowID, new: WindowID)] = []
        for tile in gone {
            let matches = free.filter { sharesOrigin($0.frame, with: tile) }
            guard let match = matches.count == 1
                ? matches[0]
                : matches.first(where: { $0.id == focused })
            else { continue }
            free.removeAll { $0.id == match.id }
            result.append((tile.id, match.id))
        }
        return result
    }

    public static func sharesOrigin(_ frame: CGRect, with tile: Tile) -> Bool {
        tile.frames.contains { near($0.minX, frame.minX) && near($0.minY, frame.minY) }
    }

    /// Whether a new window exactly covers a tile of its app. It may be a tab
    /// whose predecessor has not left the screen yet.
    public static func covers(_ frame: CGRect, _ tile: Tile) -> Bool {
        tile.frames.contains {
            near($0.minX, frame.minX) && near($0.minY, frame.minY)
                && near($0.width, frame.width) && near($0.height, frame.height)
        }
    }

    private static func near(_ a: CGFloat, _ b: CGFloat) -> Bool {
        abs(a - b) <= 2
    }
}
