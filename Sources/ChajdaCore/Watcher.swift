import CoreServices
import Foundation

/// Scheduled and invalidated on the main queue. Empty changes mean a full rebuild.
public final class Watcher {
  private var stream: FSEventStreamRef?
  private let onEvents: ([String]) -> Void

  public init?(roots: [String], onEvents: @escaping ([String]) -> Void) {
    guard !roots.isEmpty else { return nil }
    // FSEvents reports physical paths (e.g. /private/var), while Foundation
    // can use an alias (/var) even after resolvingSymlinksInPath().
    let aliases = roots.compactMap { root -> (String, String)? in
      guard let ptr = realpath(root, nil) else { return nil }
      defer { free(ptr) }
      let actual = String(cString: ptr)
      return actual.utf8.elementsEqual(root.utf8) ? nil : (actual, root)
    }.sorted { $0.0.count > $1.0.count }
    self.onEvents = { events in
      guard !aliases.isEmpty else {
        onEvents(events)
        return
      }
      onEvents(
        events.map { path in
          for (physical, configured) in aliases {
            if path == physical { return configured }
            if path.hasPrefix(physical + "/") {
              return configured + path.dropFirst(physical.count)
            }
          }
          return path
        })
    }
    var context = FSEventStreamContext()
    context.info = Unmanaged.passUnretained(self).toOpaque()
    let options =
      kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagFileEvents
      | kFSEventStreamCreateFlagWatchRoot | kFSEventStreamCreateFlagNoDefer
    let callback: FSEventStreamCallback = { _, info, count, paths, flags, _ in
      guard let info else { return }
      let watcher = Unmanaged<Watcher>.fromOpaque(info).takeUnretainedValue()
      let reset =
        kFSEventStreamEventFlagMustScanSubDirs | kFSEventStreamEventFlagUserDropped
        | kFSEventStreamEventFlagKernelDropped | kFSEventStreamEventFlagRootChanged
      if (0..<count).contains(where: { flags[$0] & UInt32(reset) != 0 }) {
        watcher.onEvents([])
      } else {
        let list = Unmanaged<CFArray>.fromOpaque(paths).takeUnretainedValue() as NSArray
        watcher.onEvents(list as? [String] ?? [])
      }
    }
    guard
      let ptr = FSEventStreamCreate(
        nil, callback, &context, roots as CFArray,
        FSEventStreamEventId(kFSEventStreamEventIdSinceNow), 0.35, UInt32(options))
    else { return nil }
    FSEventStreamSetDispatchQueue(ptr, DispatchQueue.main)
    guard FSEventStreamStart(ptr) else {
      FSEventStreamInvalidate(ptr)
      FSEventStreamRelease(ptr)
      return nil
    }
    stream = ptr
  }
  deinit {
    if let stream {
      FSEventStreamStop(stream)
      FSEventStreamInvalidate(stream)
      FSEventStreamRelease(stream)
    }
  }
}
