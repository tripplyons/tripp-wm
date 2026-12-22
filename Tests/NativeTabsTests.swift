import CoreGraphics
import Testing
import TrippWMCore

private let left = CGRect(x: 0, y: 30, width: 500, height: 600)
private let right = CGRect(x: 500, y: 30, width: 500, height: 600)

private func pairs(
    _ gone: [NativeTabs.Tile], _ candidates: [NativeTabs.Candidate], focused: WindowID? = nil
) -> [[WindowID]] {
    NativeTabs.replacements(for: gone, candidates: candidates, focused: focused).map { [$0.old, $0.new] }
}

struct NativeTabsTests {
    @Test
    func theTabShownInPlaceOfAnotherReplacesIt() {
        #expect(pairs([.init(id: 1, frames: [left])], [.init(id: 2, frame: left)]) == [[1, 2]])
    }

    @Test
    func aWindowElsewhereIsNotATab() {
        #expect(pairs([.init(id: 1, frames: [left])], [.init(id: 2, frame: right)]).isEmpty)
    }

    @Test
    func aTabSmallerThanItsTileStillMatches() {
        let clamped = CGRect(x: 1, y: 30, width: 493, height: 588)
        #expect(pairs([.init(id: 1, frames: [left])], [.init(id: 2, frame: clamped)]) == [[1, 2]])
    }

    @Test
    func focusDecidesBetweenSeveralMatches() {
        let gone = [NativeTabs.Tile(id: 1, frames: [left])]
        let candidates = [NativeTabs.Candidate(id: 2, frame: left), .init(id: 3, frame: left)]
        #expect(pairs(gone, candidates).isEmpty)
        #expect(pairs(gone, candidates, focused: 3) == [[1, 3]])
    }

    @Test
    func oneTabReplacesOnlyOneTile() {
        let gone = [NativeTabs.Tile(id: 1, frames: [left]), .init(id: 2, frames: [left])]
        #expect(pairs(gone, [.init(id: 3, frame: left)]) == [[1, 3]])
    }

    @Test
    func coveringATileNeedsTheSameSize() {
        let tile = NativeTabs.Tile(id: 1, frames: [left])
        #expect(NativeTabs.covers(left, tile))
        #expect(!NativeTabs.covers(CGRect(x: 0, y: 30, width: 300, height: 600), tile))
    }

    @Test
    func replacingKeepsTheSlotWidthAndFocus() {
        var state = WMState()
        let frame = CGRect(x: 0, y: 0, width: 1000, height: 600)
        state.setMonitors([Monitor(id: 1, frame: frame, visibleFrame: frame)])
        for id: WindowID in [1, 2, 3] {
            state.addWindow(id)
            state.focus(id)
        }
        state.focus(2)
        state.perform(.maximizeColumn)
        let before = state.workspace(named: "1")
        state.replaceWindow(2, with: 9)
        let after = state.workspace(named: "1")
        #expect(after?.columns.map(\.windows) == [[1], [9], [3]])
        #expect(after?.columns[1].isFullWidth == true)
        #expect(after?.viewOffset == before?.viewOffset)
        #expect(state.focusedWindow == 9)
        #expect(!state.contains(2))
    }

    @Test
    func replacingKeepsAFloatingWindowFloatingOnItsHiddenWorkspace() {
        var state = WMState()
        state.addWindow(1, floating: true, workspace: "4")
        state.focus(1)
        state.replaceWindow(1, with: 2)
        #expect(state.isFloating(2))
        #expect(state.workspaceName(of: 2) == "4")
        #expect(state.workspace(named: "4")?.focusedFloating == 2)
    }

    @Test
    func replacingWithAWindowAlreadyInTheLayoutDoesNothing() {
        var state = WMState()
        state.addWindow(1)
        state.addWindow(2)
        state.replaceWindow(1, with: 2)
        #expect(state.contains(1))
        #expect(state.workspace(named: "1")?.allWindows.count == 2)
    }
}
