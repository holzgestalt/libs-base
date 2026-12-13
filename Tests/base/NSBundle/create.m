#import <Foundation/NSAutoreleasePool.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSPathUtilities.h>
#import <Foundation/NSProcessInfo.h>
#import "ObjectTesting.h"

static void
testDuplicateIdentifier(void)
{
  NSFileManager *manager = [NSFileManager defaultManager];
  NSString *identifier = [[NSProcessInfo processInfo] globallyUniqueString];
  NSString *root = [NSTemporaryDirectory()
    stringByAppendingPathComponent: identifier];
  NSDictionary *info = [NSDictionary dictionaryWithObject: identifier
    forKey: @"CFBundleIdentifier"];
  NSString *first = [root stringByAppendingPathComponent: @"First.bundle"];
  NSString *second = [root stringByAppendingPathComponent: @"Second.bundle"];
  NSArray *paths = [NSArray arrayWithObjects: first, second, nil];
  NSString *path;
  NSBundle *bundle;
  BOOL created = YES;

  for (path in paths)
    {
      NSString *resources = [path stringByAppendingPathComponent: @"Resources"];

      if (![manager createDirectoryAtPath: resources
               withIntermediateDirectories: YES attributes: nil error: NULL]
        || ![info writeToFile: [resources
          stringByAppendingPathComponent: @"Info-gnustep.plist"] atomically: YES])
        {
          created = NO;
          break;
        }
    }
  PASS(created, "created two bundle directories with the same identifier");
  if (created)
    {
      bundle = [NSBundle bundleWithPath: first];
      PASS(bundle != nil && [NSBundle bundleWithPath: second] == bundle,
        "bundle creation reuses the bundle registered for an identifier");
      PASS(bundle != nil && [NSBundle bundleWithIdentifier: identifier] == bundle,
        "discarding the duplicate preserves lookup by identifier");
      PASS(bundle != nil && [NSBundle bundleWithPath: second] == bundle,
        "reopening the duplicate path still returns the registered bundle");
    }
  [manager removeItemAtPath: root error: NULL];
}

int main()
{
  NSAutoreleasePool   *arp = [NSAutoreleasePool new];
  NSString *path;
  NSBundle *bundle;
  
  path = [[[[NSFileManager defaultManager] currentDirectoryPath] 
    stringByStandardizingPath] stringByAppendingPathComponent: @"Resources"];
  
  PASS([NSBundle mainBundle] != nil, 
    "+mainBundle returns non-nil if the tool has no bundle");
  
  bundle = [NSBundle bundleWithPath: path];

  TEST_FOR_CLASS(@"NSBundle", bundle, "+bundleWithPath returns a bundle");
  
  TEST_STRING([bundle bundlePath],"a bundle has a path");
  
  PASS([path isEqual:[bundle bundlePath]] &&
       [[bundle bundlePath] isEqual: path],
       "bundlePath returns the correct path");
  
  TEST_FOR_CLASS(@"NSDictionary",[bundle infoDictionary],
                 "a bundle has an infoDictionary");
  
  PASS([NSBundle bundleWithPath:
	 [path stringByAppendingPathComponent: @"nonexistent"]] == nil,
       "+bundleWithPath returns nil for a non-existing path"); 
  
  {
    NSArray *arr = [NSBundle allBundles];
    PASS(arr != nil && [arr isKindOfClass: [NSArray class]] && [arr count] != 0,
         "+allBundles returns an array");
  }
  testDuplicateIdentifier();
  [arp release]; arp = nil;
  return 0;
}
