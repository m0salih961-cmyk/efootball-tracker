import SwiftUI
import SwiftData

struct PlayersView: View {
    @Environment(\.modelContext) private var ctx
    @Query(sort: \Player.name) private var players: [Player]
    @State private var search = ""
    @State private var category: Category?
    @State private var position = "All"
    @State private var adding = false

    var shown: [Player] {
        players.filter { p in
            (category == nil || p.category == category) &&
            (position == "All" || p.position == position) &&
            (search.isEmpty || [p.name, p.club, p.country].contains { $0.localizedCaseInsensitiveContains(search) })
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Picker("Type", selection: $category) {
                    Text("All").tag(Category?.none)
                    ForEach(Category.allCases) { Text($0.rawValue).tag(Category?.some($0)) }
                }
                Picker("Position", selection: $position) {
                    ForEach(["All"] + Array(Set(players.map(\.position))).sorted(), id: \.self) { Text($0) }
                }
                ForEach(shown) { p in
                    NavigationLink { PlayerDetail(player: p) } label: {
                        HStack {
                            Text("\(p.rating)").font(.title3.bold()).foregroundStyle(.black)
                                .frame(width: 46, height: 56)
                                .background(p.category.color.gradient, in: RoundedRectangle(cornerRadius: 8))
                            VStack(alignment: .leading) {
                                Text(p.name).bold()
                                Text("\(p.category.rawValue) · \(p.position) · \(p.club)").font(.caption).foregroundStyle(.secondary)
                                if p.isSample { Text("SAMPLE DATA").font(.caption2).foregroundStyle(.orange) }
                            }
                            Spacer()
                            if p.favourite { Image(systemName: "star.fill").foregroundStyle(Color.gold) }
                        }
                    }
                }
                .onDelete { $0.map { shown[$0] }.forEach(ctx.delete) }
            }
            .searchable(text: $search, prompt: "Name, club or country")
            .navigationTitle("Players")
            .toolbar {
                NavigationLink("Compare") { CompareView() }
                Button { adding = true } label: { Image(systemName: "plus") }
            }
            .sheet(isPresented: $adding) { AddPlayer() }
        }
    }
}

struct PlayerDetail: View {
    @Bindable var player: Player
    var body: some View {
        List {
            Toggle("Favourite", isOn: $player.favourite)
            LabeledContent("Category", value: player.category.rawValue)
            LabeledContent("Country", value: player.country)
            LabeledContent("Club", value: player.club)
            LabeledContent("Position", value: player.position)
            LabeledContent("Playing style", value: player.style)
            LabeledContent("Skills", value: player.skills)
            LabeledContent("Status", value: player.availability)
            if let d = player.releaseDate { LabeledContent("Released", value: d.formatted(date: .abbreviated, time: .shortened)) }
            if let d = player.expiryDate { LabeledContent("Expires", value: d.formatted(date: .abbreviated, time: .shortened)) }
            Section("Stats") {
                ForEach(CompareView.stats(player), id: \.0) { LabeledContent($0.0, value: "\($0.1)") }
            }
        }
        .navigationTitle(player.name)
    }
}

struct CompareView: View {
    @Query(sort: \Player.name) private var players: [Player]
    @State private var a: Player?
    @State private var b: Player?

    static func stats(_ p: Player) -> [(String, Int)] {
        [("Overall", p.rating), ("Speed", p.speed), ("Acceleration", p.acceleration), ("Finishing", p.finishing),
         ("Passing", p.passing), ("Dribbling", p.dribbling), ("Physical contact", p.physical), ("Defensive awareness", p.defending)]
    }

    var body: some View {
        List {
            picker("Player 1", $a)
            picker("Player 2", $b)
            if let a, let b {
                ForEach(Array(zip(Self.stats(a), Self.stats(b))), id: \.0.0) { pair in
                    let (x, y) = pair
                    HStack {
                        Text("\(x.1)").bold().foregroundStyle(x.1 >= y.1 ? .green : .secondary).frame(width: 40)
                        Text(x.0).frame(maxWidth: .infinity)
                        Text("\(y.1)").bold().foregroundStyle(y.1 >= x.1 ? .green : .secondary).frame(width: 40)
                    }
                }
                LabeledContent("Style", value: "\(a.style) / \(b.style)")
                LabeledContent("Skills", value: "\(a.skills) / \(b.skills)")
            }
        }
        .navigationTitle("Compare")
    }

    private func picker(_ title: String, _ sel: Binding<Player?>) -> some View {
        Picker(title, selection: sel) {
            Text("Choose").tag(Player?.none)
            ForEach(players) { Text($0.name).tag(Player?.some($0)) }
        }
    }
}

struct AddPlayer: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var club = ""
    @State private var country = ""
    @State private var position = "CF"
    @State private var style = ""
    @State private var skills = ""
    @State private var category = Category.epic
    @State private var rating = 90
    @State private var stats = Array(repeating: 70, count: 7)
    @State private var start = Date()
    @State private var end = Date().addingTimeInterval(7 * 86400)
    private let labels = ["Speed", "Acceleration", "Finishing", "Passing", "Dribbling", "Physical", "Defending"]
    private let positions = ["GK", "CB", "LB", "RB", "DMF", "CMF", "LMF", "RMF", "AMF", "LWF", "RWF", "SS", "CF"]

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                TextField("Club", text: $club)
                TextField("Country", text: $country)
                Picker("Type", selection: $category) { ForEach(Category.allCases) { Text($0.rawValue).tag($0) } }
                Picker("Position", selection: $position) { ForEach(positions, id: \.self) { Text($0) } }
                TextField("Playing style", text: $style)
                TextField("Skills", text: $skills)
                Stepper("Overall \(rating)", value: $rating, in: 40...120)
                ForEach(0..<7, id: \.self) { i in Stepper("\(labels[i]) \(stats[i])", value: $stats[i], in: 1...120) }
                DatePicker("Release", selection: $start)
                DatePicker("Expiry", selection: $end, in: start...)
            }
            .navigationTitle("New player")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        ctx.insert(Player(name: name, category: category, country: country, club: club, position: position,
                                          rating: rating, style: style, skills: skills, stats: stats,
                                          releaseDate: start, expiryDate: end))
                        dismiss()
                    }.disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
