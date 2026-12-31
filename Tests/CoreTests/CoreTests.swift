import XCTest
@testable import OffsetCore

final class CoreTests: XCTestCase {
    private func at(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }
    private func city(_ id: String) -> City { City.find(id)! }
    private var newYork: City { city("America/New_York|New York") }

    func testEveryCityIsUsable() {
        XCTAssertGreaterThan(City.all.count, 480)
        XCTAssertEqual(Set(City.all.map(\.id)).count, City.all.count)
        XCTAssertEqual(City.popular.count, 20)
        XCTAssertEqual(City.ranked.count, City.all.count)
    }

    func testSearch() {
        XCTAssertEqual(City.search("sao pa").first?.name, "São Paulo")
        XCTAssertEqual(City.search("san fr").first?.zoneID, "America/Los_Angeles")
        XCTAssertTrue(City.search("zzzz").isEmpty)
    }

    func testDigitsAndDays() {
        let face = Face(top: newYork, bottom: city("Asia/Tokyo|Tokyo"),
                        now: at("2026-12-31T15:48:00Z"), twelveHour: false)
        XCTAssertEqual(face.top.digits, "10:48")
        XCTAssertEqual(face.bottom.digits, "00:48")
        XCTAssertNotEqual(face.top.day, face.bottom.day)
        XCTAssertEqual(face.gap, "+14h")
    }

    func testTwelveHourClock() {
        func read(_ iso: String) -> (String, String?) {
            let side = Side(city: city("Europe/London|London"), date: at(iso), twelveHour: true)
            return (side.digits, side.period)
        }
        XCTAssertTrue(read("2026-01-10T00:05:00Z") == ("12:05", "AM"))
        XCTAssertTrue(read("2026-01-10T12:00:00Z") == ("12:00", "PM"))
        XCTAssertTrue(read("2026-01-10T21:30:00Z") == ("9:30", "PM"))
    }

    func testGapFollowsDaylightSaving() {
        // The US moves its clocks three weeks before the UK does.
        let london = city("Europe/London|London")
        func gap(_ iso: String) -> String {
            Face(top: newYork, bottom: london, now: at(iso), twelveHour: false).gap
        }
        XCTAssertEqual(gap("2026-03-01T12:00:00Z"), "+5h")
        XCTAssertEqual(gap("2026-03-15T12:00:00Z"), "+4h")
        XCTAssertEqual(gap("2026-04-15T12:00:00Z"), "+5h")
    }

    func testOffsets() {
        XCTAssertEqual(Face.offset(minutes: 630), "+10½h")
        XCTAssertEqual(Face.offset(minutes: -195), "−3¼h")
        XCTAssertEqual(Face.offset(minutes: 30), "+½h")
        XCTAssertEqual(Face.offset(minutes: 125), "+2:05")
    }

    func testShiftMovesBothCities() {
        let face = Face(top: newYork, bottom: city("Asia/Kolkata|Mumbai"),
                        now: at("2026-12-31T15:48:00Z"), shift: 180, twelveHour: false)
        XCTAssertEqual(face.top.digits, "13:48")
        XCTAssertEqual(face.bottom.digits, "00:18")
    }

    func testHalfHourZoneMarks() {
        let mumbai = Side(city: city("Asia/Kolkata|Mumbai"), date: at("2026-06-01T12:00:00Z"), twelveHour: false)
        let marks = mumbai.hours(reach: 3)
        XCTAssertEqual(marks.map(\.hour), [15, 16, 17, 18, 19, 20])
        XCTAssertEqual(Int(marks[0].date.timeIntervalSince1970) % 3600, 1800)
    }

    func testHourMarksSkipTheSpringGap() {
        let side = Side(city: newYork, date: at("2026-03-08T07:00:00Z"), twelveHour: false)
        XCTAssertEqual(side.hours(reach: 2).map(\.hour), [0, 1, 3, 4, 5])
    }

    func testSunriseMatchesAlmanac() {
        // New York, 21 June 2026: sunrise 05:25, sunset 20:31 EDT. London, 21 December: 08:04 and 15:53.
        func altitude(_ iso: String, _ c: City) -> Double {
            Sun.altitude(at: at(iso), latitude: c.latitude, longitude: c.longitude)
        }
        let london = city("Europe/London|London")
        for value in [altitude("2026-06-21T09:25:00Z", newYork), altitude("2026-06-22T00:31:00Z", newYork),
                      altitude("2026-12-21T08:04:00Z", london), altitude("2026-12-21T15:53:00Z", london)] {
            XCTAssertEqual(value, -0.83, accuracy: 0.35)
        }
    }

    func testPolarDayAndNight() {
        let svalbard = city("Arctic/Longyearbyen|Longyearbyen")
        XCTAssertEqual(Sun.spans(around: at("2026-06-21T12:00:00Z"), over: svalbard).map(\.light), [.day])
        XCTAssertEqual(Sun.spans(around: at("2026-12-21T12:00:00Z"), over: svalbard).map(\.light), [.night])
    }

    func testSpansKeepTheirIdentityAsTimeMoves() {
        let now = at("2026-12-31T15:48:00Z")
        let before = Sun.spans(around: now, over: newYork)
        let after = Sun.spans(around: now.addingTimeInterval(3600), over: newYork)
        XCTAssertGreaterThanOrEqual(Set(before.map(\.id)).intersection(after.map(\.id)).count, before.count - 2)
        for (a, b) in zip(before, before.dropFirst()) { XCTAssertEqual(a.end, b.start) }
    }

    func testDeviceCity() {
        let paris = City.device(TimeZone(identifier: "Europe/Paris")!)
        XCTAssertEqual(paris.name, "Paris")
        XCTAssertEqual(paris.id, City.deviceID)
        XCTAssertEqual(City.device(TimeZone(identifier: "UTC")!).longitude, 0)
    }
}
