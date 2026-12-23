import Foundation

/// A system library with no public header, opened at run time.
/// Every symbol is optional so an OS update can only switch off one feature.
struct PrivateLibrary {
    private let handle: UnsafeMutableRawPointer?

    init(framework name: String) {
        handle = dlopen("/System/Library/PrivateFrameworks/\(name).framework/\(name)", RTLD_NOW)
        if handle == nil { NSLog("TrackEdge: %@ is not available on this macOS version", name) }
    }

    func function<Signature>(_ symbol: String, as type: Signature.Type) -> Signature? {
        guard let handle, let address = dlsym(handle, symbol) else { return nil }
        return unsafeBitCast(address, to: type)
    }
}
