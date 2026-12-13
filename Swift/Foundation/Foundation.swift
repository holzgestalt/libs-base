// The Swift overlay of GNUstep's Foundation: `import Foundation` in Swift
// gives GNUstep's classes as Apple's Foundation shows them, and Apple's
// value types from swift-foundation's FoundationEssentials.
//
// FoundationEssentials also has Swift classes of its own on Linux
// (FileManager, ProcessInfo, NotificationCenter) where macOS has the
// Objective-C ones, which GNUstep has.  So only the types macOS has from
// Swift are exported, by name.

@_exported import ObjectiveC
import FoundationEssentials
@_exported import Foundation // GNUstep's Objective-C Foundation

// The value types GNUstep's classes bridge to (Foundation.apinotes): the
// compiler looks them up by name in this module.
public typealias Data = FoundationEssentials.Data
public typealias Date = FoundationEssentials.Date
public typealias URL = FoundationEssentials.URL
public typealias UUID = FoundationEssentials.UUID

// Use the Cocoa Swift spelling for the object delivered by Objective-C callbacks.
public typealias Notification = NSNotification

@_exported import struct FoundationEssentials.AttributeContainer
@_exported import struct FoundationEssentials.AttributedString
@_exported import struct FoundationEssentials.AttributedSubstring
@_exported import struct FoundationEssentials.Calendar
@_exported import struct FoundationEssentials.CocoaError
@_exported import struct FoundationEssentials.ComparableComparator
@_exported import struct FoundationEssentials.DateComponents
@_exported import struct FoundationEssentials.DateInterval
@_exported import struct FoundationEssentials.Decimal
@_exported import struct FoundationEssentials.IndexPath
@_exported import struct FoundationEssentials.Locale
@_exported import struct FoundationEssentials.OperatingSystemVersion
@_exported import struct FoundationEssentials.POSIXError
@_exported import struct FoundationEssentials.TimeZone
@_exported import struct FoundationEssentials.URLComponents
@_exported import struct FoundationEssentials.URLQueryItem

@_exported import protocol FoundationEssentials.AttributeScope
@_exported import protocol FoundationEssentials.AttributedStringKey
@_exported import protocol FoundationEssentials.AttributedStringProtocol
@_exported import protocol FoundationEssentials.ContiguousBytes
@_exported import protocol FoundationEssentials.DataProtocol
@_exported import protocol FoundationEssentials.DecodableWithConfiguration
@_exported import protocol FoundationEssentials.EncodableWithConfiguration
@_exported import protocol FoundationEssentials.FormatStyle
@_exported import protocol FoundationEssentials.LocalizedError
@_exported import protocol FoundationEssentials.MutableDataProtocol
@_exported import protocol FoundationEssentials.ParseableFormatStyle
@_exported import protocol FoundationEssentials.ParseStrategy
@_exported import protocol FoundationEssentials.SortComparator

@_exported import enum FoundationEssentials.AttributeScopes
@_exported import enum FoundationEssentials.AttributeDynamicLookup
@_exported import enum FoundationEssentials.ComparisonResult
@_exported import enum FoundationEssentials.SortOrder

@_exported import class FoundationEssentials.JSONDecoder
@_exported import class FoundationEssentials.JSONEncoder
@_exported import class FoundationEssentials.PropertyListDecoder
@_exported import class FoundationEssentials.PropertyListEncoder

@_exported import typealias FoundationEssentials.TimeInterval
