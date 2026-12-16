#if DEBUG
import Foundation

/// One key the app keeps in UserDefaults, with its value made readable: a short
/// summary for the list and the whole value, JSON pretty-printed, for the detail screen.
struct StoredEntry: Identifiable {
    let key: String
    let type: String
    let summary: String
    let full: String

    var id: String { key }

    init(key: String, value: Any) {
        self.key = key
        switch value {
        case let number as NSNumber:
            // Bools come back as NSNumber too; CFBoolean tells them apart.
            if CFGetTypeID(number) == CFBooleanGetTypeID() {
                type = "Bool"
                full = number.boolValue ? "true" : "false"
            } else {
                type = "Number"
                full = number.stringValue
            }
        case let text as String:
            // The settings are stored as JSON strings, as the Flutter app kept them.
            if let pretty = Self.prettyJSON(text) {
                type = "JSON"
                full = pretty
            } else {
                type = "String"
                full = text
            }
        case let date as Date:
            type = "Date"
            full = date.formatted(.iso8601)
        case let data as Data:
            type = "Data (\(data.count) bytes)"
            full = data.base64EncodedString()
        case let array as [Any]:
            type = "Array (\(array.count))"
            full = Self.pretty(array) ?? String(describing: array)
        case let dictionary as [String: Any]:
            type = "Dictionary (\(dictionary.count))"
            full = Self.pretty(dictionary) ?? String(describing: dictionary)
        default:
            type = String(describing: Swift.type(of: value))
            full = String(describing: value)
        }
        // The list shows the value on a few lines, without the pretty-printing's indents.
        summary = full.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .joined(separator: " ")
    }

    private static func prettyJSON(_ text: String) -> String? {
        guard let first = text.first, first == "{" || first == "[",
              let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) else { return nil }
        return pretty(object)
    }

    private static func pretty(_ object: Any) -> String? {
        guard JSONSerialization.isValidJSONObject(object),
              let data = try? JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
#endif
