import Foundation

// 비공개 프레임워크를 열고 함수를 꺼내는 도우미
struct PrivateFramework {
    private let handle: UnsafeMutableRawPointer

    init?(_ name: String) {
        let path = "/System/Library/PrivateFrameworks/\(name).framework/\(name)"
        guard let handle = dlopen(path, RTLD_NOW) else { return nil }
        self.handle = handle
    }

    func function<T>(_ name: String, as type: T.Type) -> T? {
        dlsym(handle, name).map { unsafeBitCast($0, to: type) }
    }
}
