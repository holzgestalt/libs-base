// Bridging between Swift's numbers and NSNumber, as on macOS: an [Int] is
// an NSArray of NSNumbers in Objective-C.

extension Int: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Int?) {
    result = source.intValue
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout Int?
  ) -> Bool {
    result = source.intValue
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Int {
    return source?.intValue ?? 0
  }
}

extension Int8: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Int8?) {
    result = source.int8Value
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout Int8?
  ) -> Bool {
    result = source.int8Value
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Int8 {
    return source?.int8Value ?? 0
  }
}

extension Int16: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Int16?) {
    result = source.int16Value
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout Int16?
  ) -> Bool {
    result = source.int16Value
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Int16 {
    return source?.int16Value ?? 0
  }
}

extension Int32: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Int32?) {
    result = source.int32Value
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout Int32?
  ) -> Bool {
    result = source.int32Value
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Int32 {
    return source?.int32Value ?? 0
  }
}

extension Int64: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Int64?) {
    result = source.int64Value
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout Int64?
  ) -> Bool {
    result = source.int64Value
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Int64 {
    return source?.int64Value ?? 0
  }
}

extension UInt: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt?) {
    result = source.uintValue
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout UInt?
  ) -> Bool {
    result = source.uintValue
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> UInt {
    return source?.uintValue ?? 0
  }
}

extension UInt8: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt8?) {
    result = source.uint8Value
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout UInt8?
  ) -> Bool {
    result = source.uint8Value
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> UInt8 {
    return source?.uint8Value ?? 0
  }
}

extension UInt16: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt16?) {
    result = source.uint16Value
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout UInt16?
  ) -> Bool {
    result = source.uint16Value
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> UInt16 {
    return source?.uint16Value ?? 0
  }
}

extension UInt32: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt32?) {
    result = source.uint32Value
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout UInt32?
  ) -> Bool {
    result = source.uint32Value
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> UInt32 {
    return source?.uint32Value ?? 0
  }
}

extension UInt64: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout UInt64?) {
    result = source.uint64Value
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout UInt64?
  ) -> Bool {
    result = source.uint64Value
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> UInt64 {
    return source?.uint64Value ?? 0
  }
}

extension Float: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Float?) {
    result = source.floatValue
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout Float?
  ) -> Bool {
    result = source.floatValue
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Float {
    return source?.floatValue ?? 0
  }
}

extension Double: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Double?) {
    result = source.doubleValue
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout Double?
  ) -> Bool {
    result = source.doubleValue
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Double {
    return source?.doubleValue ?? 0
  }
}

extension Bool: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSNumber

  public func _bridgeToObjectiveC() -> NSNumber {
    return NSNumber(value: self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSNumber, result: inout Bool?) {
    result = source.boolValue
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSNumber, result: inout Bool?
  ) -> Bool {
    result = source.boolValue
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSNumber?) -> Bool {
    return source?.boolValue ?? false
  }
}
