//
//  Session.swift
//  PandanGraph
//
//  Data model for Pandan session data
//

import Foundation

struct Session: Codable, Identifiable {
    let duration: Int // seconds
    let start: Date
    let end: Date

    var id: String {
        start.ISO8601Format()
    }

    enum CodingKeys: String, CodingKey {
        case duration, start, end
    }
}

// MARK: - Data Loading

extension Session {
    static func loadFromJSON(data: Data) throws -> [Session] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode([Session].self, from: data)
    }

    static func loadFromCSV(data: Data) throws -> [Session] {
        guard let csvString = String(data: data, encoding: .utf8) else {
            throw CSVError.invalidEncoding
        }

        let lines = csvString.components(separatedBy: .newlines)
        var sessions: [Session] = []

        // Skip header row
        for line in lines.dropFirst() {
            guard !line.isEmpty else { continue }

            let components = line.components(separatedBy: ",")
            guard components.count == 3 else { continue }

            let durationStr = components[0].trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "\"", with: "")
            let startStr = components[1].trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "\"", with: "")
            let endStr = components[2].trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "\"", with: "")

            guard let duration = Int(durationStr),
                  let startDate = ISO8601DateFormatter().date(from: startStr),
                  let endDate = ISO8601DateFormatter().date(from: endStr) else {
                continue
            }

            sessions.append(Session(duration: duration, start: startDate, end: endDate))
        }

        return sessions
    }

    enum CSVError: Error {
        case invalidEncoding
    }
}
