import Foundation

enum ProductNames {
    static func displayName(for raw: Any?) -> String {
        if let number = intValue(raw) {
            return displayName(forID: number)
        }
        let text = stringValue(raw) ?? "Usage"
        if let number = Int(text.replacingOccurrences(of: "Product ", with: "")) {
            return displayName(forID: number)
        }
        let key = text
            .replacingOccurrences(of: "PRODUCT_", with: "")
            .replacingOccurrences(of: "_", with: "")
            .replacingOccurrences(of: " ", with: "")
            .uppercased()
        switch key {
        case "API", "GROKAPI": return "API"
        case "BUILD", "GROKBUILD": return "Build"
        case "PLUGINS", "GROKPLUGINS": return "Plugins"
        case "CHAT", "GROKCHAT": return "Chat"
        case "IMAGINE", "GROKIMAGINE": return "Imagine"
        case "VOICE", "GROKVOICE": return "Voice"
        case "APPBUILDER", "GROKAPPBUILDER": return "App Builder"
        case "AUTOMATIONS", "GROKAUTOMATIONS": return "Automations"
        case "BOT", "GROKBOT", "PRODUCT9": return "Grok Bot"
        case "CURSOR", "GROKCURSOR", "PRODUCT10": return "Cursor"
        default:
            return text
                .replacingOccurrences(of: "PRODUCT_", with: "")
                .replacingOccurrences(of: "Grok", with: "")
                .replacingOccurrences(of: "_", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    static func displayName(forID id: Int) -> String {
        switch id {
        case 1: return "API"
        case 2: return "Build"
        case 3: return "Plugins"
        case 4: return "Chat"
        case 5: return "Imagine"
        case 6: return "Voice"
        case 7: return "App Builder"
        case 8: return "Automations"
        case 9: return "Grok Bot"
        case 10: return "Cursor"
        default: return "Product \(id)"
        }
    }

    static func remap(_ products: [ProductUsage]) -> [ProductUsage] {
        products.map { ProductUsage(name: displayName(for: $0.name), percent: $0.percent) }
    }

    private static func intValue(_ raw: Any?) -> Int? {
        switch raw {
        case let value as Int: return value
        case let value as NSNumber: return value.intValue
        case let value as String: return Int(value)
        default: return nil
        }
    }

    private static func stringValue(_ raw: Any?) -> String? {
        guard let value = raw as? String else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
