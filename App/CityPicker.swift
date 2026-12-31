import SwiftUI

struct CityPicker: View {
    let selected: String
    let onPick: (City) -> Void

    @State private var query = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let results = City.search(query)
        NavigationStack {
            List {
                if query.isEmpty {
                    row(.device(), title: "Wherever I am")
                }
                ForEach(results) { row($0, title: $0.name) }
            }
            .listStyle(.plain)
            .overlay {
                if results.isEmpty { ContentUnavailableView.search(text: query) }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "City or country")
            .navigationTitle("Choose a city")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private func row(_ city: City, title: String) -> some View {
        Button {
            onPick(city)
            dismiss()
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    Text(city.followsDevice ? city.name : city.countryName)
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                Text(Date.now, format: time(in: city.zone)).monospacedDigit().foregroundStyle(.secondary)
                Image(systemName: "checkmark").fontWeight(.semibold).opacity(city.id == selected ? 1 : 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(city.id == selected ? .isSelected : [])
    }

    private func time(in zone: TimeZone) -> Date.FormatStyle {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = zone
        return style
    }
}
