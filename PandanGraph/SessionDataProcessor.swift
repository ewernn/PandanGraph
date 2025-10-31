//
//  SessionDataProcessor.swift
//  PandanGraph
//
//  Processes session data into daily and weekly statistics
//  Note: DailyStats and WeeklyStats are defined in WeeklyActivityChart.swift
//

import Foundation

class SessionDataProcessor {
    static func processWeeklyData(sessions: [Session], weekOffset: Int = 0) -> WeeklyStats? {
        guard !sessions.isEmpty else { return nil }

        let calendar = Calendar.current
        let now = Date()

        // Calculate the start of the target week (Monday)
        let currentWeekStart = calendar.dateComponents([.calendar, .yearForWeekOfYear, .weekOfYear], from: now).date!
        guard let targetWeekStart = calendar.date(byAdding: .weekOfYear, value: weekOffset, to: currentWeekStart) else {
            return nil
        }

        // Create array of 7 days starting from Monday
        var dailyStatsMap: [Date: (seconds: Int, count: Int)] = [:]

        for dayOffset in 0..<7 {
            if let day = calendar.date(byAdding: .day, value: dayOffset, to: targetWeekStart) {
                let dayStart = calendar.startOfDay(for: day)
                dailyStatsMap[dayStart] = (seconds: 0, count: 0)
            }
        }

        // Process sessions
        for session in sessions {
            let sessionDay = calendar.startOfDay(for: session.start)

            // Check if this session belongs to the target week
            if let existing = dailyStatsMap[sessionDay] {
                dailyStatsMap[sessionDay] = (
                    seconds: existing.seconds + session.duration,
                    count: existing.count + 1
                )
            }
        }

        // Convert to array of DailyStats
        let dailyStats = dailyStatsMap.sorted { $0.key < $1.key }.map { date, stats in
            DailyStats(date: date, totalSeconds: stats.seconds, sessionCount: stats.count)
        }

        // Calculate totals
        let totalSeconds = dailyStats.reduce(0) { $0 + $1.totalSeconds }
        let averageSeconds = dailyStats.isEmpty ? 0 : totalSeconds / dailyStats.count

        return WeeklyStats(
            weekStartDate: targetWeekStart,
            dailyStats: dailyStats,
            totalSeconds: totalSeconds,
            averageSeconds: averageSeconds
        )
    }
}
