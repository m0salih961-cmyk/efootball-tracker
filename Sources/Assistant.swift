import SwiftUI
import SwiftData

struct AssistantView: View {
    @AppStorage("backendURL") private var backendURL = ""
    @AppStorage("appToken") private var appToken = ""
    @Query private var players: [Player]
    @Query private var packs: [Pack]
    @Query private var tx: [CoinTx]
    @Query(sort: \Spin.date) private var spins: [Spin]
    @State private var question = ""
    @State private var messages: [String] = []
    @State private var busy = false

    var body: some View {
        VStack {
            List(messages.indices, id: \.self) { Text(messages[$0]) }
            if backendURL.isEmpty {
                Text("Not connected. Deploy the backend, then enter its address in Settings.").font(.footnote).foregroundStyle(.orange)
            }
            HStack {
                TextField("Ask about packs, coins, players", text: $question).textFieldStyle(.roundedBorder)
                Button(busy ? "…" : "Send") { Task { await send() } }
                    .disabled(busy || question.isEmpty || backendURL.isEmpty)
            }.padding()
        }
        .navigationTitle("AI Assistant")
    }

    private var context: String {
        let p = players.map { "\($0.name)\($0.isSample ? " [sample]" : ""): \($0.category.rawValue) \($0.position) \($0.rating)" }
        let k = packs.map { "\($0.name)\($0.isSample ? " [sample]" : ""): \($0.cost) coins, \($0.topPlayers)/\($0.totalPlayers), ends \($0.end.ISO8601Format())" }
        let coins = Wallet.balance(tx, free: true) + Wallet.balance(tx, free: false)
        let s = spins.suffix(100).map { "\($0.date.ISO8601Format()) \($0.success ? "epic" : "miss")" }
        return "Coins: \(coins)\nPlayers: \(p.joined(separator: "; "))\nPacks: \(k.joined(separator: "; "))\nSpins: \(s.joined(separator: "; "))"
    }

    @MainActor private func send() async {
        let q = question
        question = ""; busy = true; messages.append("You: \(q)")
        defer { busy = false }
        guard let url = URL(string: backendURL), url.scheme == "https" else {
            messages.append("The backend address must start with https://"); return
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.setValue(appToken, forHTTPHeaderField: "x-app-token")
        do {
            req.httpBody = try JSONSerialization.data(withJSONObject: ["question": q, "context": context])
            let (data, response) = try await URLSession.shared.data(for: req)
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            guard (response as? HTTPURLResponse)?.statusCode == 200, let answer = json?["answer"] as? String else {
                messages.append("Error: \(json?["error"] as? String ?? "unexpected reply")"); return
            }
            messages.append("AI: \(answer)")
        } catch {
            messages.append("Error: \(error.localizedDescription)")
        }
    }
}

struct SettingsView: View {
    @AppStorage("theme") private var theme = "dark"
    @AppStorage("userName") private var userName = ""
    @AppStorage("backendURL") private var backendURL = ""
    @AppStorage("appToken") private var appToken = ""

    var body: some View {
        Form {
            TextField("Your name", text: $userName)
            Picker("Theme", selection: $theme) {
                Text("Dark").tag("dark"); Text("Light").tag("light"); Text("System").tag("system")
            }
            Section("AI backend") {
                TextField("https://…", text: $backendURL).textInputAutocapitalization(.never).autocorrectionDisabled().keyboardType(.URL)
                SecureField("App token", text: $appToken)
            }
            Section("About") {
                Text("Fan-made tracker. Not affiliated with Konami. Data stays on this phone, except what you send to the AI assistant.")
            }
        }
        .navigationTitle("Settings")
    }
}
