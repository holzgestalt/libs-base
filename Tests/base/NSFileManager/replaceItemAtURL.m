#import "Testing.h"
#import <Foundation/Foundation.h>

#ifndef _WIN32
static NSData *contents(NSString *text)
{
  return [text dataUsingEncoding: NSUTF8StringEncoding];
}
#endif

int main(void)
{
  START_SET("NSFileManager replaceItemAtURL")
#ifdef _WIN32
  SKIP("replacement requires POSIX rename support")
#else
  NSFileManager *manager = [NSFileManager defaultManager];
  NSString *root = [NSTemporaryDirectory() stringByAppendingPathComponent:
    [[NSUUID UUID] UUIDString]];
  NSString *original = [root stringByAppendingPathComponent: @"original"];
  NSString *replacement = [root stringByAppendingPathComponent: @"temporary"];
  NSString *backup = [root stringByAppendingPathComponent: @"backup"];
  NSURL *originalURL = [NSURL fileURLWithPath: original];
  NSURL *replacementURL = [NSURL fileURLWithPath: replacement];
  NSDictionary *privateMode = @{NSFilePosixPermissions: @0600};
  NSDictionary *publicMode = @{NSFilePosixPermissions: @0644};
  NSURL *result = nil;
  NSError *error = nil;

  PASS([manager createDirectoryAtPath: root withIntermediateDirectories: NO
    attributes: nil error: &error], "created the replacement test directory")
  PASS([manager createFileAtPath: original contents: contents(@"old")
    attributes: privateMode], "created the original file")
  PASS([manager createFileAtPath: replacement contents: contents(@"new")
    attributes: publicMode], "created the replacement file")
  PASS([manager replaceItemAtURL: originalURL withItemAtURL: replacementURL
    backupItemName: nil options: 0 resultingItemURL: NULL error: &error],
    "replacement succeeds without a backup or result pointer")
  PASS_EQUAL([manager contentsAtPath: original], contents(@"new"),
    "the destination holds the new file contents")
  PASS(![manager fileExistsAtPath: replacement], "replacement consumes the temporary file")
  PASS([[[manager attributesOfItemAtPath: original error: NULL]
    objectForKey: NSFilePosixPermissions] unsignedIntValue] == 0600,
    "the default option preserves the original permissions")

  result = originalURL;
  error = nil;
  PASS(![manager replaceItemAtURL: originalURL withItemAtURL: replacementURL
    backupItemName: nil options: 0 resultingItemURL: &result error: &error]
    && result == nil && error != nil, "a missing replacement reports an error")
  PASS_EQUAL([manager contentsAtPath: original], contents(@"new"),
    "failure leaves the original contents in place")

  PASS([manager createFileAtPath: replacement contents: contents(@"second")
    attributes: publicMode], "created a second replacement file")
  PASS(![manager replaceItemAtURL: originalURL withItemAtURL: replacementURL
    backupItemName: @"temporary" options: 0 resultingItemURL: NULL error: &error],
    "a backup name cannot refer to the replacement")
  PASS_EQUAL([manager contentsAtPath: replacement], contents(@"second"),
    "rejecting the backup name leaves the replacement in place")

  PASS([manager createFileAtPath: backup contents: contents(@"stale backup")
    attributes: nil], "created a pre-existing backup")
  PASS([manager replaceItemAtURL: originalURL withItemAtURL: replacementURL
    backupItemName: @"backup"
    options: NSFileManagerItemReplacementUsingNewMetadataOnly
      | NSFileManagerItemReplacementWithoutDeletingBackupItem
    resultingItemURL: &result error: &error], "replacement can keep a named backup")
  PASS_EQUAL([result path], original, "the result identifies the destination")
  PASS_EQUAL([manager contentsAtPath: backup], contents(@"new"),
    "the named backup contains the prior version")
  PASS([[[manager attributesOfItemAtPath: original error: NULL]
    objectForKey: NSFilePosixPermissions] unsignedIntValue] == 0644,
    "the new metadata option keeps the replacement permissions")

  PASS([manager createFileAtPath: replacement contents: contents(@"third")
    attributes: nil], "created a third replacement file")
  PASS([manager replaceItemAtURL: originalURL withItemAtURL: replacementURL
    backupItemName: @"backup" options: 0 resultingItemURL: NULL error: &error]
    && ![manager fileExistsAtPath: backup], "the default option removes the backup after success")

  PASS([manager removeItemAtURL: originalURL error: &error]
    && [manager createFileAtPath: replacement contents: contents(@"fourth")
      attributes: nil], "prepared a replacement with an absent destination")
  PASS([manager replaceItemAtURL: originalURL withItemAtURL: replacementURL
    backupItemName: nil options: 0 resultingItemURL: &result error: &error],
    "replacement can install a file at an absent destination")
  PASS_EQUAL([manager contentsAtPath: original], contents(@"fourth"),
    "the new destination contains the replacement")

#if defined(__linux__) || defined(__APPLE__)
  NSString *oldChild = [original stringByAppendingPathComponent: @"old-child"];
  NSString *newChild = [replacement stringByAppendingPathComponent: @"new-child"];

  PASS([manager removeItemAtURL: originalURL error: &error]
    && [manager createDirectoryAtPath: original withIntermediateDirectories: NO
      attributes: nil error: &error]
    && [manager createDirectoryAtPath: replacement withIntermediateDirectories: NO
      attributes: nil error: &error]
    && [manager createFileAtPath: oldChild contents: contents(@"old child") attributes: nil]
    && [manager createFileAtPath: newChild contents: contents(@"new child") attributes: nil],
    "prepared two nonempty directories for replacement")
  PASS([manager replaceItemAtURL: originalURL withItemAtURL: replacementURL
    backupItemName: nil options: 0 resultingItemURL: &result error: &error],
    "replacement exchanges nonempty directories")
  PASS(![manager fileExistsAtPath: replacement] && ![manager fileExistsAtPath: oldChild],
    "the directory replacement consumes the new item and removes the old contents")
  PASS_EQUAL([manager contentsAtPath: [original stringByAppendingPathComponent: @"new-child"]],
    contents(@"new child"), "the destination contains the replacement directory contents")
#endif

  [manager removeItemAtPath: root error: NULL];
#endif
  END_SET("NSFileManager replaceItemAtURL")
  return 0;
}
