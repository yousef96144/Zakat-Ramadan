struct PersonRecord {
    let name: String
    let idNumber: String
}

enum NationalID {
    static func normalized(_ text: String) -> String? {
        var result = ""
        for scalar in text.unicodeScalars {
            guard scalar.properties.numericType == .decimal,
                  let digit = Character(String(scalar)).wholeNumberValue else { return nil }
            result += String(digit)
        }
        return result
    }

    /// Accepts a complete ID while allowing normalized(_:) to handle partial input.
    static func validated(_ text: String) -> String? {
        guard let digits = normalized(text), digits.count == 14 else { return nil }
        return digits
    }

    static func lookupValues(for id: String) -> [String] {
        let localized = ["٠١٢٣٤٥٦٧٨٩", "۰۱۲۳۴۵۶۷۸۹"].map { alphabet in
            let digits = Array(alphabet)
            return String(id.compactMap { $0.wholeNumberValue.map { digits[$0] } })
        }
        return [id] + localized
    }
}
