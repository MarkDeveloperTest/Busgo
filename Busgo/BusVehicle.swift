import CoreLocation
import Foundation

struct BusVehicle: Identifiable, Decodable, Equatable, Hashable {
    let busID: String
    let latitude: Double?
    let longitude: Double?
    let routeCode: String?
    let routeName: String?
    let transportationType: String?
    let transportationTypeDescription: String?
    let speed: Double?
    let carNumber: String?
    let dateTime: String?
    let utcTime: String?
    let edgeCode: String?
    let displayRouteCode: String?
    let companyName: String?
    let pathCode: String?
    let pathName: String?
    let driverCode: String?
    let bike: Bool?
    let disabled: Bool?

    var id: String { busID }
    var coordinate: CLLocationCoordinate2D? {
        guard let latitude, let longitude else {
            return nil
        }
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var markerTitle: String {
        firstNonEmpty(displayRouteCode, routeName, routeCode, busID) ?? "Bus"
    }

    var routeKey: String {
        firstNonEmpty(displayRouteCode, routeCode, routeName) ?? "Unknown"
    }

    var routeDisplayName: String {
        firstNonEmpty(routeName, displayRouteCode, routeCode) ?? "Unknown route"
    }

    var lastSeenDescription: String {
        if let formattedDateTime {
            return formattedDateTime
        }
        return firstNonEmpty(dateTime, utcTime) ?? "Unknown"
    }

    var isCoordinateValid: Bool {
        guard let latitude, let longitude else {
            return false
        }
        return (-90...90).contains(latitude) && (-180...180).contains(longitude)
            && (latitude != 0 || longitude != 0)
    }

    enum CodingKeys: String, CodingKey {
        case busID = "bus_id"
        case latitude = "lat"
        case longitude = "lon"
        case routeCode = "route_code"
        case routeName = "route_name"
        case transportationType = "transportation_type"
        case transportationTypeDescription = "trans_type_description"
        case speed
        case carNumber = "car_no"
        case dateTime = "date_time"
        case utcTime = "utctime"
        case edgeCode = "edge_code"
        case displayRouteCode = "display_route_code"
        case companyName = "comp_name"
        case pathCode = "path_code"
        case pathName = "path_name"
        case driverCode = "driver_code"
        case bike
        case disabled
    }

    init(
        busID: String,
        latitude: Double?,
        longitude: Double?,
        routeCode: String? = nil,
        routeName: String? = nil,
        transportationType: String? = nil,
        transportationTypeDescription: String? = nil,
        speed: Double? = nil,
        carNumber: String? = nil,
        dateTime: String? = nil,
        utcTime: String? = nil,
        edgeCode: String? = nil,
        displayRouteCode: String? = nil,
        companyName: String? = nil,
        pathCode: String? = nil,
        pathName: String? = nil,
        driverCode: String? = nil,
        bike: Bool? = nil,
        disabled: Bool? = nil
    ) {
        self.busID = busID
        self.latitude = latitude
        self.longitude = longitude
        self.routeCode = routeCode
        self.routeName = routeName
        self.transportationType = transportationType
        self.transportationTypeDescription = transportationTypeDescription
        self.speed = speed
        self.carNumber = carNumber
        self.dateTime = dateTime
        self.utcTime = utcTime
        self.edgeCode = edgeCode
        self.displayRouteCode = displayRouteCode
        self.companyName = companyName
        self.pathCode = pathCode
        self.pathName = pathName
        self.driverCode = driverCode
        self.bike = bike
        self.disabled = disabled
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        busID = try container.decodeFlexibleString(forKey: .busID)
        latitude = try container.decodeFlexibleDoubleIfPresent(forKey: .latitude)
        longitude = try container.decodeFlexibleDoubleIfPresent(forKey: .longitude)
        routeCode = try container.decodeFlexibleStringIfPresent(forKey: .routeCode)
        routeName = try container.decodeFlexibleStringIfPresent(forKey: .routeName)
        transportationType = try container.decodeFlexibleStringIfPresent(forKey: .transportationType)
        transportationTypeDescription = try container.decodeFlexibleStringIfPresent(forKey: .transportationTypeDescription)
        speed = try container.decodeFlexibleDoubleIfPresent(forKey: .speed)
        carNumber = try container.decodeFlexibleStringIfPresent(forKey: .carNumber)
        dateTime = try container.decodeFlexibleStringIfPresent(forKey: .dateTime)
        utcTime = try container.decodeFlexibleStringIfPresent(forKey: .utcTime)
        edgeCode = try container.decodeFlexibleStringIfPresent(forKey: .edgeCode)
        displayRouteCode = try container.decodeFlexibleStringIfPresent(forKey: .displayRouteCode)
        companyName = try container.decodeFlexibleStringIfPresent(forKey: .companyName)
        pathCode = try container.decodeFlexibleStringIfPresent(forKey: .pathCode)
        pathName = try container.decodeFlexibleStringIfPresent(forKey: .pathName)
        driverCode = try container.decodeFlexibleStringIfPresent(forKey: .driverCode)
        bike = try container.decodeFlexibleBoolIfPresent(forKey: .bike)
        disabled = try container.decodeFlexibleBoolIfPresent(forKey: .disabled)
    }
}

private func firstNonEmpty(_ values: String?...) -> String? {
    values.compactMap { value in
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed?.isEmpty == false ? trimmed : nil
    }.first
}

private extension BusVehicle {
    var formattedDateTime: String? {
        guard let dateTime, dateTime.count == 14 else {
            return nil
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMddHHmmss"

        guard let date = formatter.date(from: dateTime) else {
            return nil
        }

        return date.formatted(date: .omitted, time: .shortened)
    }
}

private extension KeyedDecodingContainer {
    func decodeFlexibleString(forKey key: Key) throws -> String {
        if let value = try decodeFlexibleStringIfPresent(forKey: key) {
            return value
        }
        throw DecodingError.valueNotFound(
            String.self,
            DecodingError.Context(codingPath: codingPath + [key], debugDescription: "Missing string value")
        )
    }

    func decodeFlexibleStringIfPresent(forKey key: Key) throws -> String? {
        if let value = try? decodeIfPresent(String.self, forKey: key) {
            return value
        }
        if let value = try? decodeIfPresent(Int.self, forKey: key) {
            return String(value)
        }
        if let value = try? decodeIfPresent(Double.self, forKey: key) {
            return String(value)
        }
        if let value = try? decodeIfPresent(Bool.self, forKey: key) {
            return value ? "true" : "false"
        }
        return nil
    }

    func decodeFlexibleDouble(forKey key: Key) throws -> Double {
        if let value = try decodeFlexibleDoubleIfPresent(forKey: key) {
            return value
        }
        throw DecodingError.valueNotFound(
            Double.self,
            DecodingError.Context(codingPath: codingPath + [key], debugDescription: "Missing double value")
        )
    }

    func decodeFlexibleDoubleIfPresent(forKey key: Key) throws -> Double? {
        if let value = try? decodeIfPresent(Double.self, forKey: key) {
            return value
        }
        if let value = try? decodeIfPresent(Int.self, forKey: key) {
            return Double(value)
        }
        if let value = try? decodeIfPresent(String.self, forKey: key) {
            return Double(value.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return nil
    }

    func decodeFlexibleBoolIfPresent(forKey key: Key) throws -> Bool? {
        if let value = try? decodeIfPresent(Bool.self, forKey: key) {
            return value
        }
        if let value = try? decodeIfPresent(Int.self, forKey: key) {
            return value != 0
        }
        if let value = try? decodeIfPresent(String.self, forKey: key) {
            switch value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            case "1", "true", "yes", "y":
                return true
            case "0", "false", "no", "n":
                return false
            default:
                return nil
            }
        }
        return nil
    }
}
