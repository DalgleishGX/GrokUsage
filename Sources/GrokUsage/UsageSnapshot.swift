import Foundation

struct ProductUsage: Identifiable, Equatable, Codable {
    let name: String
    let percent: Double

    var id: String { name }
}

struct UsageSnapshot: Equatable, Codable {
    var usedPercent: Double
    var resetsText: String?
    var resetsAt: Date?
    var products: [ProductUsage]
    var extraCreditsText: String?
    var planName: String?
    var fetchedAt: Date

    var remainingPercent: Double {
        max(0, 100 - usedPercent)
    }

    var menuTitle: String {
        "\(Int(usedPercent.rounded()))%"
    }

    var resetDisplay: String? {
        if let resetsAt {
            let remaining = resetsAt.timeIntervalSinceNow
            if remaining > 0 {
                let formatter = RelativeDateTimeFormatter()
                formatter.unitsStyle = .full
                return "Resets \(formatter.localizedString(for: resetsAt, relativeTo: Date()))"
            }
            return "Reset due"
        }
        return resetsText
    }
}

enum UsageState: Equatable {
    case signedOut
    case loading
    case ready(UsageSnapshot)
    case failed(String)
}
