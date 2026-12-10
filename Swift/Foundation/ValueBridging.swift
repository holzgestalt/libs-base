// Bridging between FoundationEssentials' value types and GNUstep's classes,
// as on macOS: a URL is an NSURL in Objective-C.  The values are copied.

import struct FoundationEssentials.URL
import struct FoundationEssentials.Data
import struct FoundationEssentials.Date
import struct FoundationEssentials.UUID

extension URL: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSURL

  public func _bridgeToObjectiveC() -> NSURL {
    if isFileURL {
      return NSURL(fileURLWithPath: path(percentEncoded: false),
                   isDirectory: hasDirectoryPath)
    }
    return NSURL(string: absoluteString)!
  }

  private static func _bridge(_ source: NSURL) -> URL? {
    if source.isFileURL, let path = source.path {
      let isDirectory = source.absoluteString?.hasSuffix("/") ?? false
      return URL(fileURLWithPath: path, isDirectory: isDirectory)
    }
    return URL(string: source.absoluteString ?? "")
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSURL, result: inout URL?) {
    result = _bridge(source)!
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSURL, result: inout URL?
  ) -> Bool {
    result = _bridge(source)
    return result != nil
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSURL?) -> URL {
    return _bridge(source!)!
  }
}

extension Data: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSData

  public func _bridgeToObjectiveC() -> NSData {
    return withUnsafeBytes { buffer in
      guard let base = buffer.baseAddress, buffer.count > 0 else { return NSData() }
      return NSData(bytes: base, length: buffer.count)
    }
  }

  private static func _bridge(_ source: NSData) -> Data {
    guard source.length > 0 else { return Data() }
    return Data(bytes: source.bytes, count: source.length)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSData, result: inout Data?) {
    result = _bridge(source)
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSData, result: inout Data?
  ) -> Bool {
    result = _bridge(source)
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSData?) -> Data {
    guard let source = source else { return Data() }
    return _bridge(source)
  }
}

extension Date: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSDate

  public func _bridgeToObjectiveC() -> NSDate {
    return NSDate(timeIntervalSinceReferenceDate: timeIntervalSinceReferenceDate)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSDate, result: inout Date?) {
    result = Date(timeIntervalSinceReferenceDate: source.timeIntervalSinceReferenceDate)
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSDate, result: inout Date?
  ) -> Bool {
    _forceBridgeFromObjectiveC(source, result: &result)
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSDate?) -> Date {
    var result: Date?
    _forceBridgeFromObjectiveC(source!, result: &result)
    return result!
  }
}

extension UUID: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSUUID

  public func _bridgeToObjectiveC() -> NSUUID {
    return NSUUID(uuidString: uuidString)!
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSUUID, result: inout UUID?) {
    result = UUID(uuidString: source.uuidString)!
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSUUID, result: inout UUID?
  ) -> Bool {
    result = UUID(uuidString: source.uuidString)
    return result != nil
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSUUID?) -> UUID {
    return UUID(uuidString: source!.uuidString)!
  }
}
