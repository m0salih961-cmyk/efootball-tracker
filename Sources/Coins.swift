import SwiftUI
import SwiftData
import Charts

struct CoinsView: View {
    @Environment(\.modelContext) private var ctx
    @Query(sort: \CoinTx.date, order: .reverse) private var tx: [CoinTx]
    @Query(sort: \Reward.expires) private var rewards: [Reward]
    @State private var amount = 0
    @State private var isFree = true
    @State private var note = ""
    @State private var target = 900
    @State private var rTitle = ""
    @State private var rCoins = 0
    @State private var rSource = "Daily login"
    @State private var rExpiry = Date().addingTimeInterval(86400)
    private let sources = ["Daily login", "Daily objective", "Weekly objective", "Campaign", "Event", "Mission", "Promotion", "Compensation", "Other"]

    private var earned: [CoinTx] { tx.filter { $0.isFree && $0.amount > 0 } }
    private func earnedIn(_ unit: Calendar.Component) -> Int {
        earned.filter { Calendar.current.isDate($0.date, equalTo: Date(), toGranularity: unit) }.reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        let free = Wallet.balance(tx, free: true), paid = Wallet.balance(tx, free: false)
        NavigationStack {
            List {
                Section("Balance") {
                    LabeledContent("Total", value: "\(free + paid)")
                    LabeledContent("Free", value: "\(free)")
                    LabeledContent("Purchased", value: "\(paid)")
                    LabeledContent("Spent", value: "\(-tx.filter { $0.amount < 0 }.reduce(0) { $0 + $1.amount })")
                }
                Section("Target pack") {
                    TextField("Target coins", value: $target, format: .number).keyboardType(.numberPad)
                    LabeledContent("Still needed", value: "\(max(0, target - free - paid))")
                }
                Section("Add or spend") {
                    TextField("Coins", value: $amount, format: .number).keyboardType(.numberPad)
                    Toggle("Free coins", isOn: $isFree)
                    TextField("Description", text: $note)
                    HStack {
                        Button("Add") { record(amount) }.disabled(amount <= 0)
                        Spacer()
                        Button("Spend", role: .destructive) { record(-amount) }
                            .disabled(amount <= 0 || amount > (isFree ? free : paid))
                    }.buttonStyle(.borderless)
                }
                Section("Free coins earned") {
                    LabeledContent("Today", value: "\(earnedIn(.day))")
                    LabeledContent("This week", value: "\(earnedIn(.weekOfYear))")
                    LabeledContent("This month", value: "\(earnedIn(.month))")
                    LabeledContent("All time", value: "\(earned.reduce(0) { $0 + $1.amount })")
                    if !earned.isEmpty {
                        Chart(earned) { BarMark(x: .value("Day", $0.date, unit: .day), y: .value("Coins", $0.amount)) }.frame(height: 160)
                    }
                }
                Section("Rewards") {
                    ForEach(rewards) { r in
                        HStack {
                            VStack(alignment: .leading) {
                                Text("\(r.title) · \(r.coins)")
                                Text("\(r.source) · expires \(r.expires.formatted(date: .abbreviated, time: .shortened))").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if r.collectedAt != nil {
                                Text("Collected").foregroundStyle(.green)
                            } else if r.expires < Date() {
                                Text("Expired").foregroundStyle(.secondary)
                            } else {
                                Button("I got it") {
                                    r.collectedAt = Date()
                                    ctx.insert(CoinTx(amount: r.coins, isFree: true, note: r.title))
                                }.buttonStyle(.bordered)
                            }
                        }
                    }
                    .onDelete { $0.map { rewards[$0] }.forEach(ctx.delete) }
                }
                Section("New reward") {
                    TextField("Title", text: $rTitle)
                    TextField("Coins", value: $rCoins, format: .number).keyboardType(.numberPad)
                    Picker("Source", selection: $rSource) { ForEach(sources, id: \.self) { Text($0) } }
                    DatePicker("Expires", selection: $rExpiry)
                    Button("Save reward") {
                        ctx.insert(Reward(title: rTitle, source: rSource, coins: rCoins, expires: rExpiry))
                        rTitle = ""; rCoins = 0
                    }.disabled(rTitle.isEmpty || rCoins <= 0)
                }
                Section("History") {
                    ForEach(tx) { t in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(t.note.isEmpty ? (t.isFree ? "Free coins" : "Purchased coins") : t.note)
                                Text(t.date.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(t.amount > 0 ? "+\(t.amount)" : "\(t.amount)").foregroundStyle(t.amount > 0 ? .green : .red)
                        }
                    }
                }
            }
            .navigationTitle("Coins")
            .scrollDismissesKeyboard(.immediately)
        }
    }

    private func record(_ value: Int) {
        ctx.insert(CoinTx(amount: value, isFree: isFree, note: note))
        amount = 0; note = ""
    }
}
