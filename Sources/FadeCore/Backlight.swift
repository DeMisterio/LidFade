import CoreGraphics
import Darwin

/// Resolve both symbols at runtime so an incompatible OS just disables the effect.
public final class Backlight {
    private typealias Reader = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias Writer = @convention(c) (CGDirectDisplayID, Float) -> Int32
    private let handle: UnsafeMutableRawPointer
    private let get: Reader
    private let set: Writer
    public let id: CGDirectDisplayID

    public init?() {
        var ids = [CGDirectDisplayID](repeating: 0, count: 32)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(UInt32(ids.count), &ids, &count) == .success,
              let id = ids.prefix(Int(count)).first(where: { CGDisplayIsBuiltin($0) != 0 }),
              let handle = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices",
                                  RTLD_LAZY | RTLD_LOCAL) else { return nil }
        guard let reader = dlsym(handle, "DisplayServicesGetBrightness"),
              let writer = dlsym(handle, "DisplayServicesSetBrightness") else {
            dlclose(handle)
            return nil
        }
        self.handle = handle
        self.id = id
        get = unsafeBitCast(reader, to: Reader.self)
        set = unsafeBitCast(writer, to: Writer.self)
    }

    public func read() -> Double? {
        var value: Float = 0
        guard CGDisplayIsBuiltin(id) != 0, get(id, &value) == 0,
              (0...1).contains(value) else { return nil }
        return Double(value)
    }

    public func write(_ value: Double) -> Bool {
        guard CGDisplayIsBuiltin(id) != 0, (0...1).contains(value) else { return false }
        return set(id, Float(value)) == 0
    }

    deinit { dlclose(handle) }
}
