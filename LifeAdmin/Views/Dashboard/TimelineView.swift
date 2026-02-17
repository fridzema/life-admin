import SwiftUI

enum TimelineSegment: String, CaseIterable {
    case thirtyDays = "30 Days"
    case threeMonths = "3 Months"
    case twelveMonths = "12 Months"

    var dateRange: Date {
        let calendar = Calendar.current
        switch self {
        case .thirtyDays:
            return calendar.date(byAdding: .day, value: 30, to: Date())!
        case .threeMonths:
            return calendar.date(byAdding: .month, value: 3, to: Date())!
        case .twelveMonths:
            return calendar.date(byAdding: .year, value: 1, to: Date())!
        }
    }
}

struct TimelineView: View {
    let obligations: [Obligation]
    @State private var segment: TimelineSegment = .thirtyDays

    private var filtered: [Obligation] {
        obligations
            .filter { !$0.isCompleted && $0.dueDate >= Date() && $0.dueDate <= segment.dateRange }
            .sorted { $0.dueDate < $1.dueDate }
    }

    private var groupedByMonth: [(key: String, obligations: [Obligation], totalCost: Decimal?)] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"

        let grouped = Dictionary(grouping: filtered) { obligation in
            formatter.string(from: obligation.dueDate)
        }

        return grouped
            .map { key, items in
                let costs = items.compactMap(\.cost)
                let total: Decimal? = costs.isEmpty ? nil : costs.reduce(0, +)
                return (key: key, obligations: items.sorted { $0.dueDate < $1.dueDate }, totalCost: total)
            }
            .sorted { $0.obligations.first!.dueDate < $1.obligations.first!.dueDate }
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker("Timeline", selection: $segment) {
                ForEach(TimelineSegment.allCases, id: \.self) { seg in
                    Text(seg.rawValue).tag(seg)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            .padding(.bottom, 12)

            if filtered.isEmpty {
                ContentUnavailableView(
                    "Nothing Upcoming",
                    systemImage: "calendar",
                    description: Text("No obligations in this period.")
                )
            } else {
                List {
                    switch segment {
                    case .thirtyDays:
                        ForEach(filtered) { obligation in
                            NavigationLink(value: obligation) {
                                ObligationTimelineCard(obligation: obligation)
                            }
                        }

                    case .threeMonths, .twelveMonths:
                        ForEach(groupedByMonth, id: \.key) { group in
                            Section {
                                ForEach(group.obligations) { obligation in
                                    NavigationLink(value: obligation) {
                                        if segment == .twelveMonths {
                                            HStack {
                                                Circle()
                                                    .fill(obligation.category.color)
                                                    .frame(width: 8, height: 8)
                                                Text(obligation.title)
                                                    .font(.subheadline)
                                                    .lineLimit(1)
                                                Spacer()
                                                Text(obligation.dueDate, format: .dateTime.day().month(.abbreviated))
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                        } else {
                                            ObligationTimelineCard(obligation: obligation)
                                        }
                                    }
                                }
                            } header: {
                                MonthGroupHeader(
                                    monthLabel: group.key,
                                    totalCost: group.totalCost
                                )
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .refreshable { }
            }
        }
        .animation(.default, value: segment)
    }
}
