import Foundation
import IOKit.hid

public enum HingeReport {
    public static func degrees(_ bytes: [UInt8], count: Int) -> Int? {
        guard count >= 3, bytes.count >= count, bytes[0] == 1 else { return nil }
        let angle = Int(bytes[1]) | (Int(bytes[2]) << 8)
        return angle <= 180 ? angle : nil
    }
}

/// Single-queue reader. No exclusive access and no writes to the controller.
public final class Hinge {
    private var manager: IOHIDManager?
    private var device: IOHIDDevice?
    private var bytes = [UInt8](repeating: 0, count: 16)

    public init() {}

    private func connect() {
        let match = [
            kIOHIDVendorIDKey: 0x05AC,
            kIOHIDProductIDKey: 0x8104,
            kIOHIDPrimaryUsagePageKey: 0x20,
            kIOHIDPrimaryUsageKey: 0x8A
        ] as CFDictionary
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, 0)
        IOHIDManagerSetDeviceMatching(manager, match)
        guard IOHIDManagerOpen(manager, 0) == kIOReturnSuccess else { return }
        guard let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>,
              let device = devices.first else {
            IOHIDManagerClose(manager, 0)
            return
        }
        self.manager = manager
        self.device = device
    }

    public func read() -> Int? {
        if device == nil { connect() }
        guard let device else { return nil }
        var count = bytes.count
        let result = IOHIDDeviceGetReport(device, kIOHIDReportTypeFeature, 1, &bytes, &count)
        guard result == kIOReturnSuccess else { return nil }
        return HingeReport.degrees(bytes, count: count)
    }

    public func close() {
        device = nil
        if let manager { IOHIDManagerClose(manager, 0) }
        manager = nil
    }

    deinit { close() }
}
