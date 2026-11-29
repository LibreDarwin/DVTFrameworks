//  DVTSystemPrerequisites.m
//  DVTSystemPrerequisites
//
//  Copyright (C) 2026, LibreDarwin
//  All rights reserved.

#import "DVTSystemPrerequisites.h"
#import <PackageKit/PackageKit.h>

@interface DVTFirstLaunchPackage ()
@property (nonatomic, copy) NSString *path;
@property (nonatomic, strong) PKPackage *pkPackage;
@end

@interface DVTFirstLaunchPackageInstaller ()
@property (nonatomic, copy) NSArray *packageDirectories;
@property (nonatomic, copy) NSArray *packagesInDirectory;
@property (nonatomic, strong) PKInstallClient *activeInstallClient;
@property (nonatomic, strong) NSMutableDictionary *bundleVersionOverrides;
@property (nonatomic, strong) NSMutableDictionary *knownPathsInstalledByPackageIdentifier;
@end

@implementation DVTCacheCleaner
@end

@implementation DVTCoreDeviceDDIInstaller
@end

@implementation DVTFirstLaunchPackage

- (instancetype)initWithPath:(NSString *)path
{
    self = [super init];
    if (self != nil) {
        _path = [path copy];
        _pkPackage = [PKPackage packageWithPath:path];
    }
    return self;
}

- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@: %@>", NSStringFromClass([self class]), self.path];
}

@end

@implementation DVTFirstLaunchPackageInstaller

+ (void)initialize
{
}

- (instancetype)initWithPackagesDirectory:(NSString *)directory error:(NSError **)error
{
    return [self initWithPackageDirectories:@[ directory ] error:error];
}

- (instancetype)initWithPackagesDirectory_revlock:(NSString *)directory_revlock error:(NSError **)error
{
    return [self initWithPackageDirectories:@[ directory_revlock ] error:error];
}

- (instancetype)initWithPackageDirectories:(NSArray *)directories error:(NSError **)error
{
    self = [super init];
    if (self == nil) {
        return nil;
    }

    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSMutableArray *packages = [NSMutableArray array];
    for (NSString *directory in directories) {
        BOOL isDirectory = NO;
        if (![fileManager fileExistsAtPath:directory isDirectory:&isDirectory] || !isDirectory) {
            if (error != NULL) {
                *error = [NSError errorWithDomain:PKInstallErrorDomain
                                            code:1
                                        userInfo:@{ NSFilePathErrorKey : directory }];
            }
            return nil;
        }

        NSArray *names = [fileManager contentsOfDirectoryAtPath:directory error:error];
        if (names == nil) {
            return nil;
        }
        for (NSString *name in names) {
            if ([[name pathExtension] caseInsensitiveCompare:@"pkg"] != NSOrderedSame) {
                continue;
            }
            DVTFirstLaunchPackage *package = [[DVTFirstLaunchPackage alloc] initWithPath:[directory stringByAppendingPathComponent:name]];
            if (package.pkPackage != nil) {
                [packages addObject:package];
            }
        }
    }

    _packageDirectories = [directories copy];
    _packagesInDirectory = [packages copy];
    _bundleVersionOverrides = [NSMutableDictionary dictionary];
    _knownPathsInstalledByPackageIdentifier = [NSMutableDictionary dictionary];
    return self;
}

- (NSArray *)packagesToInstall
{
    NSMutableArray *packages = [NSMutableArray array];
    for (DVTFirstLaunchPackage *package in self.packagesInDirectory) {
        if ([self shouldInstallPackage:package]) {
            [packages addObject:package];
        }
    }
    return packages;
}

- (id)onDiskVersionForBundlePath:(NSString *)path
{
    NSDictionary *override = self.bundleVersionOverrides[path];
    if (override != nil) {
        return [PKBundleComponentVersion bundleComponentVersionWithPackageAttributes:override];
    }
    return [PKBundleComponentVersion bundleComponentVersionWithOnDiskBundle:[NSBundle bundleWithPath:path]];
}

- (BOOL)_packageHasNewerVersionThanOnDiskContent:(id)content
{
    if (![content isKindOfClass:[DVTFirstLaunchPackage class]]) {
        return NO;
    }
    DVTFirstLaunchPackage *package = content;
    PKBundleComponentVersion *onDisk = [self onDiskVersionForBundlePath:package.path];
    if (onDisk == nil) {
        return YES;
    }
    PKBundleComponentVersion *packageVersion = [PKBundleComponentVersion bundleComponentVersionWithPackageAttributes:@{
        @"CFBundleShortVersionString" : package.pkPackage.packageVersion,
        @"CFBundleVersion" : package.pkPackage.packageVersion,
    }];
    return [packageVersion compare:onDisk] == NSOrderedDescending;
}

- (BOOL)shouldInstallPackage:(DVTFirstLaunchPackage *)package
{
    if (package.pkPackage == nil) {
        return NO;
    }
    if ([self anyKnownPathsMissingOnDiskForPackage:package]) {
        return YES;
    }
    if (self.useVersionOverridesInsteadOfOnDiskBundles && self.bundleVersionOverrides.count > 0) {
        return YES;
    }
    return [self _packageHasNewerVersionThanOnDiskContent:package];
}

- (BOOL)anyKnownPathsMissingOnDiskForPackage:(DVTFirstLaunchPackage *)package
{
    NSArray *paths = self.knownPathsInstalledByPackageIdentifier[package.pkPackage.packageIdentifier];
    if (paths.count == 0) {
        return NO;
    }
    NSFileManager *fileManager = [NSFileManager defaultManager];
    for (NSString *path in paths) {
        if (![fileManager fileExistsAtPath:path]) {
            return YES;
        }
    }
    return NO;
}

- (void)overrideKnownPaths:(NSArray *)paths installedByPackageIdentifier:(NSString *)identifier
{
    if (identifier.length == 0) {
        return;
    }
    self.knownPathsInstalledByPackageIdentifier[identifier] = [paths copy];
}

- (void)overrideOnDiskVersionForBundle:(NSBundle *)bundle shortVersionString:(NSString *)string bundleVersion:(NSString *)version
{
    NSString *path = [bundle bundlePath];
    if (path.length == 0) {
        return;
    }
    self.bundleVersionOverrides[path] = @{
        @"CFBundleShortVersionString" : string ?: @"",
        @"CFBundleVersion" : version ?: @"",
    };
}

- (void)installPackagesWithAuthRef:(struct AuthorizationOpaqueRef *)authorization allowInteractiveAuthorization:(BOOL)allow
{
    NSArray *pkPackages = [self.packagesToInstall valueForKey:@"pkPackage"];
    if (pkPackages.count == 0) {
        [self installClientDidFinish:self];
        return;
    }

    PKInstallRequest *request = [PKInstallRequest requestWithPackages:pkPackages destination:@"/"];
    [request setMinimumRequiredTrustLevel:0];
    NSError *installError = nil;
    self.activeInstallClient = [[PKInstallClient alloc] initWithRequest:request delegate:self error:&installError];
    if (self.activeInstallClient == nil) {
        [self installClient:self.activeInstallClient didFailWithError:installError];
        return;
    }
    [self.activeInstallClient installPackagesWithAuthRef:authorization allowInteractiveAuthorization:allow];
}

- (void)installClientDidBegin:(id)client
{
    if ([self.delegate respondsToSelector:@selector(firstLaunchPackageInstallerDidStart:)]) {
        [self.delegate performSelector:@selector(firstLaunchPackageInstallerDidStart:) withObject:self];
    }
    (void)client;
}

- (void)installClient:(id)client currentState:(int)state package:(id)package progress:(double)progress timeRemaining:(double)remaining
{
    (void)client;
    (void)state;
    (void)package;
    (void)remaining;
    if ([self.delegate respondsToSelector:@selector(firstLaunchPackageInstaller:progressChanged:)]) {
        [self.delegate performSelector:@selector(firstLaunchPackageInstaller:progressChanged:) withObject:self withObject:@(progress)];
    }
}

- (void)installClient:(id)client didFailWithError:(NSError *)error
{
    (void)client;
    if ([self.delegate respondsToSelector:@selector(firstLaunchPackageInstaller:didCompleteWithSuccess:error:)]) {
        NSMethodSignature *signature = [self.delegate methodSignatureForSelector:@selector(firstLaunchPackageInstaller:didCompleteWithSuccess:error:)];
        NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
        invocation.selector = @selector(firstLaunchPackageInstaller:didCompleteWithSuccess:error:);
        id strongSelf = self;
        BOOL success = NO;
        [invocation setArgument:&strongSelf atIndex:2];
        [invocation setArgument:&success atIndex:3];
        [invocation setArgument:&error atIndex:4];
        [invocation invokeWithTarget:self.delegate];
    }
}

- (void)installClientDidFinish:(id)client
{
    (void)client;
    if ([self.delegate respondsToSelector:@selector(firstLaunchPackageInstaller:didCompleteWithSuccess:error:)]) {
        NSMethodSignature *signature = [self.delegate methodSignatureForSelector:@selector(firstLaunchPackageInstaller:didCompleteWithSuccess:error:)];
        NSInvocation *invocation = [NSInvocation invocationWithMethodSignature:signature];
        invocation.selector = @selector(firstLaunchPackageInstaller:didCompleteWithSuccess:error:);
        id strongSelf = self;
        BOOL success = YES;
        NSError *error = nil;
        [invocation setArgument:&strongSelf atIndex:2];
        [invocation setArgument:&success atIndex:3];
        [invocation setArgument:&error atIndex:4];
        [invocation invokeWithTarget:self.delegate];
    }
}

@end

@implementation DVTFirstLaunchPackageInstallerCLI
@end

@implementation DVTLicenseAgreementCLI
@end

@implementation DVTSimulatorDeviceRemover
@end

@implementation DVTSystemPrerequisitesPaths
@end
