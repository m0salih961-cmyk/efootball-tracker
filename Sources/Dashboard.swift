import SwiftUI
import SwiftData

struct StatCard: View {
    let title: String, value: String, color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2.bold()).foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
    }
}

struct Countdown: View {
    let date: Date
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            let s = max(0, Int(date.timeIntervalSince(ctx.date)))
            Text(s == 0 ? "Ended" : String(format: "%dd %02dh %02dm %02ds", s / 86400, s % 86400 / 3600, s % 3600 / 60, s % 60))
                .monospacedDigit()
        }
    }
}

struct DashboardView: View {
    @Query private var tx: [CoinTx]
    @Query(sort: \Pack.end) private var packs: [Pack]
    @Query private var players: [Player]
    @Query(sort: \Reward.expires) private var rewards: [Reward]

    var body: some View {
        let free = Wallet.balance(tx, free: true), paid = Wallet.balance(tx, free: false)
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    StatCard(title: "Total coins", value: "\(free + paid)", color: Color.gold)
                    HStack {
                        StatCard(title: "Free", value: "\(free)", color: .green)
                        StatCard(title: "Purchased", value: "\(paid)", color: .blue)
                    }
                    HStack {
                        ForEach([Category.epic, .bigTime, .showTime]) { c in
                            StatCard(title: c.rawValue, value: "\(packs.filter { $0.isActive && $0.category == c }.count)", color: c.color)
                        }
                    }
                    Text("Packs").font(.headline)
                    ForEach(packs.filter { !$0.isExpired }) { p in
                        VStack(alignment: .leading) {
                            Text(p.name).bold().foregroundStyle(p.category.color)
                            HStack {
                                Text(p.isUpcoming ? "Starts in" : "Ends in")
                                Countdown(date: p.isUpcoming ? p.start : p.end)
                            }.font(.subheadline)
                        }
                    }
                    Text("New players (last 7 days)").font(.headline)
                    ForEach(players.filter { p in
                        guard let d = p.releaseDate else { return false }
                        return d <= Date() && d > Date().addingTimeInterval(-7 * 86400)
                    }) { p in
                        Text("\(p.name) · \(p.category.rawValue)\(p.isSample ? " (sample)" : "")")
                    }
                    Text("Free coin opportunities").font(.headline)
                    ForEach(rewards.filter { $0.collectedAt == nil && $0.expires > Date() }) { r in
                        Text("\(r.title): \(r.coins) coins")
                    }
                    Text("Favourites").font(.headline)
                    ForEach(players.filter(\.favourite)) { Text("\($0.name) (\($0.position))") }
                    Text("Announcements: no live source is connected yet.").font(.footnote).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .navigationTitle("eFootball Tracker")
        }
    }
}
