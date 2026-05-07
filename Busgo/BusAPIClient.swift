import Foundation

struct BusAPIClient {
    var session: URLSession = .shared
    var apiToken: String = BusAPIClient.configuredAPIToken

    private static let baseURL = URL(string: "https://uavts.kentkart.com/api/118/v1/latestdevicedata/get")!
    private static let fields = [
        "bus_id",
        "lat",
        "lon",
        "route_code",
        "route_name",
        "transportation_type",
        "trans_type_description",
        "speed",
        "car_no",
        "date_time",
        "utctime",
        "edge_code",
        "display_route_code",
        "comp_name",
        "path_code",
        "path_name",
        "driver_code",
        "bike",
        "disabled"
    ].joined(separator: ",")

    private static let publicOpenDataToken = "eyJhbGciOiJSUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJrZW50a2FydC5jb20iLCJzdWIiOiIxNzkwIiwiYXVkIjoiYjNBNFZUUyIsImV4cCI6MjU1Mzc2NTEzMywibmJmIjoxNTc1NDUwNzkzLCJpYXQiOjE1NzU0NTA3OTMsImp0aSI6IiIsInJvbGUiOlsidmlldyJdLCJuZXRzIjpbeyJOSUQiOiIxMTgiLCJEIjoiMSIsIk5BTUUiOiJMVVRTSyJ9XSwibGFuZyI6ImVuIiwidXNlcm5hbWUiOiJvcGVuZGF0YSJ9.mS9qlsg68h9eN1uL_8jIVQQJop-ZDG9uPCHFvmEZAYd2Ba2ckTMz6fL-qfNT5wFc8KD9mvfLAMchfmJK5rPSr01EGqYYprQf-5SE1FCgmcVi5xnltj9U13dbaZPmOoY0h9rZ35ttQH7ZXRLOUdSZRnlNdQjllxz2pt0D7bxk1opknR52RI9kpK252pNn1-YkVtG0-XbO0G9KN2P8kDvzq4IiOGF7nRtV0UyyRvuP9XZN2jk-vvBJft-Zvs0MBKB8p0-lKIz-YyzhiORxveiS7DGWnnJfBVv53gz83me0dXCtYRCyrXfrz4kw7OM5NNjA3Md_z6UdlapqJFIm_OwMKw"

    func fetchLatestVehicles() async throws -> [BusVehicle] {
        let token = apiToken.trimmingCharacters(in: .whitespacesAndNewlines)
        let requestURL = try makeLatestVehiclesURL(apiToken: token.isEmpty ? Self.publicOpenDataToken : token)
        let (data, response) = try await session.data(from: requestURL)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw BusAPIError.invalidResponse
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw BusAPIError.httpStatus(httpResponse.statusCode)
        }

        let vehicles = try decodeVehicles(from: data)
        return vehicles.filter(\.isCoordinateValid)
    }

    private func makeLatestVehiclesURL(apiToken: String) throws -> URL {
        var components = URLComponents(url: Self.baseURL, resolvingAgainstBaseURL: false)
        components?.queryItems = [
            URLQueryItem(name: "fields", value: Self.fields),
            URLQueryItem(name: "filters", value: ""),
            URLQueryItem(name: "sort", value: "bus_id|asc"),
            URLQueryItem(name: "start", value: "0"),
            URLQueryItem(name: "limit", value: "500"),
            URLQueryItem(name: "dc", value: String(Int(Date().timeIntervalSince1970 * 1000))),
            URLQueryItem(name: "access_token", value: apiToken)
        ]

        guard let url = components?.url else {
            throw BusAPIError.invalidURL
        }
        return url
    }

    private static var configuredAPIToken: String {
        guard let token = Bundle.main.object(forInfoDictionaryKey: "LutskBusAPIToken") as? String else {
            return ""
        }

        let trimmed = token.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed == "$(LUTSK_BUS_API_TOKEN)" ? "" : trimmed
    }

    private func decodeVehicles(from data: Data) throws -> [BusVehicle] {
        let json = try JSONSerialization.jsonObject(with: data)

        if let object = json as? [String: Any],
           let code = object["code"] as? Int,
           code != 0,
           code != 200 {
            throw BusAPIError.apiMessage(object["message"] as? String ?? "Error code \(code)")
        }

        let rows: Any?
        if let object = json as? [String: Any],
           let dataEnvelope = object["data"] as? [String: Any],
           let nestedRows = dataEnvelope["data"] {
            rows = nestedRows
        } else if let object = json as? [String: Any],
                  let directRows = object["data"] {
            rows = directRows
        } else {
            rows = json
        }

        guard let rows else {
            return []
        }

        let rowData = try JSONSerialization.data(withJSONObject: rows)
        return try JSONDecoder().decode([BusVehicle].self, from: rowData)
    }
}

enum BusAPIError: LocalizedError, Equatable {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case apiMessage(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "The bus API URL could not be created."
        case .invalidResponse:
            "The bus API returned an invalid response."
        case .httpStatus(let statusCode):
            "The bus API returned HTTP \(statusCode)."
        case .apiMessage(let message):
            "The bus API returned: \(message)"
        }
    }
}
