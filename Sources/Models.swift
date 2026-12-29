import Foundation
import SwiftData
import SwiftUI

enum Category: String, Codable, CaseIterable, Identifiable {
    case epic = "Epic", bigTime = "Big Time", showTime = "Show Time", highlight = "Highlight"
    case potw = "POTW", featured = "Featured", special = "Special"
    var id: String { rawValue }
    var color: Color {
        switch self {
        case .epic: return .gold
        case .bigTime: return .blue
        case .showTime: return .purple
        case .highlight: return .orange
        case .potw: return .green
        case .featured: return .teal
        case .special: return .pink
        }
    }
}

extension Color { static let gold = Color(red: 0.85, green: 0.65, blue: 0.13) }

@Model final class Player {
    var name: String
    var category: Category
    var country: String
    var club: String
    var position: String
    var rating: Int
    var style: String
    var skills: String
    var speed: Int
    var acceleration: Int
    var finishing: Int
    var passing: Int
    var dribbling: Int
    var physical: Int
    var defending: Int
    var favourite: Bool = false
    var isSample: Bool = false
    var releaseDate: Date?
    var expiryDate: Date?

    init(name: String, category: Category, country: String, club: String, position: String,
         rating: Int, style: String, skills: String, stats: [Int], isSample: Bool = false,
         releaseDate: Date? = nil, expiryDate: Date? = nil) {
        self.name = name; self.category = category; self.country = country; self.club = club
        self.position = position; self.rating = rating; self.style = style; self.skills = skills
        let s = stats + Array(repeating: 0, count: max(0, 7 - stats.count))
        speed = s[0]; acceleration = s[1]; finishing = s[2]; passing = s[3]
        dribbling = s[4]; physical = s[5]; defending = s[6]
        self.isSample = isSample; self.releaseDate = releaseDate; self.expiryDate = expiryDate
    }

    var availability: String {
        guard let start = releaseDate, let end = expiryDate else { return "Dates not entered" }
        if Date() < start { return "Upcoming" }
        return Date() < end ? "Available" : "Expired"
    }
}

@Model final class Pack {
    var name: String
    var category: Category
    var start: Date
    var end: Date
    var cost: Int
    var totalPlayers: Int
    var topPlayers: Int
    var isSample: Bool

    init(name: String, category: Category, start: Date, end: Date, cost: Int,
         totalPlayers: Int, topPlayers: Int, isSample: Bool = false) {
        self.name = name; self.category = category; self.start = start; self.end = end
        self.cost = cost; self.totalPlayers = totalPlayers; self.topPlayers = topPlayers
        self.isSample = isSample
    }
    var isExpired: Bool { end <= Date() }
    var isUpcoming: Bool { start > Date() }
    var isActive: Bool { !isExpired && !isUpcoming }
}

@Model final class CoinTx {
    var date: Date
    var amount: Int   // positive = earned/bought, negative = spent
    var isFree: Bool
    var note: String
    init(amount: Int, isFree: Bool, note: String, date: Date = Date()) {
        self.amount = amount; self.isFree = isFree; self.note = note; self.date = date
    }
}

@Model final class Reward {
    var title: String
    var source: String
    var coins: Int
    var expires: Date
    var collectedAt: Date?
    init(title: String, source: String, coins: Int, expires: Date) {
        self.title = title; self.source = source; self.coins = coins; self.expires = expires
    }
}

@Model final class Spin {
    var date: Date
    var success: Bool
    var firstSpin: Bool
    var packName: String
    var strategy: String
    init(date: Date, success: Bool, firstSpin: Bool, packName: String, strategy: String) {
        self.date = date; self.success = success; self.firstSpin = firstSpin
        self.packName = packName; self.strategy = strategy
    }
}
