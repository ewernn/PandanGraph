//
//  WeeklyActivityChart.swift
//  PandanGraph
//
//  Reusable weekly activity chart component
//  This file can be copied directly into Pandan
//
//  INTEGRATION NOTES FOR SINDRE:
//  - This file is self-contained with data models included
//  - Just copy this entire file into Pandan
//  - Replace DailyStats/WeeklyStats with your own data models
//  - Or keep these and create them from your session data
//  - Chart automatically handles light/dark mode
//  - Dynamic Y-axis scales based on actual usage
//

import SwiftUI
import Charts
import AppKit

// MARK: - Hover Detection with NSView Tracking Areas

class HoverTrackingView: NSView {
    var onHoverChange: ((Int?) -> Void)?
    private var customTrackingAreas: [NSTrackingArea] = []

    override func updateTrackingAreas() {
        super.updateTrackingAreas()

        // Remove old tracking areas
        customTrackingAreas.forEach { removeTrackingArea($0) }
        customTrackingAreas.removeAll()

        // Create 7 tracking areas (one per bar)
        let barWidth = bounds.width / 7
        for i in 0..<7 {
            let rect = CGRect(x: CGFloat(i) * barWidth, y: 0, width: barWidth, height: bounds.height)
            let trackingArea = NSTrackingArea(
                rect: rect,
                options: [.mouseEnteredAndExited, .activeInKeyWindow],
                owner: self,
                userInfo: ["index": i]
            )
            addTrackingArea(trackingArea)
            customTrackingAreas.append(trackingArea)
        }
    }

    override func mouseEntered(with event: NSEvent) {
        if let index = event.trackingArea?.userInfo?["index"] as? Int {
            onHoverChange?(index)
        }
    }

    override func mouseExited(with event: NSEvent) {
        onHoverChange?(nil)
    }
}

struct HoverTrackingViewRepresentable: NSViewRepresentable {
    @Binding var hoveredIndex: Int?

    func makeNSView(context: Context) -> HoverTrackingView {
        let view = HoverTrackingView()
        view.onHoverChange = { index in
            hoveredIndex = index
        }
        return view
    }

    func updateNSView(_ nsView: HoverTrackingView, context: Context) {
        nsView.onHoverChange = { index in
            hoveredIndex = index
        }
    }
}

// MARK: - Data Models (replace with Pandan's existing models if needed)

struct DailyStats: Identifiable {
    let date: Date
    let totalSeconds: Int
    let sessionCount: Int

    var id: String {
        date.formatted(date: .abbreviated, time: .omitted)
    }

    var hours: Double {
        Double(totalSeconds) / 3600.0
    }

    var formattedDuration: String {
        let hours = totalSeconds / 3600
        let minutes = (totalSeconds % 3600) / 60

        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else if minutes > 0 {
            return "\(minutes)m"
        } else {
            return "\(totalSeconds)s"
        }
    }
}

struct WeeklyStats {
    let weekStartDate: Date
    let dailyStats: [DailyStats]
    let totalSeconds: Int
    let averageSeconds: Int

    var weekLabel: String {
        let endDate = Calendar.current.date(byAdding: .day, value: 6, to: weekStartDate) ?? weekStartDate
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return "\(formatter.string(from: weekStartDate)) - \(formatter.string(from: endDate))"
    }

    var averageHours: Double {
        Double(averageSeconds) / 3600.0
    }

    var formattedAverage: String {
        let hours = averageSeconds / 3600
        let minutes = (averageSeconds % 3600) / 60
        return "\(hours)h \(minutes)m"
    }
}

// MARK: - Chart View

struct WeeklyActivityChart: View {
    let weeklyStats: WeeklyStats

    @Environment(\.colorScheme) var colorScheme
    @State private var hoveredIndex: Int?

    var barColor: Color {
        colorScheme == .dark ? Color.gray.opacity(0.6) : Color.gray.opacity(0.4)
    }

    func barColorFor(index: Int) -> Color {
        if hoveredIndex == index {
            return colorScheme == .dark ? Color.gray.opacity(0.85) : Color.gray.opacity(0.7)
        }
        return barColor
    }

    var maxHours: Double {
        weeklyStats.dailyStats.map { $0.hours }.max() ?? 0
    }

    var yAxisMax: Double {
        min(max(3, ceil(maxHours) + 1), 24)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header with average
            HStack {
                Text("Last 7 Days")
                    .font(.headline)

                Spacer()

                Text("Average: \(weeklyStats.formattedAverage)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .overlay(alignment: .topLeading) {
                Text("<")
                    .font(.title3)
                    .foregroundStyle(.tertiary)
                    .offset(x: -8, y: -2)
            }
            .overlay(alignment: .topTrailing) {
                Text(">")
                    .font(.title3)
                    .foregroundStyle(.tertiary)
                    .offset(x: 8, y: -2)
            }

            // Chart
            Chart {
                ForEach(Array(weeklyStats.dailyStats.enumerated()), id: \.offset) { index, day in
                    BarMark(
                        x: .value("Day", day.date, unit: .day),
                        y: .value("Hours", day.hours)
                    )
                    .foregroundStyle(barColorFor(index: index))
                    .cornerRadius(6)
                    .annotation(position: .overlay) {
                        if hoveredIndex == index {
                            Text(day.formattedDuration)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundStyle(.white)
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .stride(by: 3)) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let hours = value.as(Double.self) {
                            Text("\(Int(hours))h")
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { value in
                    if let date = value.as(Date.self) {
                        AxisValueLabel(centered: true) {
                            VStack(spacing: 2) {
                                Text(date.formatted(.dateTime.weekday(.abbreviated)))
                                    .font(.caption)
                                Text(date.formatted(.dateTime.day()))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .chartYScale(domain: 0...yAxisMax)
            .frame(height: 300)
            .overlay(
                HoverTrackingViewRepresentable(hoveredIndex: $hoveredIndex)
            )
        }
        .padding()
    }
}

// MARK: - Preview

#Preview {
    let calendar = Calendar.current
    let today = Date()

    let mockDailyStats = Array((0..<7).map { offset in
        let date = calendar.date(byAdding: .day, value: -offset, to: today)!
        let dayStart = calendar.startOfDay(for: date)
        let randomHours = Double.random(in: 2...10)
        let seconds = Int(randomHours * 3600)

        return DailyStats(
            date: dayStart,
            totalSeconds: seconds,
            sessionCount: Int.random(in: 5...20)
        )
    }.reversed())

    let totalSeconds = mockDailyStats.reduce(0) { $0 + $1.totalSeconds }
    let averageSeconds = totalSeconds / 7

    let mockWeeklyStats = WeeklyStats(
        weekStartDate: calendar.startOfDay(for: calendar.date(byAdding: .day, value: -6, to: today)!),
        dailyStats: mockDailyStats,
        totalSeconds: totalSeconds,
        averageSeconds: averageSeconds
    )

    WeeklyActivityChart(weeklyStats: mockWeeklyStats)
        .frame(width: 600, height: 500)
}
