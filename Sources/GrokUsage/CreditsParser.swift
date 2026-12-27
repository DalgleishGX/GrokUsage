import Foundation

enum CreditsParser {
    static func snapshot(fromJSON data: Data, now: Date = Date()) -> UsageSnapshot? {
        guard let object = try? JSONSerialization.jsonObject(with: data) else { return nil }
        return snapshot(fromJSONObject: object, now: now)
    }

    static func snapshot(fromJSONObject object: Any, now: Date = Date()) -> UsageSnapshot? {
        guard let root = object as? [String: Any] else { return nil }
        let config = (root["config"] as? [String: Any]) ?? root

        let used = number(config["creditUsagePercent"] ?? config["credit_usage_percent"] ?? config["usedPercent"])
        let products = products(from: config["productUsage"] ?? config["product_usage"] ?? config["products"])
        let period = (config["currentPeriod"] as? [String: Any])
            ?? (config["current_period"] as? [String: Any])
            ?? [:]
        let resetsAt = date(period["end"])
            ?? date(config["billingPeriodEnd"] ?? config["billing_period_end"] ?? config["resetsAt"])

        guard used != nil || !products.isEmpty || resetsAt != nil else { return nil }

        let usedPercent = min(100, max(0, used ?? products.reduce(0) { $0 + $1.percent }))
        return UsageSnapshot(
            usedPercent: usedPercent,
            resetsText: resetsAt.map(formatReset),
            resetsAt: resetsAt,
            products: products,
            extraCreditsText: extraCredits(from: config),
            planName: string(config["planName"] ?? config["subscriptionTier"] ?? config["subscription_tier_display"]),
            fetchedAt: now
        )
    }

    static func snapshot(fromNormalizedJSON data: Data, now: Date = Date()) -> UsageFetchResult? {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        if bool(object["signedOut"]) == true {
            return .signedOut
        }
        if let snapshot = snapshot(fromJSONObject: object, now: now) {
            return .ready(snapshot)
        }
        if let message = string(object["error"]) {
            return .failed(message)
        }
        return nil
    }

    private static func products(from raw: Any?) -> [ProductUsage] {
        guard let entries = raw as? [Any] else { return [] }
        var found: [ProductUsage] = []
        for entry in entries {
            guard let item = entry as? [String: Any] else { continue }
            let percent = number(item["usagePercent"] ?? item["usage_percent"] ?? item["percent"]) ?? 0
            guard percent > 0 else { continue }
            let name = ProductNames.displayName(for: item["name"] ?? item["product"])
            found.append(ProductUsage(name: name, percent: percent))
        }
        return found.sorted { $0.percent > $1.percent }
    }

    private static func extraCredits(from config: [String: Any]) -> String? {
        if let text = string(config["extraCreditsText"] ?? config["extraCredits"]) {
            return text
        }
        let prepaid = config["prepaidBalance"] ?? config["prepaid_balance"]
        if let nested = prepaid as? [String: Any], let value = number(nested["val"] ?? nested["value"]) {
            return formatCredits(value)
        }
        if let value = number(prepaid) {
            return formatCredits(value)
        }
        return nil
    }

    private static func formatCredits(_ value: Double) -> String {
        if value == value.rounded() {
            return String(format: "$%.0f", value)
        }
        return String(format: "$%.2f", value)
    }

    private static func formatReset(_ date: Date) -> String {
        date.formatted(date: .abbreviated, time: .shortened)
    }

    private static func number(_ raw: Any?) -> Double? {
        switch raw {
        case let value as Double: return value
        case let value as Int: return Double(value)
        case let value as NSNumber: return value.doubleValue
        case let value as String: return Double(value)
        default: return nil
        }
    }

    private static func string(_ raw: Any?) -> String? {
        guard let value = raw as? String else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func bool(_ raw: Any?) -> Bool? {
        switch raw {
        case let value as Bool: return value
        case let value as NSNumber: return value.boolValue
        default: return nil
        }
    }

    private static func date(_ raw: Any?) -> Date? {
        if let text = raw as? String {
            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = iso.date(from: text) { return date }
            iso.formatOptions = [.withInternetDateTime]
            if let date = iso.date(from: text) { return date }
            return nil
        }
        if let nested = raw as? [String: Any], let seconds = number(nested["seconds"]) {
            let nanos = number(nested["nanos"]) ?? 0
            return Date(timeIntervalSince1970: seconds + nanos / 1_000_000_000)
        }
        if let seconds = number(raw), seconds > 1_000_000_000 {
            return Date(timeIntervalSince1970: seconds > 10_000_000_000 ? seconds / 1000 : seconds)
        }
        return nil
    }
}

enum UsageFetchResult {
    case signedOut
    case ready(UsageSnapshot)
    case failed(String)
}
