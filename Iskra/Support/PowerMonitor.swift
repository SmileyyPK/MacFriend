import Foundation
import IOKit.ps

/// Stan baterii z IOKit (bez uprawnień). Komputery bez baterii zwracają `nil`.
enum PowerMonitor {
    struct Battery: Equatable {
        /// Naładowanie w procentach (0–100).
        var percent: Int
        /// Czy komputer działa z baterii (a nie z ładowarki).
        var onBattery: Bool
    }

    static var battery: Battery? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for source in list {
            guard let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let current = d[kIOPSCurrentCapacityKey] as? Int,
                  let max = d[kIOPSMaxCapacityKey] as? Int, max > 0 else { continue }
            let state = d[kIOPSPowerSourceStateKey] as? String
            return Battery(percent: Int((Double(current) / Double(max) * 100).rounded()),
                           onBattery: state == kIOPSBatteryPowerValue)
        }
        return nil
    }
}

/// Kiedy smoczek jest zmęczony baterią: poniżej 20% na baterii; odpoczywa dopiero powyżej 25%
/// albo po podłączeniu ładowarki (żeby nie migał przy 20/21%).
enum LowBattery {
    static let enterBelow = 20
    static let leaveAbove = 25

    static func isLow(_ battery: PowerMonitor.Battery?, wasLow: Bool) -> Bool {
        guard let battery, battery.onBattery else { return false }
        return wasLow ? battery.percent <= leaveAbove : battery.percent <= enterBelow
    }
}
