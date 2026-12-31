import Foundation

enum Light: Sendable {
    case day, low, night
}

/// Where the sun stands over a city. Good to a fraction of a degree, which is a minute or two of clock time.
enum Sun {
    /// Degrees above the horizon.
    static func altitude(at date: Date, latitude: Double, longitude: Double) -> Double {
        let rad = Double.pi / 180
        let days = date.timeIntervalSince1970 / 86400 + 2440587.5 - 2451545
        let anomaly = (357.529 + 0.98560028 * days) * rad
        let mean = 280.459 + 0.98564736 * days
        let ecliptic = (mean + 1.915 * sin(anomaly) + 0.020 * sin(2 * anomaly)) * rad
        let tilt = (23.439 - 0.00000036 * days) * rad
        let ascension = atan2(cos(tilt) * sin(ecliptic), cos(ecliptic))
        let declination = asin(sin(tilt) * sin(ecliptic))
        let sidereal = (280.46061837 + 360.98564736629 * days + longitude) * rad
        let phi = latitude * rad
        return asin(sin(phi) * sin(declination)
            + cos(phi) * cos(declination) * cos(sidereal - ascension)) / rad
    }

    /// `low` is the hour or so around sunrise and sunset, with the sun within 6° of the horizon.
    static func light(at date: Date, over city: City) -> Light {
        let altitude = altitude(at: date, latitude: city.latitude, longitude: city.longitude)
        return altitude > 6 ? .day : altitude > -6 ? .low : .night
    }

    struct Span: Identifiable, Sendable {
        let start: Date
        let end: Date
        let light: Light
        /// Stable while time moves on, so the tape slides instead of redrawing.
        let id: Int
    }

    /// Runs of equal light for `reach` hours on both sides of `date`.
    static func spans(around date: Date, over city: City, reach: Double = 36) -> [Span] {
        let step = 600.0
        // Sample on an absolute grid: the same sunset is found at the same second every time.
        let first = ((date.timeIntervalSince1970 - reach * 3600) / step).rounded(.down) * step
        let last = date.timeIntervalSince1970 + reach * 3600
        func light(_ t: Double) -> Light { Sun.light(at: Date(timeIntervalSince1970: t), over: city) }

        var spans: [Span] = []
        var start = first, current = light(first), t = first
        while t < last {
            let next = light(t + step)
            if next != current {
                var a = t, b = t + step
                while b - a > 30 {
                    let mid = (a + b) / 2
                    if light(mid) == current { a = mid } else { b = mid }
                }
                spans.append(Span(start: Date(timeIntervalSince1970: start),
                                  end: Date(timeIntervalSince1970: b), light: current, id: Int(b)))
                start = b
                current = next
            }
            t += step
        }
        spans.append(Span(start: Date(timeIntervalSince1970: start),
                          end: Date(timeIntervalSince1970: t), light: current, id: -1))
        return spans
    }
}
