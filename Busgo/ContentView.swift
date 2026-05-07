import MapKit
import SwiftUI

struct ContentView: View {
    @State private var store = BusMapStore(apiClient: BusAPIClient())
    @State private var cameraPosition: MapCameraPosition = .region(.lutsk)

    var body: some View {
        TabView {
            BusMapScreen(store: store, cameraPosition: $cameraPosition)
                .tabItem {
                    Label("Map", systemImage: "map")
                }

            RoutesScreen(store: store)
                .tabItem {
                    Label("Routes", systemImage: "point.topleft.down.curvedto.point.bottomright.up")
                }

            VehiclesScreen(store: store)
                .tabItem {
                    Label("Vehicles", systemImage: "bus")
                }

            InfoScreen(store: store)
                .tabItem {
                    Label("Info", systemImage: "info.circle")
                }
        }
        .task {
            await store.refresh()
        }
        .task {
            while Task.isCancelled == false {
                try? await Task.sleep(for: .seconds(30))
                await store.refresh()
            }
        }
    }
}

private struct BusMapScreen: View {
    @Bindable var store: BusMapStore
    @Binding var cameraPosition: MapCameraPosition

    var body: some View {
        ZStack(alignment: .bottom) {
            Map(position: $cameraPosition, selection: $store.selectedVehicle) {
                ForEach(store.filteredVehicles) { vehicle in
                    if let coordinate = vehicle.coordinate {
                        Marker(vehicle.markerTitle, systemImage: vehicle.mapSymbolName, coordinate: coordinate)
                            .tint(vehicle.mapTint)
                            .tag(vehicle)
                    }
                }
            }
            .mapControls {
                MapCompass()
                MapPitchToggle()
                MapUserLocationButton()
                MapScaleView()
            }
            .ignoresSafeArea(edges: .top)

            VStack(spacing: 12) {
                StatusPanel(store: store)

                if let selectedVehicle = store.selectedVehicle {
                    VehicleDetailPanel(vehicle: selectedVehicle) {
                        store.selectedVehicle = nil
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
    }
}

private struct RoutesScreen: View {
    @Bindable var store: BusMapStore

    var body: some View {
        NavigationStack {
            List {
                filtersSection

                ForEach(store.filteredRoutes) { route in
                    Button {
                        store.selectRoute(route)
                    } label: {
                        RouteRow(route: route, isSelected: store.selectedRouteID == route.id)
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle("Routes")
            .searchable(text: $store.searchText, prompt: "Route, vehicle, direction")
            .refreshable {
                await store.refresh()
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Clear") {
                        store.clearFilters()
                    }
                    .disabled(store.selectedRouteID == nil && store.searchText.isEmpty && store.transportFilter == .all)
                }
            }
            .overlay {
                if store.filteredRoutes.isEmpty {
                    ContentUnavailableView("No routes", systemImage: "magnifyingglass", description: Text("Adjust search or filters."))
                }
            }
        }
    }

    private var filtersSection: some View {
        Section {
            Picker("Transport", selection: $store.transportFilter) {
                ForEach(TransportFilter.allCases) { filter in
                    Text(filter.rawValue).tag(filter)
                }
            }
            .pickerStyle(.segmented)

            if let selectedRouteID = store.selectedRouteID {
                HStack {
                    Text("Selected route")
                    Spacer()
                    Text(selectedRouteID)
                        .foregroundStyle(.secondary)
                    Button {
                        store.selectRoute(nil)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct VehiclesScreen: View {
    @Bindable var store: BusMapStore

    var body: some View {
        NavigationStack {
            List(store.filteredVehicles) { vehicle in
                VehicleRow(vehicle: vehicle)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        store.selectedVehicle = vehicle
                    }
            }
            .navigationTitle("Vehicles")
            .searchable(text: $store.searchText, prompt: "Route, plate, direction")
            .refreshable {
                await store.refresh()
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            await store.refresh()
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .disabled(store.isLoading)
                }
            }
            .overlay {
                if store.filteredVehicles.isEmpty {
                    ContentUnavailableView("No vehicles", systemImage: "bus", description: Text("No live vehicles match these filters."))
                }
            }
        }
    }
}

private struct InfoScreen: View {
    @Bindable var store: BusMapStore

    var body: some View {
        NavigationStack {
            List {
                Section("Live feed") {
                    LabeledContent("Visible vehicles", value: "\(store.activeVehicleCount)")
                    LabeledContent("Routes", value: "\(store.filteredRoutes.count)")
                    LabeledContent("Last updated", value: store.lastUpdated?.formatted(date: .omitted, time: .standard) ?? "Not loaded")
                    if let errorMessage = store.errorMessage {
                        Text(errorMessage)
                            .foregroundStyle(.red)
                    }
                    Button {
                        Task {
                            await store.refresh()
                        }
                    } label: {
                        Label(store.isLoading ? "Refreshing" : "Refresh now", systemImage: "arrow.clockwise")
                    }
                    .disabled(store.isLoading)
                }

                Section("Filters") {
                    Picker("Transport", selection: $store.transportFilter) {
                        ForEach(TransportFilter.allCases) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    Button("Reset filters") {
                        store.clearFilters()
                    }
                }

                Section("Attribution") {
                    Link("Lutsk open data portal", destination: URL(string: "https://data.lutskrada.gov.ua/dataset/b77b540c-ee9a-40e3-8388-0bc134cdec97")!)
                    Text("Data is provided by Lutsk City Council open data under Creative Commons Attribution 4.0.")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Busgo")
        }
    }
}

private struct StatusPanel: View {
    @Bindable var store: BusMapStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Lutsk buses")
                        .font(.headline)
                    Text(statusText)
                        .font(.caption)
                        .foregroundStyle(store.errorMessage == nil ? Color.secondary : Color.red)
                        .lineLimit(2)
                }

                Spacer(minLength: 8)

                Button {
                    Task {
                        await store.refresh()
                    }
                } label: {
                    if store.isLoading {
                        ProgressView()
                            .controlSize(.small)
                    } else {
                        Image(systemName: "arrow.clockwise")
                            .font(.title3)
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(store.isLoading)
                .accessibilityLabel("Refresh bus positions")
            }

            Picker("Transport", selection: $store.transportFilter) {
                ForEach(TransportFilter.allCases) { filter in
                    Text(filter.rawValue).tag(filter)
                }
            }
            .pickerStyle(.segmented)
        }
        .padding(14)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private var statusText: String {
        if let errorMessage = store.errorMessage {
            return errorMessage
        }
        if store.isLoading && store.vehicles.isEmpty {
            return "Loading live positions..."
        }
        if let lastUpdated = store.lastUpdated {
            return "\(store.activeVehicleCount) vehicles on \(store.filteredRoutes.count) routes, updated \(lastUpdated.formatted(date: .omitted, time: .shortened))"
        }
        return "Ready to load live positions"
    }
}

private struct RouteRow: View {
    let route: BusRoute
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            RouteBadge(title: route.title)

            VStack(alignment: .leading, spacing: 4) {
                Text(route.subtitle)
                    .font(.body)
                    .lineLimit(2)
                Text("\(route.transportType) · \(route.vehicleCount) live")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.blue)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct VehicleRow: View {
    let vehicle: BusVehicle

    var body: some View {
        HStack(spacing: 12) {
            RouteBadge(title: vehicle.markerTitle)

            VStack(alignment: .leading, spacing: 4) {
                Text(vehicle.pathName ?? vehicle.routeDisplayName)
                    .font(.body)
                    .lineLimit(2)
                Text("\(vehicle.carNumber ?? vehicle.busID) · \(vehicle.transportationTypeDescription ?? "Public transport") · \(vehicle.lastSeenDescription)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Text(vehicle.speed.map { "\($0.formatted(.number.precision(.fractionLength(0))))" } ?? "-")
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

private struct RouteBadge: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.headline)
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: 54, height: 38)
            .background(Color.blue, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct VehicleDetailPanel: View {
    let vehicle: BusVehicle
    let close: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(vehicle.routeDisplayName)
                        .font(.headline)
                    Text(vehicle.transportationTypeDescription ?? "Public transport")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button(action: close) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
                .accessibilityLabel("Close vehicle details")
            }

            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                detailRow("Vehicle", vehicle.carNumber ?? vehicle.busID)
                detailRow("Speed", vehicle.speed.map { "\($0.formatted(.number.precision(.fractionLength(0)))) km/h" } ?? "Unknown")
                detailRow("Direction", vehicle.pathName ?? "Unknown")
                detailRow("Carrier", vehicle.companyName ?? "Unknown")
                detailRow("Updated", vehicle.lastSeenDescription)
                detailRow("Accessible", vehicle.disabled == true ? "Yes" : "No")
            }
            .font(.subheadline)
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        GridRow {
            Text(title)
                .foregroundStyle(.secondary)
            Text(value)
                .lineLimit(2)
        }
    }
}

private extension BusVehicle {
    var mapSymbolName: String {
        transportationTypeDescription?.localizedCaseInsensitiveContains("Тролейбус") == true ? "tram.fill" : "bus.fill"
    }

    var mapTint: Color {
        transportationTypeDescription?.localizedCaseInsensitiveContains("Тролейбус") == true ? .green : .blue
    }
}

private extension MKCoordinateRegion {
    static let lutsk = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 50.7472, longitude: 25.3254),
        span: MKCoordinateSpan(latitudeDelta: 0.09, longitudeDelta: 0.09)
    )
}

#Preview {
    ContentView()
}
