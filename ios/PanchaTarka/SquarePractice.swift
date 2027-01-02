import Foundation
import PuzzleMechanics

enum SquareFamily: String, CaseIterable, Sendable, Identifiable {
    case magic, pandiagonal
    var id: Self { self }
    var saveKey: String {
        switch self {
        case .magic: "panchatarka.practice.magic-square.v2"
        case .pandiagonal: PandiagonalSession.saveKey
        }
    }
    var supported: [Difficulty] {
        switch self {
        case .magic: MagicSquareSession.supported
        case .pandiagonal: PandiagonalSession.supported
        }
    }
}

enum SquarePractice: Sendable {
    case magic(MagicSquareSession)
    case pandiagonal(PandiagonalSession)

    var family: SquareFamily { switch self { case .magic: .magic; case .pandiagonal: .pandiagonal } }
    var difficulty: Difficulty { switch self { case .magic(let x): x.puzzle.difficulty; case .pandiagonal(let x): x.puzzle.difficulty } }
    var id: String {
        switch self {
        case .magic(let x): x.puzzle.id
        case .pandiagonal(let x): "pandiagonal-\(x.puzzle.recipeVersion)-\(x.puzzle.difficulty.rawValue)-\(x.puzzle.seed)"
        }
    }
    var size: Int { switch self { case .magic(let x): x.puzzle.size; case .pandiagonal: PandiagonalPracticePuzzle.size } }
    var symbols: [Int] { switch self { case .magic(let x): x.puzzle.symbols; case .pandiagonal: PandiagonalPracticePuzzle.symbols } }
    var givens: [Int?] { switch self { case .magic(let x): x.puzzle.givens; case .pandiagonal(let x): x.puzzle.givens } }
    var entries: [Int?] { switch self { case .magic(let x): x.entries; case .pandiagonal(let x): x.entries } }
    var cellCount: Int { size*size }
    var magicTotal: Int { switch self { case .magic(let x): x.magicTotal; case .pandiagonal: PandiagonalPracticePuzzle.target } }
    var solved: Bool { switch self { case .magic(let x): x.solved; case .pandiagonal(let x): x.solved } }
    var conflicts: Set<Int> { switch self { case .magic(let x): x.conflicts; case .pandiagonal(let x): x.conflicts } }
    var hasProgress: Bool { switch self { case .magic(let x): x.hasProgress; case .pandiagonal(let x): x.hasProgress } }
    var filled: Int { switch self { case .magic(let x): x.filled; case .pandiagonal(let x): x.filled } }
    var canUndo: Bool { switch self { case .magic(let x): x.canUndo; case .pandiagonal(let x): x.canUndo } }
    func editable(_ i:Int) -> Bool { switch self { case .magic(let x): x.editable(i); case .pandiagonal(let x): x.editable(i) } }

    static func generate(family: SquareFamily,difficulty: Difficulty,seed: UInt64) -> Self? {
        switch family {
        case .magic: MagicSquareSession.generate(difficulty:difficulty,seed:seed).map(Self.magic)
        case .pandiagonal: PandiagonalSession.generate(difficulty:difficulty,seed:seed).map(Self.pandiagonal)
        }
    }
    static func restore(family: SquareFamily,data: Data) -> Self? {
        switch family {
        case .magic:
            guard let snapshot=try? JSONDecoder().decode(MagicSquareSession.Snapshot.self,from:data) else { return nil }
            return MagicSquareSession.restore(snapshot).map(Self.magic)
        case .pandiagonal:
            guard let snapshot=try? JSONDecoder().decode(PandiagonalSession.Snapshot.self,from:data) else { return nil }
            return PandiagonalSession.restore(snapshot).map(Self.pandiagonal)
        }
    }
    func snapshotData() -> Data? {
        // Match the other practice serializers: unchanged input produces
        // unchanged bytes, independent of the encoder's object-key order.
        // Existing unordered JSON records still decode through restore.
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        switch self {
        case .magic(let x): return try? encoder.encode(x.snapshot)
        case .pandiagonal(let x): return try? encoder.encode(x.snapshot)
        }
    }
    @discardableResult
    mutating func enter(_ value: Int?,at index:Int) -> Bool {
        switch self {
        case .magic(var x): let changed=x.enter(value,at:index);self = .magic(x);return changed
        case .pandiagonal(var x): let changed=x.enter(value,at:index);self = .pandiagonal(x);return changed
        }
    }
    /// Count only incorrect player entries, not empty squares or given
    /// numbers that happen to share a line with a mistaken entry.
    var wrongEnteredCells: Set<Int> {
        let answer: [Int]
        switch self {
        case .magic(let state): answer = state.puzzle.solution
        case .pandiagonal(let state): answer = state.puzzle.solution
        }
        return Set(entries.indices.filter { givens[$0] == nil && entries[$0] != nil && entries[$0] != answer[$0] })
    }
    mutating func clearWrongEntries() -> Bool {
        let wrong = wrongEnteredCells
        switch self {
        case .magic(var x): let changed = x.clearEntries(at: wrong); self = .magic(x); return changed
        case .pandiagonal(var x): let changed = x.clearEntries(at: wrong); self = .pandiagonal(x); return changed
        }
    }
    mutating func restart() {
        switch self {
        case .magic(var x): x.restart();self = .magic(x)
        case .pandiagonal(var x): x.restart();self = .pandiagonal(x)
        }
    }
    mutating func undo() {
        switch self {
        case .magic(var x): x.undo();self = .magic(x)
        case .pandiagonal(var x): x.undo();self = .pandiagonal(x)
        }
    }
}
