import Foundation

/// Everything one half of the face says about its city.
struct Side: Sendable {
    let city: City
    let name: String
    let date: Date
    let digits: String
    let period: String?
    let day: String
    let light: Light
    let spans: [Sun.Span]

    init(city: City, nickname: String? = nil, date: Date, twelveHour: Bool) {
        self.city = city
        let nick = nickname?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        name = nick.isEmpty ? city.name : nick
        self.date = date

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = city.zone
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        let hour = parts.hour!, minute = parts.minute!
        if twelveHour {
            digits = String(format: "%d:%02d", (hour + 11) % 12 + 1, minute)
            period = hour < 12 ? "AM" : "PM"
        } else {
            digits = String(format: "%02d:%02d", hour, minute)
            period = nil
        }

        var style = Date.FormatStyle.dateTime.weekday(.abbreviated)
        style.timeZone = city.zone
        day = date.formatted(style)
        light = Sun.light(at: date, over: city)
        spans = Sun.spans(around: date, over: city)
    }

    struct Hour: Identifiable, Sendable {
        let date: Date
        let hour: Int
        var id: Int { Int(date.timeIntervalSince1970) }
    }

    /// The full local hours within `reach` hours of now. Zones at :30 and :45 land between the other tape's marks.
    func hours(reach: Double) -> [Hour] {
        let now = date.timeIntervalSince1970
        let first = now - reach * 3600
        var result: [Hour] = []
        // Zone changes always fall on a quarter hour, so walk quarters and keep the ones that read :00.
        var t = (first / 900).rounded(.up) * 900
        while t <= now + reach * 3600 {
            let moment = Date(timeIntervalSince1970: t)
            let local = Int(t) + city.zone.secondsFromGMT(for: moment)
            if local % 3600 == 0 {
                result.append(Hour(date: moment, hour: (local / 3600) % 24))
            }
            t += 900
        }
        return result
    }
}

struct Face: Sendable {
    let top: Side
    let bottom: Side
    /// Minutes the face has been moved away from the present.
    let shift: Int
    let twelveHour: Bool

    init(top: City, bottom: City, topName: String? = nil, bottomName: String? = nil,
         now: Date, shift: Int = 0, twelveHour: Bool) {
        let date = now.addingTimeInterval(Double(shift) * 60)
        self.top = Side(city: top, nickname: topName, date: date, twelveHour: twelveHour)
        self.bottom = Side(city: bottom, nickname: bottomName, date: date, twelveHour: twelveHour)
        self.shift = shift
        self.twelveHour = twelveHour
    }

    var date: Date { top.date }

    /// How far the bottom city is ahead of the top one, such as "+5½h".
    var gap: String {
        let seconds = bottom.city.zone.secondsFromGMT(for: date) - top.city.zone.secondsFromGMT(for: date)
        return seconds == 0 ? "same time" : Face.offset(minutes: seconds / 60)
    }

    static func offset(minutes: Int) -> String {
        let hours = abs(minutes) / 60, rest = abs(minutes) % 60
        let sign = minutes < 0 ? "−" : "+"
        let fraction = [0: "", 15: "¼", 30: "½", 45: "¾"][rest]
        guard let fraction else { return String(format: "%@%d:%02d", sign, hours, rest) }
        return sign + (hours == 0 && rest > 0 ? "" : "\(hours)") + fraction + "h"
    }

    static var deviceUsesTwelveHour: Bool {
        DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .autoupdatingCurrent)?
            .contains("a") ?? false
    }
}
