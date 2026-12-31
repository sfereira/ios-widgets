import AppIntents
import WidgetKit

struct CityEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "City"
    static let defaultQuery = CityQuery()

    let id: String
    let name: String
    let detail: String

    init(_ city: City) {
        id = city.id
        name = city.followsDevice ? "Wherever I am" : city.name
        detail = city.followsDevice ? "Follows your iPhone, now \(city.name)" : city.countryName
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", subtitle: "\(detail)")
    }
}

struct CityQuery: EntityStringQuery {
    func entities(for identifiers: [String]) async throws -> [CityEntity] {
        identifiers.compactMap(City.find).map(CityEntity.init)
    }

    func entities(matching string: String) async throws -> [CityEntity] {
        City.search(string).map(CityEntity.init)
    }

    func suggestedEntities() async throws -> [CityEntity] {
        ([City.device()] + City.ranked).map(CityEntity.init)
    }
}

enum PaletteChoice: String, AppEnum {
    case runway, harbour, press, court, kiosk

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Colours"
    static let caseDisplayRepresentations: [PaletteChoice: DisplayRepresentation] = [
        .runway: DisplayRepresentation(title: "Runway", subtitle: "Yellow, orange, navy"),
        .harbour: DisplayRepresentation(title: "Harbour", subtitle: "Ice, coral, deep teal"),
        .press: DisplayRepresentation(title: "Press", subtitle: "White, grey, black"),
        .court: DisplayRepresentation(title: "Court", subtitle: "Lime, clay, forest"),
        .kiosk: DisplayRepresentation(title: "Kiosk", subtitle: "Pink, red, burgundy"),
    ]

    var palette: Palette { Palette(rawValue: rawValue) ?? .runway }
}

enum NumeralsChoice: String, AppEnum {
    case block, rounded, mono, serif

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Numerals"
    static let caseDisplayRepresentations: [NumeralsChoice: DisplayRepresentation] = [
        .block: "Block", .rounded: "Rounded", .mono: "Mono", .serif: "Serif",
    ]

    var numerals: Numerals { Numerals(rawValue: rawValue) ?? .block }
}

enum HourChoice: String, AppEnum {
    case system, twelve, twentyFour

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Clock"
    static let caseDisplayRepresentations: [HourChoice: DisplayRepresentation] = [
        .system: "Same as iPhone", .twelve: "12-hour", .twentyFour: "24-hour",
    ]

    var twelveHour: Bool {
        switch self {
        case .system: Face.deviceUsesTwelveHour
        case .twelve: true
        case .twentyFour: false
        }
    }
}

struct OffsetConfiguration: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Two Cities"
    static let description = IntentDescription("Two cities, their time and their daylight.")

    @Parameter(title: "Top city")
    var top: CityEntity?

    @Parameter(title: "Call it")
    var topName: String?

    @Parameter(title: "Bottom city")
    var bottom: CityEntity?

    @Parameter(title: "Call it")
    var bottomName: String?

    @Parameter(title: "Colours", default: .runway)
    var palette: PaletteChoice

    @Parameter(title: "Numerals", default: .block)
    var numerals: NumeralsChoice

    @Parameter(title: "Clock", default: .system)
    var hours: HourChoice

    var topCity: City { City.find(top?.id) ?? .device() }
    var bottomCity: City { City.find(bottom?.id) ?? .defaultPartner(for: topCity) }

    func face(now: Date, shift: Int = 0) -> Face {
        Face(top: topCity, bottom: bottomCity, topName: topName, bottomName: bottomName,
             now: now, shift: shift, twelveHour: hours.twelveHour)
    }

    /// Widgets that show the same pair move together.
    var pair: String { "\(topCity.id)>\(bottomCity.id)" }
}
