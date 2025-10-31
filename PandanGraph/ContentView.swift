//
//  ContentView.swift
//  PandanGraph
//
//  Main view with file import and week navigation
//

import SwiftUI
import UniformTypeIdentifiers
import AppKit

// MARK: - Scroll Wheel Handler

struct ScrollWheelModifier: ViewModifier {
    let onScroll: (CGFloat) -> Void

    func body(content: Content) -> some View {
        content
            .overlay(ScrollWheelView(onScroll: onScroll))
    }
}

struct ScrollWheelView: NSViewRepresentable {
    let onScroll: (CGFloat) -> Void

    func makeNSView(context: Context) -> ScrollWheelNSView {
        let view = ScrollWheelNSView()
        view.onScroll = onScroll
        return view
    }

    func updateNSView(_ nsView: ScrollWheelNSView, context: Context) {
        nsView.onScroll = onScroll
    }
}

class ScrollWheelNSView: NSView {
    var onScroll: ((CGFloat) -> Void)?

    override var acceptsFirstResponder: Bool { true }

    override func scrollWheel(with event: NSEvent) {
        // Only respond to horizontal scrolling
        if abs(event.scrollingDeltaX) > 1 {
            onScroll?(event.scrollingDeltaX)
        } else {
            super.scrollWheel(with: event)
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        return self
    }
}

extension View {
    func onScrollWheel(perform action: @escaping (CGFloat) -> Void) -> some View {
        modifier(ScrollWheelModifier(onScroll: action))
    }
}

struct ContentView: View {
    @State private var sessions: [Session] = []
    @State private var currentWeekOffset: Int = 0
    @State private var isImporting = false
    @State private var errorMessage: String?

    var weeklyStats: WeeklyStats? {
        SessionDataProcessor.processWeeklyData(sessions: sessions, weekOffset: currentWeekOffset)
    }

    var body: some View {
        VStack(spacing: 20) {
            if sessions.isEmpty {
                // Empty state
                VStack(spacing: 16) {
                    Image(systemName: "chart.bar.doc.horizontal")
                        .font(.system(size: 60))
                        .foregroundStyle(.secondary)

                    Text("Import Pandan Session Data")
                        .font(.title2)

                    Text("Drop a Pandan export file (JSON or CSV)")
                        .foregroundStyle(.secondary)

                    Button("Choose File...") {
                        isImporting = true
                    }
                    .buttonStyle(.borderedProminent)

                    if let errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                            .font(.caption)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // Chart view with navigation
                VStack(spacing: 0) {
                    // Week navigation
                    HStack {
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                currentWeekOffset -= 1
                            }
                        }) {
                            Image(systemName: "chevron.left")
                        }
                        .buttonStyle(.borderless)
                        .disabled(currentWeekOffset <= -maxWeeksBack)

                        Spacer()

                        if let stats = weeklyStats {
                            Text(stats.weekLabel)
                                .font(.headline)
                                .id(currentWeekOffset)
                                .transition(.opacity)
                        }

                        Spacer()

                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                currentWeekOffset += 1
                            }
                        }) {
                            Image(systemName: "chevron.right")
                        }
                        .buttonStyle(.borderless)
                        .disabled(currentWeekOffset >= 0)
                    }
                    .padding()

                    Divider()

                    // Chart
                    if let stats = weeklyStats {
                        ScrollView {
                            WeeklyActivityChart(weeklyStats: stats)
                                .id(currentWeekOffset)
                                .transition(.opacity)
                        }
                    }

                    Divider()

                    // Footer actions
                    HStack {
                        Button("Import New File") {
                            isImporting = true
                        }

                        Spacer()

                        Text("\(sessions.count) sessions loaded")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                }
            }
        }
        .frame(minWidth: 600, minHeight: 500)
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: [.json, .commaSeparatedText],
            allowsMultipleSelection: false
        ) { result in
            handleFileImport(result: result)
        }
        .gesture(
            DragGesture(minimumDistance: 50)
                .onEnded { gesture in
                    if !sessions.isEmpty {
                        if gesture.translation.width > 0 && currentWeekOffset > -maxWeeksBack {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                currentWeekOffset -= 1
                            }
                        } else if gesture.translation.width < 0 && currentWeekOffset < 0 {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                currentWeekOffset += 1
                            }
                        }
                    }
                }
        )
        .onScrollWheel { deltaX in
            guard !sessions.isEmpty else { return }

            let threshold: CGFloat = 20

            if abs(deltaX) > threshold {
                if deltaX > 0 && currentWeekOffset < 0 {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                        currentWeekOffset += 1
                    }
                } else if deltaX < 0 && currentWeekOffset > -maxWeeksBack {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                        currentWeekOffset -= 1
                    }
                }
            }
        }
    }

    private var maxWeeksBack: Int {
        guard let oldestSession = sessions.min(by: { $0.start < $1.start }) else {
            return 0
        }

        let calendar = Calendar.current
        let now = Date()
        let weeks = calendar.dateComponents([.weekOfYear], from: oldestSession.start, to: now).weekOfYear ?? 0
        return weeks
    }

    private func handleFileImport(result: Result<[URL], Error>) {
        do {
            guard let fileURL = try result.get().first else { return }

            // Start accessing security-scoped resource
            guard fileURL.startAccessingSecurityScopedResource() else {
                errorMessage = "Could not access file"
                return
            }
            defer { fileURL.stopAccessingSecurityScopedResource() }

            let data = try Data(contentsOf: fileURL)

            // Try JSON first, then CSV
            do {
                sessions = try Session.loadFromJSON(data: data)
                errorMessage = nil
                currentWeekOffset = 0 // Reset to current week
            } catch {
                // Try CSV
                sessions = try Session.loadFromCSV(data: data)
                errorMessage = nil
                currentWeekOffset = 0
            }
        } catch {
            errorMessage = "Error loading file: \(error.localizedDescription)"
        }
    }
}

#Preview {
    ContentView()
}
