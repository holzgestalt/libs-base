// The ObjectiveC Swift module for GNUstep's runtime (libobjc2), as Apple's
// SDK has one for its runtime: the Swift types the compiler gives
// Objective-C's BOOL, SEL and NSZone, and autoreleasepool.  NSObject comes
// from GNUstep's Foundation.

@_implementationOnly import _ObjectiveCRuntime

/// Objective-C's BOOL, which is an unsigned char in GNUstep.  Imported
/// methods take and return Bool; this is the type of BOOL elsewhere, as in
/// pointers.
@frozen
public struct ObjCBool: ExpressibleByBooleanLiteral, Sendable {
  @usableFromInline
  internal var _value: UInt8

  @_transparent
  public init(_ value: Bool) {
    self._value = value ? 1 : 0
  }

  @_transparent
  public init(booleanLiteral value: Bool) {
    self.init(value)
  }

  /// The value as a Bool.
  @_transparent
  public var boolValue: Bool {
    return _value != 0
  }
}

extension ObjCBool: CustomReflectable {
  public var customMirror: Mirror {
    return Mirror(reflecting: boolValue)
  }
}

extension ObjCBool: CustomStringConvertible {
  public var description: String {
    return boolValue.description
  }
}

// The compiler converts between Bool and ObjCBool with these.
@_transparent
public // COMPILER_INTRINSIC
func _convertBoolToObjCBool(_ x: Bool) -> ObjCBool {
  return ObjCBool(x)
}

@_transparent
public // COMPILER_INTRINSIC
func _convertObjCBoolToBool(_ x: ObjCBool) -> Bool {
  return x.boolValue
}

/// An Objective-C selector: Objective-C's SEL.
@frozen
public struct Selector: ExpressibleByStringLiteral, @unchecked Sendable {
  @usableFromInline
  internal var ptr: OpaquePointer

  /// The selector with this name, registered with the runtime.
  public init(_ name: String) {
    ptr = sel_registerName(name)
  }

  public init(stringLiteral value: String) {
    self.init(value)
  }
}

extension Selector: Equatable, Hashable {
  public static func == (lhs: Selector, rhs: Selector) -> Bool {
    return sel_isEqual(lhs.ptr, rhs.ptr)
  }

  public func hash(into hasher: inout Hasher) {
    hasher.combine(String(describing: self))
  }
}

extension Selector: CustomStringConvertible {
  /// The selector's name.
  public var description: String {
    guard let name = sel_getName(ptr) else { return "" }
    return String(cString: name)
  }
}

extension String {
  /// The selector's name.
  public init(_sel: Selector) {
    self = _sel.description
  }
}

/// Objective-C's NSZone, which Swift sees only as a pointer.
@frozen
public struct NSZone {
  public var pointer: OpaquePointer
}

/// Runs body in an autorelease pool, as Apple's ObjectiveC module does.
public func autoreleasepool<Result>(invoking body: () throws -> Result) rethrows -> Result {
  let pool = objc_autoreleasePoolPush()
  defer { objc_autoreleasePoolPop(pool) }
  return try body()
}
