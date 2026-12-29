import SwiftUI
import SwiftData

struct PacksView: View {
    @Environment(\.modelContext) private var ctx
    @Query(sort: \Pack.end) private var packs: [Pack]
    @State private var adding = false
    @State private var day = Date()
    @State private var calendarMode = false

    var body: some View {
        NavigationStack {
            List {
                Picker("View", selection: $calendarMode) {
                    Text("List").tag(false)
                    Text("Calendar").tag(true)
                }.pickerStyle(.segmented)
                if calendarMode {
                    DatePicker("Day", selection: $day, displayedComponents: .date).datePickerStyle(.graphical)
                    section("On this day", packs.filter {
                        let cal = Calendar.current
                        return cal.startOfDay(for: $0.start) <= day && cal.startOfDay(for: day) <= $0.end
                    })
                } else {
                    section("Active", packs.filter(\.isActive))
                    section("Upcoming", packs.filter(\.isUpcoming))
                    section("History (expired)", packs.filter(\.isExpired))
                }
            }
            .navigationTitle("Packs")
            .toolbar { Button { adding = true } label: { Image(systemName: "plus") } }
            .sheet(isPresented: $adding) { AddPack() }
        }
    }

    private func section(_ title: String, _ items: [Pack]) -> some View {
        Section(title) {
            ForEach(items) { p in
                VStack(alignment: .leading, spacing: 4) {
                    Text(p.name).bold().foregroundStyle(p.category.color)
                    Text("\(p.start.formatted(date: .abbreviated, time: .shortened)) → \(p.end.formatted(date: .abbreviated, time: .shortened))").font(.caption)
                    if !p.isExpired { Countdown(date: p.isUpcoming ? p.start : p.end).font(.title3) }
                    Text("\(p.cost) coins per spin · \(p.topPlayers) of \(p.totalPlayers)").font(.caption).foregroundStyle(.secondary)
                    if p.isSample {
                        Text("SAMPLE DATA").font(.caption2).foregroundStyle(.orange)
                    } else if !p.isExpired {
                        Button("Remind me before it ends") { Notifier.schedule(name: p.name, end: p.end) }.font(.caption)
                    }
                }
            }
            .onDelete { idx in
                for i in idx { Notifier.cancel(name: items[i].name); ctx.delete(items[i]) }
            }
        }
    }
}

struct AddPack: View {
    @Environment(\.modelContext) private var ctx
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var category = Category.epic
    @State private var start = Date()
    @State private var end = Date().addingTimeInterval(7 * 86400)
    @State private var cost = 900
    @State private var total = 150
    @State private var top = 3

    var body: some View {
        NavigationStack {
            Form {
                TextField("Pack name", text: $name)
                Picker("Type", selection: $category) { ForEach(Category.allCases) { Text($0.rawValue).tag($0) } }
                DatePicker("Starts", selection: $start)
                DatePicker("Ends", selection: $end, in: start...)
                LabeledContent("Coins per spin") { TextField("Coins", value: $cost, format: .number).keyboardType(.numberPad) }
                LabeledContent("Total players") { TextField("Total", value: $total, format: .number).keyboardType(.numberPad) }
                LabeledContent("Top-category players") { TextField("Top", value: $top, format: .number).keyboardType(.numberPad) }
            }
            .navigationTitle("New pack")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        ctx.insert(Pack(name: name, category: category, start: start, end: end, cost: cost, totalPlayers: total, topPlayers: top))
                        Notifier.schedule(name: name, end: end)
                        dismiss()
                    }.disabled(name.isEmpty || end <= start || cost < 0 || total < 1 || top < 0 || top > total)
                }
            }
        }
    }
}
