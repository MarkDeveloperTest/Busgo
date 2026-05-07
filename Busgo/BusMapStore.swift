import Foundation
import Observation

@Observable
@MainActor
final class BusMapStore {
    var vehicles: [BusVehicle] = []
    var selectedVehicle: BusVehicle?
    var selectedRouteID: String?
    var searchText = ""
    var transportFilter: TransportFilter = .all
    var isLoading = false
    var lastUpdated: Date?
    var errorMessage: String?

    private let apiClient: BusAPIClient

    init(apiClient: BusAPIClient) {
        self.apiClient = apiClient
    }

    var routes: [BusRoute] {
        Dictionary(grouping: vehicles, by: \.routeKey)
            .map { BusRoute(routeKey: $0.key, vehicles: $0.value) }
            .sorted { lhs, rhs in
                lhs.title.localizedStandardCompare(rhs.title) == .orderedAscending
            }
    }

    var filteredVehicles: [BusVehicle] {
        vehicles.filter { vehicle in
            matchesRoute(vehicle) && matchesTransport(vehicle) && matchesSearch(vehicle)
        }
    }

    var filteredRoutes: [BusRoute] {
        routes.filter { route in
            let routeMatchesTransport = route.vehicles.contains(where: matchesTransport)
            let routeMatchesSearch = searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || route.title.localizedCaseInsensitiveContains(searchText)
                || route.subtitle.localizedCaseInsensitiveContains(searchText)
                || route.vehicles.contains { matchesSearch($0) }
            return routeMatchesTransport && routeMatchesSearch
        }
    }

    var activeVehicleCount: Int {
        filteredVehicles.count
    }

    func selectRoute(_ route: BusRoute?) {
        selectedRouteID = route?.id
        if let selectedVehicle, matchesRoute(selectedVehicle) == false {
            self.selectedVehicle = nil
        }
    }

    func clearFilters() {
        selectedRouteID = nil
        searchText = ""
        transportFilter = .all
    }

    func refresh() async {
        guard isLoading == false else {
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let latestVehicles = try await apiClient.fetchLatestVehicles()
            vehicles = latestVehicles
            lastUpdated = Date()
            errorMessage = nil

            if let selectedVehicle {
                self.selectedVehicle = latestVehicles.first { $0.id == selectedVehicle.id }
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }

    private func matchesRoute(_ vehicle: BusVehicle) -> Bool {
        guard let selectedRouteID else {
            return true
        }
        return vehicle.routeKey == selectedRouteID
    }

    private func matchesTransport(_ vehicle: BusVehicle) -> Bool {
        switch transportFilter {
        case .all:
            return true
        case .bus:
            return vehicle.transportationTypeDescription?.localizedCaseInsensitiveContains("Автобус") == true
        case .trolleybus:
            return vehicle.transportationTypeDescription?.localizedCaseInsensitiveContains("Тролейбус") == true
        }
    }

    private func matchesSearch(_ vehicle: BusVehicle) -> Bool {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.isEmpty == false else {
            return true
        }

        return [
            vehicle.markerTitle,
            vehicle.routeDisplayName,
            vehicle.carNumber,
            vehicle.pathName,
            vehicle.companyName,
            vehicle.transportationTypeDescription
        ]
        .compactMap(\.self)
        .contains { $0.localizedCaseInsensitiveContains(query) }
    }
}

enum TransportFilter: String, CaseIterable, Identifiable {
    case all = "All"
    case bus = "Buses"
    case trolleybus = "Trolleybuses"

    var id: String { rawValue }
}
