import Darwin
import Foundation

/// A system call that failed. It holds the error number only, never a path (PRI-3).
nonisolated struct LibraryDiskError: Error, Equatable {
    let code: Int32

    static var last: LibraryDiskError { LibraryDiskError(code: errno) }
}

nonisolated enum FilePresence: Equatable, Sendable {
    case present, missing
    /// The system would not say. Not the same as missing.
    case unknown
}

/// The file system calls of the store, behind a protocol so tests can make each one fail.
nonisolated protocol LibraryDisk: Sendable {
    func presence(_ file: URL) -> FilePresence
    /// The first `limit` bytes, or all of a shorter file.
    func read(_ file: URL, upTo limit: Int) throws -> Data
    /// Writes the file and has it on the disk before returning.
    func write(_ data: Data, to file: URL) throws
    func rename(_ file: URL, to target: URL) throws
    /// Asks the system to put a folder's entries, such as a rename, on disk (ADR-003, P3). False when it failed.
    func sync(folder: URL) -> Bool
    func remove(_ file: URL) throws
    func makeFolder(_ folder: URL) throws
    /// The names of the plain files in a folder. Empty when there is no such folder, nil when it cannot be listed.
    func fileNames(in folder: URL) -> [String]?
}

nonisolated struct PosixDisk: LibraryDisk {
    private static let chunk = 1 << 20

    func presence(_ file: URL) -> FilePresence {
        var status = stat()
        if lstat(file.path(percentEncoded: false), &status) == 0 { return .present }
        return errno == ENOENT ? .missing : .unknown
    }

    func read(_ file: URL, upTo limit: Int) throws -> Data {
        let descriptor = open(file.path(percentEncoded: false), O_RDONLY)
        guard descriptor >= 0 else { throw LibraryDiskError.last }
        defer { close(descriptor) }
        var status = stat()
        guard fstat(descriptor, &status) == 0 else { throw LibraryDiskError.last }
        var data = Data(capacity: min(Int(status.st_size), limit))
        var buffer = [UInt8](repeating: 0, count: Self.chunk)
        while data.count < limit {
            let wanted = min(buffer.count, limit - data.count)
            let count = buffer.withUnsafeMutableBytes { Darwin.read(descriptor, $0.baseAddress, wanted) }
            if count == 0 { break }
            if count < 0 {
                if errno == EINTR { continue }
                throw LibraryDiskError.last
            }
            data.append(contentsOf: buffer[0..<count])
        }
        return data
    }

    func write(_ data: Data, to file: URL) throws {
        let descriptor = open(file.path(percentEncoded: false), O_WRONLY | O_CREAT | O_TRUNC, 0o644)
        guard descriptor >= 0 else { throw LibraryDiskError.last }
        var isOpen = true
        defer { if isOpen { close(descriptor) } }
        try data.withUnsafeBytes { bytes in
            var done = 0
            while done < bytes.count {
                let count = Darwin.write(descriptor, bytes.baseAddress! + done, bytes.count - done)
                if count < 0 {
                    if errno == EINTR { continue }
                    throw LibraryDiskError.last
                }
                done += count
            }
        }
        // fsync alone leaves the bytes in the drive's own cache.
        guard fcntl(descriptor, F_FULLFSYNC) != -1 else { throw LibraryDiskError.last }
        isOpen = false
        guard close(descriptor) == 0 else { throw LibraryDiskError.last }
    }

    func rename(_ file: URL, to target: URL) throws {
        guard Darwin.rename(file.path(percentEncoded: false), target.path(percentEncoded: false)) == 0 else {
            throw LibraryDiskError.last
        }
    }

    func sync(folder: URL) -> Bool {
        let descriptor = open(folder.path(percentEncoded: false), O_RDONLY)
        guard descriptor >= 0 else { return false }
        defer { close(descriptor) }
        return fcntl(descriptor, F_FULLFSYNC) != -1
    }

    func remove(_ file: URL) throws {
        guard unlink(file.path(percentEncoded: false)) == 0 else { throw LibraryDiskError.last }
    }

    func makeFolder(_ folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    func fileNames(in folder: URL) -> [String]? {
        guard let listing = opendir(folder.path(percentEncoded: false)) else {
            return errno == ENOENT ? [] : nil
        }
        defer { closedir(listing) }
        var names: [String] = []
        while true {
            errno = 0
            guard let entry = readdir(listing) else { return errno == 0 ? names : nil }
            guard entry.pointee.d_type == DT_REG else { continue }
            // An entry is only as long as its name, so the 1024 bytes of `d_name` are never copied out.
            let start = UnsafeRawPointer(entry) + MemoryLayout<dirent>.offset(of: \.d_name)!
            let bytes = UnsafeRawBufferPointer(start: start, count: Int(entry.pointee.d_namlen))
            names.append(String(decoding: bytes, as: UTF8.self))
        }
    }
}
