import AppIntents
import Foundation

/// Looking ahead or back: a tap on the tape moves both cities by an hour. It lets go by itself.
enum ShiftStore {
    static let holdsFor: TimeInterval = 120
    static let limit = 24

    private static func key(_ pair: String) -> String { "shift:" + pair }

    /// Hours away from now, and when that ends.
    static func current(_ pair: String, at now: Date = .now) -> (hours: Int, until: Date)? {
        guard let saved = UserDefaults.standard.array(forKey: key(pair)) as? [Double], saved.count == 2
        else { return nil }
        let until = Date(timeIntervalSince1970: saved[1])
        return until > now && saved[0] != 0 ? (Int(saved[0]), until) : nil
    }

    static func move(_ pair: String, by step: Int) {
        let hours = max(-limit, min(limit, (current(pair)?.hours ?? 0) + step))
        UserDefaults.standard.set([Double(hours), Date.now.addingTimeInterval(holdsFor).timeIntervalSince1970],
                                  forKey: key(pair))
    }

    static func reset(_ pair: String) {
        UserDefaults.standard.removeObject(forKey: key(pair))
    }
}

struct MoveIntent: AppIntent {
    static let title: LocalizedStringResource = "Move the Clock"
    static let isDiscoverable = false

    @Parameter(title: "Pair") var pair: String
    @Parameter(title: "Hours") var hours: Int

    init() {}
    init(pair: String, hours: Int) {
        self.pair = pair
        self.hours = hours
    }

    func perform() async throws -> some IntentResult {
        ShiftStore.move(pair, by: hours)
        return .result()
    }
}

struct BackToNowIntent: AppIntent {
    static let title: LocalizedStringResource = "Back to Now"
    static let isDiscoverable = false

    @Parameter(title: "Pair") var pair: String

    init() {}
    init(pair: String) { self.pair = pair }

    func perform() async throws -> some IntentResult {
        ShiftStore.reset(pair)
        return .result()
    }
}
