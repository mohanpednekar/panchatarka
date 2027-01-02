import XCTest
@testable import PanchaPlay
import PuzzleMechanics

final class SquarePracticeTests: XCTestCase {
    func testFamilyNamespaceAndExistingSaveFormatAreIndependent() throws {
        var magic=try XCTUnwrap(SquarePractice.generate(family:.magic,difficulty:.beginner,seed:12345))
        let pandiagonal=try XCTUnwrap(SquarePractice.generate(family:.pandiagonal,difficulty:.easy,seed:12345))
        XCTAssertNotEqual(magic.family.saveKey,pandiagonal.family.saveKey)
        XCTAssertTrue(magic.id != pandiagonal.id)
        let cell=try XCTUnwrap(magic.entries.firstIndex{$0==nil})
        XCTAssertTrue(magic.enter(1,at:cell))
        let data=try XCTUnwrap(magic.snapshotData())
        let old=try XCTUnwrap(MagicSquareSession.restore(JSONDecoder().decode(MagicSquareSession.Snapshot.self,from:data)))
        XCTAssertEqual(old.entries,magic.entries)
        XCTAssertEqual(SquarePractice.restore(family:.magic,data:data)?.entries,magic.entries)
        let other=try XCTUnwrap(pandiagonal.snapshotData())
        XCTAssertEqual(SquarePractice.restore(family:.pandiagonal,data:other)?.entries,pandiagonal.entries)
        XCTAssertNil(SquarePractice.restore(family:.pandiagonal,data:data))
        XCTAssertNil(SquarePractice.restore(family:.magic,data:other))
    }

    func testCanonicalSnapshotBytesAndUnorderedLegacyRestore() throws {
        for family in SquareFamily.allCases {
            for level in [Difficulty.beginner, .easy] {
                var game = try XCTUnwrap(SquarePractice.generate(
                    family: family, difficulty: level, seed: 12345))
                // Save real accepted input, not just the initial givens.
                let blank = try XCTUnwrap(game.entries.firstIndex { $0 == nil })
                XCTAssertTrue(game.enter(try XCTUnwrap(game.symbols.first), at: blank))
                let data = try XCTUnwrap(game.snapshotData())
                let entries = String(decoding: try JSONEncoder().encode(game.entries), as: UTF8.self)
                let canonical: String
                let unordered: String
                switch game {
                case .magic(let session):
                    let snap = session.snapshot
                    canonical = #"{"difficulty":"\#(snap.difficulty.rawValue)","entries":\#(entries),"recipeVersion":\#(snap.recipeVersion),"seed":\#(snap.seed)}"#
                    unordered = #"{"seed":\#(snap.seed),"recipeVersion":\#(snap.recipeVersion),"entries":\#(entries),"difficulty":"\#(snap.difficulty.rawValue)"}"#
                case .pandiagonal(let session):
                    let snap = session.snapshot
                    canonical = #"{"difficulty":"\#(snap.difficulty.rawValue)","entries":\#(entries),"family":"\#(snap.family)","recipeVersion":\#(snap.recipeVersion),"seed":\#(snap.seed)}"#
                    unordered = #"{"seed":\#(snap.seed),"recipeVersion":\#(snap.recipeVersion),"family":"\#(snap.family)","entries":\#(entries),"difficulty":"\#(snap.difficulty.rawValue)"}"#
                }
                XCTAssertEqual(data, Data(canonical.utf8))
                for _ in 0..<16 {
                    XCTAssertEqual(game.snapshotData(), data)
                }
                // Decode the same real snapshot with the old, unsorted object
                // order; the accepted seed, entries, and visible board survive.
                let legacy = Data(unordered.utf8)
                XCTAssertNotEqual(legacy, data)
                let restored = try XCTUnwrap(SquarePractice.restore(family: family, data: legacy))
                XCTAssertEqual(restored.id, game.id)
                XCTAssertEqual(restored.givens, game.givens)
                XCTAssertEqual(restored.entries, game.entries)
                XCTAssertEqual(restored.difficulty, game.difficulty)
                XCTAssertEqual(restored.snapshotData(), data)
                XCTAssertNil(SquarePractice.restore(family: family == .magic ? .pandiagonal : .magic,
                                                    data: legacy))
            }
        }
    }
}
