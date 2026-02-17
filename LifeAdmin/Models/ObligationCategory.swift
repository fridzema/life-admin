import SwiftUI

enum ObligationCategory: String, Codable, CaseIterable, Identifiable {
    case insurance
    case car
    case home
    case travel
    case health
    case financial
    case legal
    case subscription

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .insurance: "Insurance"
        case .car: "Car"
        case .home: "Home"
        case .travel: "Travel"
        case .health: "Health"
        case .financial: "Financial"
        case .legal: "Legal"
        case .subscription: "Subscription"
        }
    }

    var color: Color {
        switch self {
        case .insurance: Color.blue
        case .car: Color(red: 0.44, green: 0.50, blue: 0.56)
        case .home: Color.brown
        case .travel: Color.teal
        case .health: Color.green
        case .financial: Color.orange
        case .legal: Color.purple
        case .subscription: Color(red: 0.93, green: 0.46, blue: 0.36)
        }
    }

    var systemImage: String {
        switch self {
        case .insurance: "shield.fill"
        case .car: "car.fill"
        case .home: "house.fill"
        case .travel: "airplane"
        case .health: "heart.fill"
        case .financial: "eurosign.circle.fill"
        case .legal: "doc.text.fill"
        case .subscription: "arrow.triangle.2.circlepath"
        }
    }
}
