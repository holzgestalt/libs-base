// What Apple's CoreGraphics overlay adds to the geometry types that
// libs-base declares (CoreFoundation/CFCGTypes.h), and so to NSPoint,
// NSSize and NSRect: zero values, initialisers from Int and Double, the
// rectangle's edges and the common operations.  CGFloat is Double here.

import Glibc

/// The C typedef's name, which Swift's importer leaves out: on macOS
/// CGFloat is a struct of Swift's own.
public typealias CGFloat = Double

extension CGPoint {
  public static var zero: CGPoint { return CGPoint(x: 0.0, y: 0.0) }

  public init(x: Int, y: Int) {
    self.init(x: CGFloat(x), y: CGFloat(y))
  }

  public func applying(_ t: CGAffineTransform) -> CGPoint {
    return CGPoint(x: t.a * x + t.c * y + t.tx, y: t.b * x + t.d * y + t.ty)
  }
}

extension CGPoint: Equatable {
  public static func == (lhs: CGPoint, rhs: CGPoint) -> Bool {
    return lhs.x == rhs.x && lhs.y == rhs.y
  }
}

extension CGSize {
  public static var zero: CGSize { return CGSize(width: 0.0, height: 0.0) }

  public init(width: Int, height: Int) {
    self.init(width: CGFloat(width), height: CGFloat(height))
  }
}

extension CGSize: Equatable {
  public static func == (lhs: CGSize, rhs: CGSize) -> Bool {
    return lhs.width == rhs.width && lhs.height == rhs.height
  }
}

extension CGVector {
  public static var zero: CGVector { return CGVector(dx: 0.0, dy: 0.0) }
}

extension CGRect {
  public static var zero: CGRect { return CGRect(origin: .zero, size: .zero) }
  public static var null: CGRect {
    return CGRect(x: CGFloat.infinity, y: CGFloat.infinity, width: 0.0, height: 0.0)
  }
  public static var infinite: CGRect {
    let half = CGFloat.greatestFiniteMagnitude / 2
    return CGRect(x: -half, y: -half, width: CGFloat.greatestFiniteMagnitude,
                  height: CGFloat.greatestFiniteMagnitude)
  }

  public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
    self.init(origin: CGPoint(x: x, y: y), size: CGSize(width: width, height: height))
  }

  public init(x: Int, y: Int, width: Int, height: Int) {
    self.init(x: CGFloat(x), y: CGFloat(y), width: CGFloat(width), height: CGFloat(height))
  }

  /// The rectangle with a positive width and height.
  public var standardized: CGRect {
    if isNull { return self }
    var result = self
    if result.size.width < 0 {
      result.origin.x += result.size.width
      result.size.width = -result.size.width
    }
    if result.size.height < 0 {
      result.origin.y += result.size.height
      result.size.height = -result.size.height
    }
    return result
  }

  public var width: CGFloat { return abs(size.width) }
  public var height: CGFloat { return abs(size.height) }
  public var minX: CGFloat { return standardized.origin.x }
  public var minY: CGFloat { return standardized.origin.y }
  public var maxX: CGFloat { let r = standardized; return r.origin.x + r.size.width }
  public var maxY: CGFloat { let r = standardized; return r.origin.y + r.size.height }
  public var midX: CGFloat { let r = standardized; return r.origin.x + r.size.width / 2 }
  public var midY: CGFloat { let r = standardized; return r.origin.y + r.size.height / 2 }
  public var isNull: Bool { return origin.x == .infinity || origin.y == .infinity }
  public var isEmpty: Bool { return isNull || size.width == 0 || size.height == 0 }
  public var isInfinite: Bool { return self == .infinite }

  public var integral: CGRect {
    if isNull { return self }
    let r = standardized
    let x = r.origin.x.rounded(.down), y = r.origin.y.rounded(.down)
    return CGRect(x: x, y: y, width: (r.maxX).rounded(.up) - x, height: (r.maxY).rounded(.up) - y)
  }

  public func insetBy(dx: CGFloat, dy: CGFloat) -> CGRect {
    if isNull { return self }
    let r = standardized
    let result = CGRect(x: r.origin.x + dx, y: r.origin.y + dy,
                        width: r.size.width - 2 * dx, height: r.size.height - 2 * dy)
    return result.size.width < 0 || result.size.height < 0 ? .null : result
  }

  public func offsetBy(dx: CGFloat, dy: CGFloat) -> CGRect {
    if isNull { return self }
    return CGRect(x: origin.x + dx, y: origin.y + dy, width: size.width, height: size.height)
  }

  public func union(_ other: CGRect) -> CGRect {
    if isNull { return other }
    if other.isNull { return self }
    let x = Swift.min(minX, other.minX), y = Swift.min(minY, other.minY)
    return CGRect(x: x, y: y, width: Swift.max(maxX, other.maxX) - x,
                  height: Swift.max(maxY, other.maxY) - y)
  }

  public func intersection(_ other: CGRect) -> CGRect {
    if isNull || other.isNull { return .null }
    let x = Swift.max(minX, other.minX), y = Swift.max(minY, other.minY)
    let right = Swift.min(maxX, other.maxX), top = Swift.min(maxY, other.maxY)
    if right < x || top < y { return .null }
    return CGRect(x: x, y: y, width: right - x, height: top - y)
  }

  public func intersects(_ other: CGRect) -> Bool {
    return !intersection(other).isEmpty
  }

  public func contains(_ point: CGPoint) -> Bool {
    return !isNull && point.x >= minX && point.x < maxX && point.y >= minY && point.y < maxY
  }

  public func contains(_ other: CGRect) -> Bool {
    return union(other) == self
  }

  public func applying(_ t: CGAffineTransform) -> CGRect {
    if isNull { return self }
    let corners = [CGPoint(x: minX, y: minY), CGPoint(x: maxX, y: minY),
                   CGPoint(x: minX, y: maxY), CGPoint(x: maxX, y: maxY)].map { $0.applying(t) }
    let xs = corners.map { $0.x }, ys = corners.map { $0.y }
    let x = xs.min()!, y = ys.min()!
    return CGRect(x: x, y: y, width: xs.max()! - x, height: ys.max()! - y)
  }
}

extension CGRect: Equatable {
  public static func == (lhs: CGRect, rhs: CGRect) -> Bool {
    if lhs.isNull || rhs.isNull { return lhs.isNull && rhs.isNull }
    let l = lhs.standardized, r = rhs.standardized
    return l.origin == r.origin && l.size == r.size
  }
}

extension CGAffineTransform {
  public static var identity: CGAffineTransform {
    return CGAffineTransform(a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0)
  }

  public init(translationX tx: CGFloat, y ty: CGFloat) {
    self.init(a: 1, b: 0, c: 0, d: 1, tx: tx, ty: ty)
  }

  public init(scaleX sx: CGFloat, y sy: CGFloat) {
    self.init(a: sx, b: 0, c: 0, d: sy, tx: 0, ty: 0)
  }

  public init(rotationAngle angle: CGFloat) {
    let c = cos(angle), s = sin(angle)
    self.init(a: c, b: s, c: -s, d: c, tx: 0, ty: 0)
  }

  public var isIdentity: Bool { return self == .identity }

  /// This transform followed by t.
  public func concatenating(_ t: CGAffineTransform) -> CGAffineTransform {
    return CGAffineTransform(a: a * t.a + b * t.c, b: a * t.b + b * t.d,
                             c: c * t.a + d * t.c, d: c * t.b + d * t.d,
                             tx: tx * t.a + ty * t.c + t.tx, ty: tx * t.b + ty * t.d + t.ty)
  }

  public func translatedBy(x: CGFloat, y: CGFloat) -> CGAffineTransform {
    return CGAffineTransform(translationX: x, y: y).concatenating(self)
  }

  public func scaledBy(x: CGFloat, y: CGFloat) -> CGAffineTransform {
    return CGAffineTransform(scaleX: x, y: y).concatenating(self)
  }

  public func rotated(by angle: CGFloat) -> CGAffineTransform {
    return CGAffineTransform(rotationAngle: angle).concatenating(self)
  }

  public func inverted() -> CGAffineTransform {
    let determinant = a * d - b * c
    if determinant == 0 { return self }
    return CGAffineTransform(a: d / determinant, b: -b / determinant,
                             c: -c / determinant, d: a / determinant,
                             tx: (c * ty - d * tx) / determinant,
                             ty: (b * tx - a * ty) / determinant)
  }
}

extension CGAffineTransform: Equatable {
  public static func == (lhs: CGAffineTransform, rhs: CGAffineTransform) -> Bool {
    return lhs.a == rhs.a && lhs.b == rhs.b && lhs.c == rhs.c && lhs.d == rhs.d
      && lhs.tx == rhs.tx && lhs.ty == rhs.ty
  }
}
