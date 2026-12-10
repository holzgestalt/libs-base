// NSObject's Swift conformances, which Apple's ObjectiveC module declares:
// there NSObject comes from the runtime's headers, here from Foundation.

extension NSObject: Equatable, Hashable {
  /// Whether lhs.isEqual(rhs).
  public static func == (lhs: NSObject, rhs: NSObject) -> Bool {
    return lhs.isEqual(rhs)
  }

  /// Hashes the object's hash.  Subclasses override hash, not this.
  public func hash(into hasher: inout Hasher) {
    hasher.combine(hash)
  }
}

extension NSObject: CVarArg {
  public var _cVarArgEncoding: [Int] {
    return _encodeBitsAsWords(Unmanaged.passUnretained(self).toOpaque())
  }
}
