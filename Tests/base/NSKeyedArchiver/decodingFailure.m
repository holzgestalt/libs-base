#import "Testing.h"
#import <Foundation/Foundation.h>

static NSString *const TestErrorDomain = @"NSCoderDecodingFailureTest";

@interface FailingObject : NSObject <NSSecureCoding>
@end

@implementation FailingObject
+ (BOOL) supportsSecureCoding
{
  return YES;
}

- (void) encodeWithCoder: (NSCoder*)coder
{
}

- (id) initWithCoder: (NSCoder*)coder
{
  [coder failWithError: [NSError errorWithDomain: TestErrorDomain
    code: 1 userInfo: nil]];
  RELEASE(self);
  return nil;
}
@end

int main(void)
{
  START_SET("NSCoder decoding failures")

  NSError *first = [NSError errorWithDomain: TestErrorDomain
    code: 1 userInfo: nil];
  NSError *second = [NSError errorWithDomain: TestErrorDomain
    code: 2 userInfo: nil];
  NSError *failure = nil;
  NSKeyedArchiver *writer = AUTORELEASE([[NSKeyedArchiver alloc]
    initRequiringSecureCoding: YES]);
  [writer encodeObject: @"text" forKey: @"object"];
  [writer encodeInt: 42 forKey: @"number"];
  [writer finishEncoding];

  NSKeyedUnarchiver *reader = AUTORELEASE([[NSKeyedUnarchiver alloc]
    initForReadingFromData: [writer encodedData] error: &failure]);
  NSCoder *coder = reader;
  PASS(coder != nil && coder.error == nil && failure == nil,
    "a fresh NSCoder has no error");
  PASS(coder.decodingFailurePolicy == NSDecodingFailurePolicySetErrorAndReturn,
    "the error-returning initializer selects the error-return policy");

  [coder failWithError: first];
  [coder failWithError: second];
  PASS([coder.error isEqual: first], "the first decoding error is preserved");
  PASS([coder decodeIntForKey: @"number"] == 0
    && [coder decodeObjectForKey: @"object"] == nil,
    "further decodes return zero or nil while an error is pending");
  PASS([coder decodeTopLevelObjectOfClass: [NSString class]
    forKey: @"object" error: &failure] == nil && [failure isEqual: first]
    && coder.error == nil, "a top-level decode consumes the recorded error");
  PASS([[coder decodeTopLevelObjectOfClass: [NSString class]
    forKey: @"object" error: &failure] isEqual: @"text"] && failure == nil,
    "decoding can resume after the error is consumed");

  PASS([coder decodeIntForKey: @"object"] == 0
    && [coder.error code] == NSCoderReadCorruptError,
    "an incompatible value records a decoding error");

  reader = AUTORELEASE([[NSKeyedUnarchiver alloc]
    initForReadingWithData: [writer encodedData]]);
  coder = reader;
  PASS_EXCEPTION([coder failWithError: first],
    NSInvalidUnarchiveOperationException, "legacy decoders still raise");
  PASS(coder.error == nil, "the exception policy leaves error nil");

  NSData *data = [NSKeyedArchiver archivedDataWithRootObject:
    AUTORELEASE([FailingObject new]) requiringSecureCoding: YES error: &failure];
  id object = [NSKeyedUnarchiver unarchivedObjectOfClass: [FailingObject class]
    fromData: data error: &failure];
  PASS(object == nil && [failure isEqual: first],
    "root decoding returns the error reported by the object's initializer");

  END_SET("NSCoder decoding failures")
  return 0;
}
