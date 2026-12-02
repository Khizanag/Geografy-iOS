/// What a count picker offers when there are only so many to play, such as 10, 20, or All of the cards due.
/// A count at or above what there is plays the same as All, so it isn't offered, and a saved count it covers
/// shows as All until there are more again. `nil` is All.
public enum CountOptions {
    /// Whether a count still plays differently from All.
    public static func isOffered(_ count: Int?, available: Int) -> Bool {
        count.map { $0 < available } ?? true
    }

    /// The option a saved count plays as: itself while there are more than it, All once it covers them all.
    public static func shown(_ count: Int?, available: Int) -> Int? {
        isOffered(count, available: available) ? count : nil
    }
}
