import Foundation

struct BusRoute: Identifiable, Equatable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let vehicleCount: Int
    let transportType: String
    let vehicles: [BusVehicle]

    init(routeKey: String, vehicles: [BusVehicle]) {
        let sortedVehicles = vehicles.sorted { lhs, rhs in
            lhs.markerTitle.localizedStandardCompare(rhs.markerTitle) == .orderedAscending
        }
        let firstVehicle = sortedVehicles.first

        id = routeKey
        title = firstVehicle?.markerTitle ?? routeKey
        subtitle = firstVehicle?.routeName ?? "Unknown route"
        vehicleCount = sortedVehicles.count
        transportType = firstVehicle?.transportationTypeDescription ?? "Public transport"
        self.vehicles = sortedVehicles
    }
}
