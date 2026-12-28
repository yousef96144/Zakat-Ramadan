import Foundation

enum IDCardTextParser {
    static func name(in text: String) -> String? {
        let name = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard name.contains(where: \.isLetter),
              name.wholeMatch(of: #/[\p{L}\p{M}\p{Cf} .’'\-]+/#) != nil else { return nil }
        return name
    }

    static func idNumbers(in text: String) -> [String] {
        let pattern = #/\p{Nd}[\p{Nd}\p{Zs}\p{Cf}]*/#
        return text.matches(of: pattern).compactMap { match in
            let digits = match.output.compactMap(\.wholeNumberValue)
            guard digits.count == 14 else { return nil }
            return digits.map { String($0) }.joined()
        }
    }
}
