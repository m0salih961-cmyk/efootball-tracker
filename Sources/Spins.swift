import SwiftUI
import SwiftData
import Charts

let strategies = ["Right after release", "After daily reset", "Single spin", "Multiple spins", "No strategy"]

struct MoreView: View {
    var body: some View {
        NavigationStack {
            List {
                NavigationLink("First Spin Epic Predictor") { OddsView() }
                NavigationLink("Epic Sure Time Predictor") { TimingView() }
                NavigationLink("My strategy results") { StrategyView() }
                NavigationLink("AI assistant") { AssistantView() }
                NavigationLink("Settings") { SettingsView() }
            }
            .navigationTitle("Spins & AI")
        }
    }
}

struct OddsView: View {
    @State private var total = 150
    @State private var epics = 3
    @State private var spins = 1
    @State private var cost = 900

    var body: some View {
        Form {
            Section("Remaining in the pack") {
                LabeledContent("Total players") { TextField("Total", value: $total, format: .number).keyboardType(.numberPad) }
                LabeledContent("Epic players") { TextField("Epic", value: $epics, format: .number).keyboardType(.numberPad) }
                LabeledContent("Spins") { TextField("Spins", value: $spins, format: .number).keyboardType(.numberPad) }
                LabeledContent("Coins per spin") { TextField("Coins", value: $cost, format: .number).keyboardType(.numberPad) }
            }
            if let one = Odds.atLeastOne(total: total, epics: epics, spins: 1),
               let many = Odds.atLeastOne(total: total, epics: epics, spins: spins), cost >= 0 {
                Section("Probability") {
                    LabeledContent("First spin", value: one.formatted(.percent.precision(.fractionLength(2))))
                    LabeledContent("At least one in \(spins)", value: many.formatted(.percent.precision(.fractionLength(2))))
                    LabeledContent("Coins for \(spins)", value: "\(spins.multipliedReportingOverflow(by: cost).partialValue)")
                }
            } else {
                Text("Check the numbers: Epic players and spins cannot exceed total players.").foregroundStyle(.red)
            }
            Text("Assumes every remaining player is equally likely. If the game publishes different odds, use those. No Epic is guaranteed by this calculation unless it shows 100%.")
                .font(.footnote).foregroundStyle(.secondary)
        }
        .navigationTitle("First Spin")
    }
}

struct TimingView: View {
    @Environment(\.modelContext) private var ctx
    @Query(sort: \Spin.date, order: .reverse) private var spins: [Spin]
    @State private var date = Date()
    @State private var success = false
    @State private var first = true
    @State private var pack = ""
    @State private var strategy = "No strategy"

    private let periods: [(String, Range<Int>)] = [("Night", 0..<6), ("Morning", 6..<12), ("Afternoon", 12..<18), ("Evening", 18..<24)]
    private func hour(_ s: Spin) -> Int { Calendar.current.component(.hour, from: s.date) }

    var body: some View {
        List {
            Section("Record a spin") {
                DatePicker("Date and time", selection: $date, in: ...Date())
                TextField("Pack name", text: $pack)
                Toggle("Got an Epic", isOn: $success)
                Toggle("Was the first spin", isOn: $first)
                Picker("Strategy", selection: $strategy) { ForEach(strategies, id: \.self) { Text($0) } }
                Button("Save spin") {
                    ctx.insert(Spin(date: date, success: success, firstSpin: first, packName: pack, strategy: strategy))
                    date = Date(); success = false
                }
            }
            Section("Summary") {
                let wins = spins.filter(\.success).count
                LabeledContent("Spins recorded", value: "\(spins.count)")
                LabeledContent("Epic / no Epic", value: "\(wins) / \(spins.count - wins)")
                LabeledContent("Observed rate", value: spins.isEmpty ? "-" : (Double(wins) / Double(spins.count)).formatted(.percent.precision(.fractionLength(1))))
            }
            Section("By time of day") {
                ForEach(periods, id: \.0) { name, range in
                    let group = spins.filter { range.contains(hour($0)) }
                    let wins = group.filter(\.success).count
                    let ci = Odds.wilson(successes: wins, trials: group.count)
                    VStack(alignment: .leading) {
                        Text("\(name): \(wins) of \(group.count)")
                        if !group.isEmpty {
                            Text("Likely range \(Int(ci.0 * 100))–\(Int(ci.1 * 100))%\(group.count < 30 ? " · sample too small" : "")")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Section("24-hour chart (Epics)") {
                Chart(spins.filter(\.success)) {
                    BarMark(x: .value("Hour", hour($0)), y: .value("Epics", 1))
                }
                .chartXScale(domain: 0...24)
                .frame(height: 160)
            }
            Text("Past results do not predict the next spin. Spin time does not change the odds unless verified game rules say it does.")
                .font(.footnote).foregroundStyle(.secondary)
            Section("History") {
                ForEach(spins) { s in
                    Text("\(s.success ? "✅" : "❌") \(s.date.formatted(date: .abbreviated, time: .shortened)) \(s.packName)")
                }
                .onDelete { $0.map { spins[$0] }.forEach(ctx.delete) }
            }
        }
        .navigationTitle("Spin Timing")
    }
}

struct StrategyView: View {
    @Query private var spins: [Spin]
    var body: some View {
        List {
            Text("UNVERIFIED: these are your own experiences. Community sharing needs a server and is not built yet.")
                .font(.footnote).foregroundStyle(.orange)
            ForEach(strategies, id: \.self) { name in
                let group = spins.filter { $0.strategy == name }
                let wins = group.filter(\.success).count
                LabeledContent(name, value: group.isEmpty ? "No data" : "\(wins)/\(group.count) (\(wins * 100 / group.count)%)")
            }
        }
        .navigationTitle("Strategies")
    }
}
