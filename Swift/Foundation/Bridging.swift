// Bridging between Swift's standard library types and GNUstep's classes, as
// Apple's Foundation does it: Foundation.apinotes bridges NSString to String
// (SwiftBridge), so Swift passes a String where a method takes an NSString;
// these conformances make the conversions.
//
// Apple's Foundation wraps a Swift array in an NSArray subclass without
// copying.  GNUstep has no such classes, so the collections are copied.

@_spi(Foundation) import Swift

// MARK: String

extension String: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSString

  @_semantics("convertToObjectiveC")
  public func _bridgeToObjectiveC() -> NSString {
    // The standard library makes a GNUstep NSString, or returns the object
    // the string came from.
    return unsafeBitCast(_bridgeToObjectiveCImpl(), to: NSString.self)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSString, result: inout String?) {
    result = String(_cocoaString: source)
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSString, result: inout String?
  ) -> Bool {
    result = String(_cocoaString: source)
    return true
  }

  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSString?) -> String {
    guard let source = source else { return "" }
    return String(_cocoaString: source)
  }
}

extension Substring: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSString

  public func _bridgeToObjectiveC() -> NSString {
    return String(self)._bridgeToObjectiveC()
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSString, result: inout Substring?) {
    result = Substring(String(_cocoaString: source))
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSString, result: inout Substring?
  ) -> Bool {
    result = Substring(String(_cocoaString: source))
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSString?) -> Substring {
    return Substring(String._unconditionallyBridgeFromObjectiveC(source))
  }
}

// MARK: Collections

extension Array: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSArray

  public func _bridgeToObjectiveC() -> NSArray {
    let objects = map { _bridgeAnythingToObjectiveC($0) }
    return objects.withUnsafeBufferPointer { buffer in
      guard let base = buffer.baseAddress else { return NSArray() }
      return NSArray(objects: base, count: buffer.count)
    }
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSArray, result: inout Array?) {
    var elements: [Element] = []
    elements.reserveCapacity(Int(source.count))
    for index in 0..<source.count {
      elements.append(Swift._forceBridgeFromObjectiveC(source.object(at: index) as AnyObject,
                                                        Element.self))
    }
    result = elements
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSArray, result: inout Array?
  ) -> Bool {
    var elements: [Element] = []
    elements.reserveCapacity(Int(source.count))
    for index in 0..<source.count {
      guard let element = Swift._conditionallyBridgeFromObjectiveC(
        source.object(at: index) as AnyObject, Element.self)
      else {
        result = nil
        return false
      }
      elements.append(element)
    }
    result = elements
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSArray?) -> Array {
    guard let source = source else { return [] }
    var result: Array?
    _forceBridgeFromObjectiveC(source, result: &result)
    return result!
  }
}

extension Dictionary: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSDictionary

  public func _bridgeToObjectiveC() -> NSDictionary {
    let keys = self.keys.map { _bridgeAnythingToObjectiveC($0) as! NSCopying }
    let values = self.values.map { _bridgeAnythingToObjectiveC($0) }
    return keys.withUnsafeBufferPointer { keyBuffer in
      values.withUnsafeBufferPointer { valueBuffer in
        guard let keyBase = keyBuffer.baseAddress, let valueBase = valueBuffer.baseAddress
        else { return NSDictionary() }
        return NSDictionary(objects: valueBase, forKeys: keyBase, count: keyBuffer.count)
      }
    }
  }

  private static func _bridge(_ source: NSDictionary, force: Bool) -> Dictionary? {
    var result: [Key: Value] = [:]
    result.reserveCapacity(Int(source.count))
    for key in source.allKeys {
      let objectKey = key as AnyObject
      let objectValue = source.object(forKey: objectKey)! as AnyObject
      if force {
        result[Swift._forceBridgeFromObjectiveC(objectKey, Key.self)] =
          Swift._forceBridgeFromObjectiveC(objectValue, Value.self)
      } else {
        guard let key = Swift._conditionallyBridgeFromObjectiveC(objectKey, Key.self),
              let value = Swift._conditionallyBridgeFromObjectiveC(objectValue, Value.self)
        else { return nil }
        result[key] = value
      }
    }
    return result
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSDictionary, result: inout Dictionary?) {
    result = _bridge(source, force: true)
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSDictionary, result: inout Dictionary?
  ) -> Bool {
    result = _bridge(source, force: false)
    return result != nil
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSDictionary?) -> Dictionary {
    guard let source = source else { return [:] }
    return _bridge(source, force: true)!
  }
}

extension Set: _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSSet

  public func _bridgeToObjectiveC() -> NSSet {
    let objects = map { _bridgeAnythingToObjectiveC($0) }
    return objects.withUnsafeBufferPointer { buffer in
      guard let base = buffer.baseAddress else { return NSSet() }
      return NSSet(objects: base, count: buffer.count)
    }
  }

  private static func _bridge(_ source: NSSet, force: Bool) -> Set? {
    var result = Set<Element>(minimumCapacity: Int(source.count))
    for element in source.allObjects {
      let object = element as AnyObject
      if force {
        result.insert(Swift._forceBridgeFromObjectiveC(object, Element.self))
      } else {
        guard let element = Swift._conditionallyBridgeFromObjectiveC(object, Element.self)
        else { return nil }
        result.insert(element)
      }
    }
    return result
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSSet, result: inout Set?) {
    result = _bridge(source, force: true)
  }

  @discardableResult
  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSSet, result: inout Set?
  ) -> Bool {
    result = _bridge(source, force: false)
    return result != nil
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSSet?) -> Set {
    guard let source = source else { return [] }
    return _bridge(source, force: true)!
  }
}

// AnyHashable, the key of a dictionary and the element of a set from
// Objective-C, as NSObject. The compiler also takes the C type of
// [AnyHashable: Any] and Set<AnyHashable> in a method's signature from
// this: without it, it crashes. An NSString key comes back as a String.
extension AnyHashable: _ObjectiveCBridgeable {
  public func _bridgeToObjectiveC() -> NSObject {
    return _bridgeAnythingToObjectiveC(base) as! NSObject
  }

  private static func _bridge(_ source: NSObject) -> AnyHashable {
    if let string = source as? NSString {
      return AnyHashable(String._unconditionallyBridgeFromObjectiveC(string))
    }
    return AnyHashable(source)
  }

  public static func _forceBridgeFromObjectiveC(_ source: NSObject, result: inout AnyHashable?) {
    result = _bridge(source)
  }

  public static func _conditionallyBridgeFromObjectiveC(
    _ source: NSObject, result: inout AnyHashable?
  ) -> Bool {
    result = _bridge(source)
    return true
  }

  public static func _unconditionallyBridgeFromObjectiveC(_ source: NSObject?) -> AnyHashable {
    return _bridge(source!)
  }
}
