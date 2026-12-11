//
//  LogFilter.swift
//
//  Keyword and time-range filtering for iOS log files, used by
//  exportFilteredLogs and printFilteredLogs.
//

import Foundation

struct LogFilter {

    let keywords: [String]
    /// true = a line must contain every keyword (AND); false = any keyword is enough (OR)
    let matchAll: Bool
    let ignoreCase: Bool
    /// Entries logged before this date are skipped; nil keeps every entry (ExportType.ALL)
    let since: Date?

    init(keywords: [String], filterType: String, ignoreCase: Bool, exportType: String, now: Date = Date()) {
        let terms = keywords.filter { !$0.isEmpty }
        self.ignoreCase = ignoreCase
        self.keywords = ignoreCase ? terms.map { $0.lowercased() } : terms
        self.matchAll = filterType.uppercased() == "AND"
        self.since = LogFilter.startDate(forExportType: exportType, now: now)
    }

    /// Same values as Dart's ExportType: TODAY, LAST_HOUR, WEEKS, LAST_24_HOURS, ALL
    static func startDate(forExportType exportType: String, now: Date) -> Date? {
        switch exportType.uppercased() {
        case "TODAY":
            return Calendar.current.startOfDay(for: now)
        case "LAST_HOUR":
            return now.addingTimeInterval(-60 * 60)
        case "LAST_24_HOURS":
            return now.addingTimeInterval(-24 * 60 * 60)
        case "WEEKS":
            return now.addingTimeInterval(-7 * 24 * 60 * 60)
        default:
            return nil
        }
    }

    /// Lines are written as "<y-MM-dd HH:mm:ss.SSS Z>: <message>" (see LogHelper.prefix()).
    private static let timestampParser: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "y-MM-dd HH:mm:ss.SSS Z"
        return formatter
    }()

    static func timestamp(ofLine line: String) -> Date? {
        guard let separator = line.range(of: ": ") else {
            return nil
        }
        return timestampParser.date(from: String(line[..<separator.lowerBound]))
    }

    func lineMatchesKeywords(_ line: String) -> Bool {
        if keywords.isEmpty {
            return false
        }
        let target = ignoreCase ? line.lowercased() : line
        return matchAll
            ? keywords.allSatisfy { target.contains($0) }
            : keywords.contains { target.contains($0) }
    }

    /// Returns the lines of `text` that are inside the time range and match the keywords.
    /// A message that spans several lines (e.g. a stack trace) only has a timestamp on its
    /// first line, so the following lines use that entry's timestamp. Like Android, keywords
    /// are matched one line at a time.
    func matchingLines(in text: String) -> [String] {
        var matches = [String]()
        var entryDate: Date? = nil
        text.enumerateLines { line, _ in
            if let date = LogFilter.timestamp(ofLine: line) {
                entryDate = date
            }
            if let since = self.since {
                // With a time range, skip lines we can't date and entries that are too old
                guard let date = entryDate, date >= since else {
                    return
                }
            }
            if self.lineMatchesKeywords(line) {
                matches.append(line)
            }
        }
        return matches
    }
}
