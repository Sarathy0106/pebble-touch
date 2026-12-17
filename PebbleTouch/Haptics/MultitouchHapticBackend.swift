import Foundation

/// Private-framework haptic backend using `MultitouchSupport.framework` (`MTActuator*`)
/// via `dlopen`/`dlsym`, enabling trackpad actuation even when PebbleTouch is not frontmost.
/// Falls back to `SystemHapticBackend` if the framework or trackpad actuator is unavailable.
@MainActor
final class MultitouchHapticBackend: HapticBackend {
    private let fallback: HapticBackend
    private var actuator: ActuatorSession?

    init(fallback: HapticBackend? = nil) {
        self.fallback = fallback ?? SystemHapticBackend()
        self.actuator = ActuatorSession()
    }

    var isUsingMultitouch: Bool {
        actuator != nil
    }

    func perform(_ pattern: HapticPattern) {
        guard let actuator else {
            fallback.perform(pattern)
            return
        }

        let actuationID: Int32 = switch pattern {
        case .alignment:
            1
        case .generic:
            3
        case .levelChange:
            6
        }

        if !actuator.actuate(id: actuationID) {
            // Reopen once in case sleep/wake invalidated the actuator handle.
            self.actuator = ActuatorSession()
            if let reopened = self.actuator, reopened.actuate(id: actuationID) {
                return
            }
            fallback.perform(pattern)
        }
    }

    func reconnect() {
        actuator = ActuatorSession()
    }
}

private final class ActuatorSession {
    private typealias CreateDefaultFn = @convention(c) () -> UnsafeMutableRawPointer?
    private typealias GetDeviceIDFn = @convention(c) (UnsafeMutableRawPointer, UnsafeMutablePointer<UInt64>) -> Int32
    private typealias CreateActuatorFn = @convention(c) (UInt64) -> UnsafeMutableRawPointer?
    private typealias OpenFn = @convention(c) (UnsafeMutableRawPointer) -> Int32
    private typealias IsOpenFn = @convention(c) (UnsafeMutableRawPointer) -> Bool
    private typealias ActuateFn = @convention(c) (UnsafeMutableRawPointer, Int32, UInt32, Float, Float) -> Int32
    private typealias CloseFn = @convention(c) (UnsafeMutableRawPointer) -> Int32

    private static let frameworkPath =
        "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"

    private let handle: UnsafeMutableRawPointer
    private let actuatorRef: UnsafeMutableRawPointer
    private let actuateFn: ActuateFn
    private let isOpenFn: IsOpenFn
    private let closeFn: CloseFn

    init?() {
        guard let handle = dlopen(Self.frameworkPath, RTLD_LAZY) else {
            return nil
        }

        guard
            let createDefaultSym = dlsym(handle, "MTDeviceCreateDefault"),
            let getDeviceIDSym = dlsym(handle, "MTDeviceGetDeviceID"),
            let createActuatorSym = dlsym(handle, "MTActuatorCreateFromDeviceID"),
            let openSym = dlsym(handle, "MTActuatorOpen"),
            let isOpenSym = dlsym(handle, "MTActuatorIsOpen"),
            let actuateSym = dlsym(handle, "MTActuatorActuate"),
            let closeSym = dlsym(handle, "MTActuatorClose")
        else {
            dlclose(handle)
            return nil
        }

        let createDefault = unsafeBitCast(createDefaultSym, to: CreateDefaultFn.self)
        let getDeviceID = unsafeBitCast(getDeviceIDSym, to: GetDeviceIDFn.self)
        let createActuator = unsafeBitCast(createActuatorSym, to: CreateActuatorFn.self)
        let openActuator = unsafeBitCast(openSym, to: OpenFn.self)
        let isOpen = unsafeBitCast(isOpenSym, to: IsOpenFn.self)
        let actuate = unsafeBitCast(actuateSym, to: ActuateFn.self)
        let closeActuator = unsafeBitCast(closeSym, to: CloseFn.self)

        guard let device = createDefault() else {
            dlclose(handle)
            return nil
        }

        var deviceID: UInt64 = 0
        guard getDeviceID(device, &deviceID) == 0,
              let actuatorRef = createActuator(deviceID),
              openActuator(actuatorRef) == 0
        else {
            dlclose(handle)
            return nil
        }

        self.handle = handle
        self.actuatorRef = actuatorRef
        self.actuateFn = actuate
        self.isOpenFn = isOpen
        self.closeFn = closeActuator
    }

    func actuate(id: Int32) -> Bool {
        guard isOpenFn(actuatorRef) else { return false }
        return actuateFn(actuatorRef, id, 0, 0.0, 0.0) == 0
    }

    deinit {
        _ = closeFn(actuatorRef)
        dlclose(handle)
    }
}
