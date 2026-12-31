import Foundation

struct City: Identifiable, Hashable, Sendable {
    let zoneID: String
    let name: String
    let country: String
    let latitude: Double
    let longitude: Double
    /// True for the entry that follows the phone from zone to zone.
    var followsDevice = false

    var id: String { followsDevice ? City.deviceID : "\(zoneID)|\(name)" }
    var zone: TimeZone { TimeZone(identifier: zoneID) ?? .current }
    var countryName: String {
        Locale.current.localizedString(forRegionCode: country) ?? country
    }
}

extension City {
    static let deviceID = "device"

    static let all: [City] = CityData.table.split(separator: "\n").compactMap { line in
        let f = line.trimmingCharacters(in: .whitespaces).components(separatedBy: "|")
        guard f.count == 5, let lat = Double(f[3]), let lon = Double(f[4]),
              TimeZone(identifier: f[0]) != nil else { return nil }
        return City(zoneID: f[0], name: f[1], country: f[2], latitude: lat, longitude: lon)
    }

    private static let byID = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    static func find(_ id: String?) -> City? {
        guard let id else { return nil }
        return id == deviceID ? device() : byID[id]
    }

    /// The place that stands for the phone's own time zone.
    static func device(_ zone: TimeZone = .autoupdatingCurrent) -> City {
        let ownName = zone.identifier.components(separatedBy: "/").last!
            .replacingOccurrences(of: "_", with: " ")
        let inZone = all.filter { $0.zoneID == zone.identifier }
        if var match = inZone.first(where: { $0.name == ownName }) ?? inZone.first {
            match.followsDevice = true
            return match
        }
        // An alias we have no coordinates for: put it on the meridian of its standard offset.
        let standard = Double(zone.secondsFromGMT()) - zone.daylightSavingTimeOffset()
        return City(zoneID: zone.identifier, name: ownName, country: "",
                    latitude: 35, longitude: standard / 240, followsDevice: true)
    }

    /// What the second slot shows until a city is chosen.
    static func defaultPartner(for first: City) -> City {
        let london = byID["Europe/London|London"]!
        let tokyo = byID["Asia/Tokyo|Tokyo"]!
        return first.zoneID == london.zoneID ? tokyo : london
    }

    static let popular: [City] = [
        "America/New_York|New York", "America/Los_Angeles|Los Angeles", "America/Los_Angeles|San Francisco",
        "America/Chicago|Chicago", "America/Toronto|Toronto", "America/Sao_Paulo|São Paulo",
        "Europe/London|London", "Europe/Paris|Paris", "Europe/Berlin|Berlin", "Europe/Lisbon|Lisbon",
        "Africa/Lagos|Lagos", "Asia/Dubai|Dubai", "Asia/Kolkata|Mumbai", "Asia/Singapore|Singapore",
        "Asia/Hong_Kong|Hong Kong", "Asia/Shanghai|Shanghai", "Asia/Tokyo|Tokyo", "Asia/Seoul|Seoul",
        "Australia/Sydney|Sydney", "Pacific/Auckland|Auckland",
    ].compactMap { byID[$0] }

    /// Popular cities first, then everything else by name.
    static let ranked: [City] = {
        let top = Set(popular)
        return popular + all.filter { !top.contains($0) }
    }()

    static func search(_ text: String) -> [City] {
        let query = text.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return ranked }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        let starts = ranked.filter { $0.name.range(of: query, options: options.union(.anchored)) != nil }
        let seen = Set(starts)
        return starts + ranked.filter {
            !seen.contains($0) && ($0.name.range(of: query, options: options) != nil
                || $0.countryName.range(of: query, options: options) != nil
                || $0.zoneID.range(of: query, options: options) != nil)
        }
    }
}
