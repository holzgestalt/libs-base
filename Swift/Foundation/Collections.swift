// What Apple's overlay adds to the Objective-C collections: the variadic
// initialisers, which Swift can't import, and for-in over their elements.

extension NSArray {
  public convenience init(objects elements: Any...) {
    self.init(array: elements)
  }
}

extension NSSet {
  public convenience init(objects elements: Any...) {
    self.init(array: elements)
  }
}

extension NSOrderedSet {
  public convenience init(objects elements: Any...) {
    self.init(array: elements)
  }
}

extension NSDictionary {
  public convenience init(dictionaryLiteral elements: (Any, Any)...) {
    var dictionary = [AnyHashable: Any]()
    for (key, value) in elements {
      dictionary[key as! AnyHashable] = value
    }
    self.init(dictionary: dictionary)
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
