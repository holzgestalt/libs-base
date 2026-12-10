// What Apple's overlay adds to the Objective-C collections: the variadic
// initialisers, which Swift can't import, and for-in over their elements.

// They pass the elements as C arrays: a convenience initialiser that
// calls one taking a bridged Swift Array or Dictionary crashes the GNUstep
// Swift compiler's code generation.

/// elements as Objective-C objects, in memory the caller deallocates.
private func _objectBuffer(_ elements: [Any]) -> UnsafeMutablePointer<AnyObject> {
  let buffer = UnsafeMutablePointer<AnyObject>.allocate(capacity: Swift.max(elements.count, 1))
  buffer.initialize(from: elements.map { _bridgeAnythingToObjectiveC($0) }, count: elements.count)
  return buffer
}

private func _release(_ buffer: UnsafeMutablePointer<AnyObject>, _ count: Int) {
  buffer.deinitialize(count: count)
  buffer.deallocate()
}

extension NSArray {
  public convenience init(objects elements: Any...) {
    let buffer = _objectBuffer(elements)
    defer { _release(buffer, elements.count) }
    self.init(objects: buffer, count: elements.count)
  }
}

extension NSSet {
  public convenience init(objects elements: Any...) {
    let buffer = _objectBuffer(elements)
    defer { _release(buffer, elements.count) }
    self.init(objects: buffer, count: elements.count)
  }
}

extension NSOrderedSet {
  public convenience init(objects elements: Any...) {
    let buffer = _objectBuffer(elements)
    defer { _release(buffer, elements.count) }
    self.init(objects: UnsafeRawPointer(buffer).assumingMemoryBound(to: AnyObject?.self),
              count: elements.count)
  }
}

extension NSDictionary {
  public convenience init(dictionaryLiteral elements: (Any, Any)...) {
    let keys = _objectBuffer(elements.map { $0.0 })
    let values = _objectBuffer(elements.map { $0.1 })
    defer {
      _release(keys, elements.count)
      _release(values, elements.count)
    }
    self.init(objects: values, forKeys: UnsafeRawPointer(keys).assumingMemoryBound(to: NSCopying.self),
              count: elements.count)
  }
}

/// The elements of an NSArray, NSSet or NSDictionary's keys, in order.
public struct NSFastEnumerationIterator: IteratorProtocol {
  private let objects: NSArray
  private var index = 0

  init(_ objects: NSArray) {
    self.objects = objects
  }

  public mutating func next() -> Any? {
    guard index < objects.count else { return nil }
    defer { index += 1 }
    return objects.object(at: index)
  }
}

extension NSArray: Sequence {
  public func makeIterator() -> NSFastEnumerationIterator {
    return NSFastEnumerationIterator(self)
  }
}

extension NSSet: Sequence {
  public func makeIterator() -> NSFastEnumerationIterator {
    return NSFastEnumerationIterator(allObjects as NSArray)
  }
}

extension NSOrderedSet: Sequence {
  public func makeIterator() -> NSFastEnumerationIterator {
    return NSFastEnumerationIterator(array as NSArray)
  }
}

extension NSDictionary: Sequence {
  public struct Iterator: IteratorProtocol {
    private let dictionary: NSDictionary
    private var keys: NSFastEnumerationIterator

    init(_ dictionary: NSDictionary) {
      self.dictionary = dictionary
      keys = NSFastEnumerationIterator(dictionary.allKeys as NSArray)
    }

    public mutating func next() -> (key: Any, value: Any)? {
      guard let key = keys.next() else { return nil }
      return (key: key, value: dictionary.object(forKey: key)!)
    }
  }

  public func makeIterator() -> Iterator {
    return Iterator(self)
  }
}
