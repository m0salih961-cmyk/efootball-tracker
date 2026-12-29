import Foundation
import UserNotifications
import SwiftData

enum Odds {
    /// Chance of at least one Epic in `spins` draws without replacement, 0...1
    static func atLeastOne(total: Int, epics: Int, spins: Int) -> Double? {
        guard total > 0, epics >= 0, epics <= total, spins >= 0, spins <= total else { return nil }
        var miss = 1.0
        for i in 0..<spins {
            miss *= Double(max(0, total - epics - i)) / Double(total - i)
        }
        return 1 - miss
    }

    /// 95% Wilson interval: shows how little a small sample proves
    static func wilson(successes: Int, trials: Int) -> (Double, Double) {
        guard trials > 0 else { return (0, 1) }
        let n = Double(trials), p = Double(successes) / n, z = 1.96
        let d = 1 + z * z / n
        let c = p + z * z / (2 * n)
        let m = z * sqrt(p * (1 - p) / n + z * z / (4 * n * n))
        return (max(0, (c - m) / d), min(1, (c + m) / d))
    }
}

enum Wallet {
    static func balance(_ tx: [CoinTx], free: Bool) -> Int {
        tx.filter { $0.isFree == free }.reduce(0) { $0 + $1.amount }
    }
}

enum Notifier {
    static func schedule(name: String, end: Date) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { ok, _ in
            guard ok else { return }
            for hours in [24, 6, 1] {
                let wait = end.addingTimeInterval(Double(-hours * 3600)).timeIntervalSinceNow
                guard wait > 0 else { continue }
                let content = UNMutableNotificationContent()
                content.title = "Pack expiring"
                content.body = "\(name) ends in \(hours) hour(s)."
                content.sound = .default
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: wait, repeats: false)
                center.add(UNNotificationRequest(identifier: "\(name)-\(hours)", content: content, trigger: trigger))
            }
        }
    }
    static func cancel(name: String) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [24, 6, 1].map { "\(name)-\($0)" })
    }
}

enum SampleData {
    @MainActor static func seedIfNeeded(_ ctx: ModelContext) {
        guard !UserDefaults.standard.bool(forKey: "seeded") else { return }
        let now = Date(), day = 86_400.0
        let players: [(String, Category, String, [Int])] = [
            ("Sample Striker", .epic, "CF", [88, 87, 92, 72, 85, 80, 40]),
            ("Sample Playmaker", .bigTime, "AMF", [82, 85, 76, 93, 90, 68, 52]),
            ("Sample Defender", .showTime, "CB", [80, 76, 45, 70, 66, 90, 91]),
            ("Sample Keeper", .featured, "GK", [60, 62, 30, 65, 40, 84, 50])
        ]
        for p in players {
            ctx.insert(Player(name: p.0, category: p.1, country: "Sample Country", club: "Sample Club",
                              position: p.2, rating: 90, style: "Sample style", skills: "Sample skill",
                              stats: p.3, isSample: true, releaseDate: now - day, expiryDate: now + 6 * day))
        }
        ctx.insert(Pack(name: "Sample Epic Pack", category: .epic, start: now - day, end: now + 3 * day,
                        cost: 900, totalPlayers: 150, topPlayers: 3, isSample: true))
        ctx.insert(Pack(name: "Sample Big Time Pack", category: .bigTime, start: now + 2 * day,
                        end: now + 9 * day, cost: 900, totalPlayers: 150, topPlayers: 3, isSample: true))
        ctx.insert(Reward(title: "Sample login reward", source: "Daily login", coins: 50, expires: now + 2 * day))
        do {
            try ctx.save()
            UserDefaults.standard.set(true, forKey: "seeded")
        } catch { print("Seed failed: \(error)") }
    }
}
