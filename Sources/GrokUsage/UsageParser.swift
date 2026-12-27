import Foundation

enum UsageParser {
    static func parse(pageText: String, now: Date = Date()) -> UsageSnapshot? {
        let text = normalize(pageText)
        guard !text.isEmpty else { return nil }

        if looksSignedOut(text) {
            return nil
        }

        guard let used = firstPercent(in: text) else { return nil }

        return UsageSnapshot(
            usedPercent: used,
            resetsText: resetLine(in: text),
            products: products(in: text),
            extraCreditsText: extraCredits(in: text),
            planName: planName(in: text),
            fetchedAt: now
        )
    }

    static func looksSignedOut(_ pageText: String) -> Bool {
        let text = normalize(pageText).lowercased()
        let signedOutHints = [
            "continue with google",
            "continue with apple",
            "don't have an account",
            "sign in",
            "log in"
        ]
        let usageHints = [
            "of total",
            "weekly",
            "usage",
            "resets",
            "extra usage credits"
        ]
        let hasUsage = usageHints.contains { text.contains($0) } && text.contains("%")
        if hasUsage { return false }
        return signedOutHints.contains { text.contains($0) }
    }

    private static func normalize(_ text: String) -> String {
        text
            .replacingOccurrences(of: "\u{00a0}", with: " ")
            .replacingOccurrences(of: "[ \\t]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func firstPercent(in text: String) -> Double? {
        let patterns = [
            #"(\d+(?:\.\d+)?)\s*%\s*of total"#,
            #"(\d+(?:\.\d+)?)\s*%\s*used"#,
            #"weekly[^\n%]{0,40}(\d+(?:\.\d+)?)\s*%"#
        ]
        let productPrefix = #"^(Chat|Build|Imagine|Voice|API|Bot)\b"#
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
                continue
            }
            let range = NSRange(text.startIndex..<text.endIndex, in: text)
            let matches = regex.matches(in: text, options: [], range: range)
            for match in matches {
                guard match.numberOfRanges > 1,
                      let valueRange = Range(match.range(at: 1), in: text),
                      let value = Double(text[valueRange]) else { continue }
                let lineStart = text[..<valueRange.lowerBound].lastIndex(of: "\n").map { text.index(after: $0) } ?? text.startIndex
                let line = String(text[lineStart...]).split(separator: "\n", maxSplits: 1).first.map(String.init) ?? ""
                if line.range(of: productPrefix, options: [.regularExpression, .caseInsensitive]) != nil {
                    continue
                }
                return min(100, max(0, value))
            }
        }
        return nil
    }

    private static func resetLine(in text: String) -> String? {
        let patterns = [
            #"Resets[^\n]{0,80}"#,
            #"reset[^\n]{0,80}"#
        ]
        for pattern in patterns {
            if let match = firstString(pattern, in: text) {
                return match.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return nil
    }

    private static func products(in text: String) -> [ProductUsage] {
        let names = ["Chat", "Build", "Imagine", "Voice", "API", "Grok Bot", "Cursor", "Bot"]
        var found: [ProductUsage] = []
        for name in names {
            let pattern = #"\#(name)\s+(\d+(?:\.\d+)?)\s*%"#
            if let value = firstMatch(pattern, in: text) {
                found.append(ProductUsage(name: ProductNames.displayName(for: name), percent: value))
            }
        }
        return found
    }

    private static func extraCredits(in text: String) -> String? {
        if let balance = firstString(#"Balance\s*\$?\s*\d+(?:\.\d+)?"#, in: text) {
            return balance.replacingOccurrences(of: "Balance", with: "").trimmingCharacters(in: .whitespaces)
        }
        if text.localizedCaseInsensitiveContains("Extra Usage Credits") {
            return "$0"
        }
        return nil
    }

    private static func planName(in text: String) -> String? {
        let plans = ["Ultra", "Super", "Premium", "Plus", "Free", "SuperGrok Heavy", "SuperGrok"]
        for plan in plans {
            if text.localizedCaseInsensitiveContains(plan) {
                return plan
            }
        }
        return nil
    }

    private static func firstMatch(_ pattern: String, in text: String) -> Double? {
        guard let raw = firstString(pattern, in: text, group: 1) else { return nil }
        return Double(raw)
    }

    private static func firstString(_ pattern: String, in text: String, group: Int = 0) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: range),
              match.numberOfRanges > group,
              let swiftRange = Range(match.range(at: group), in: text) else {
            return nil
        }
        return String(text[swiftRange])
    }
}
