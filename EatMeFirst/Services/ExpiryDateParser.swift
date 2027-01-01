import Foundation

/// Finds the most likely expiry date in text read from packaging.
struct ExpiryDateParser {
    struct Result: Equatable {
        var date: Date
        /// Set when day and month could be swapped, e.g. 03/04/2027.
        var alternative: Date?
    }

    var now: Date = .now
    var dayFirst: Bool = ExpiryDateParser.localeIsDayFirst

    static var localeIsDayFirst: Bool {
        let format = DateFormatter.dateFormat(fromTemplate: "dM", options: 0, locale: .current) ?? "dM"
        guard let d = format.firstIndex(of: "d"), let m = format.firstIndex(of: "M") else { return true }
        return d < m
    }

    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        return c
    }()

    private enum Kind: CaseIterable {
        case yearMonthDay, dayNameYear, nameDayYear, numeric, nameYear, monthYear, dayName, nameDay
    }

    private static let monthNames = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
    private static let expressions: [(Kind, NSRegularExpression)] = {
        let sep = #"[./\- ]"#
        let mon = "(?<![A-Z])(JAN(?:UARY)?|FEB(?:RUARY)?|MAR(?:CH)?|APR(?:IL)?|MAY|JUNE?|JULY?|AUG(?:UST)?|SEPT?(?:EMBER)?|OCT(?:OBER)?|NOV(?:EMBER)?|DEC(?:EMBER)?)(?![A-Z])"
        let year = #"(20\d{2}|\d{2})(?![\d:])"#
        let patterns: [(Kind, String)] = [
            (.yearMonthDay, #"(?<!\d)(20\d{2})"# + sep + #"(\d{1,2})"# + sep + #"(\d{1,2})(?!\d)"#),
            (.dayNameYear, #"(?<!\d)(\d{1,2})(?:ST|ND|RD|TH)?[./\-, ]*"# + mon + #"[./\-, ]*"# + year),
            (.nameDayYear, mon + #"[./\- ]*(\d{1,2})(?:ST|ND|RD|TH)?[./\-, ]+"# + year),
            (.numeric, #"(?<!\d)(\d{1,2})"# + sep + #"(\d{1,2})"# + sep + year),
            (.nameYear, mon + #"[./\-, ]*(20\d{2})(?!\d)"#),
            (.monthYear, #"(?<![\d./\-])(\d{1,2})[./\-](20\d{2})(?!\d)"#),
            (.dayName, #"(?<!\d)(\d{1,2})(?:ST|ND|RD|TH)?[./\- ]*"# + mon),
            (.nameDay, mon + #"[./\- ]*(\d{1,2})(?![\d:])"#)
        ]
        return patterns.map { ($0.0, try! NSRegularExpression(pattern: $0.1)) }
    }()

    /// Packs often print a made-on date too, so the latest plausible date wins.
    func parse(_ text: String) -> Result? {
        text.uppercased().components(separatedBy: .newlines)
            .flatMap(candidates(in:))
            .max { $0.date < $1.date }
    }

    private func candidates(in line: String) -> [Result] {
        var remaining = line
        var found: [Result] = []
        for (kind, regex) in Self.expressions {
            let ns = remaining as NSString
            let matches = regex.matches(in: remaining, range: NSRange(location: 0, length: ns.length))
            for match in matches.reversed() {
                let groups = (1..<match.numberOfRanges).map { ns.substring(with: match.range(at: $0)) }
                guard let result = interpret(kind, groups) else { continue }
                found.append(result)
                let blank = String(repeating: "#", count: match.range.length)
                remaining = (remaining as NSString).replacingCharacters(in: match.range, with: blank)
            }
        }
        return found
    }

    private func interpret(_ kind: Kind, _ g: [String]) -> Result? {
        func single(_ date: Date?) -> Result? { date.map { Result(date: $0, alternative: nil) } }
        switch kind {
        case .yearMonthDay: return single(date(Int(g[0]), Int(g[1]), Int(g[2])))
        case .dayNameYear: return single(date(year(g[2]), month(g[1]), Int(g[0])))
        case .nameDayYear: return single(date(year(g[2]), month(g[0]), Int(g[1])))
        case .nameYear: return single(endOfMonth(Int(g[1]), month(g[0])))
        case .monthYear: return single(endOfMonth(Int(g[1]), Int(g[0])))
        case .dayName: return single(upcoming(month(g[1]), Int(g[0])))
        case .nameDay: return single(upcoming(month(g[0]), Int(g[1])))
        case .numeric:
            let a = Int(g[0]), b = Int(g[1]), y = year(g[2])
            let dayMonth = date(y, b, a), monthDay = date(y, a, b)
            let first = dayFirst ? dayMonth : monthDay
            let second = dayFirst ? monthDay : dayMonth
            guard let best = first ?? second else { return nil }
            let other = first == nil ? nil : second
            return Result(date: best, alternative: other == best ? nil : other)
        }
    }

    private func year(_ s: String) -> Int? { Int(s).map { $0 < 100 ? 2000 + $0 : $0 } }
    private func month(_ s: String) -> Int? { Self.monthNames.firstIndex(of: String(s.prefix(3))).map { $0 + 1 } }

    private func date(_ y: Int?, _ m: Int?, _ d: Int?) -> Date? {
        guard let y, let m, let d else { return nil }
        let parts = DateComponents(year: y, month: m, day: d)
        guard parts.isValidDate(in: calendar), let result = calendar.date(from: parts) else { return nil }
        let thisYear = calendar.component(.year, from: now)
        return (thisYear - 2...thisYear + 10).contains(y) ? result : nil
    }

    private func endOfMonth(_ y: Int?, _ m: Int?) -> Date? {
        guard let first = date(y, m, 1), let days = calendar.range(of: .day, in: .month, for: first) else { return nil }
        return date(y, m, days.count)
    }

    /// No year printed: use this year, unless that was over 60 days ago.
    private func upcoming(_ m: Int?, _ d: Int?) -> Date? {
        let y = calendar.component(.year, from: now)
        let cutoff = calendar.date(byAdding: .day, value: -60, to: now) ?? now
        return [y - 1, y, y + 1].compactMap { date($0, m, d) }.first { $0 >= cutoff }
    }
}
