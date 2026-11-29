//  DVTSystemPrerequisites.h
//  DVTSystemPrerequisites
//
//  Copyright (C) 2026, LibreDarwin
//  All rights reserved.

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class PKPackage;

@interface DVTCacheCleaner : NSObject
@end

@interface DVTCoreDeviceDDIInstaller : NSObject
@end

@interface DVTFirstLaunchPackage : NSObject

@property (readonly, copy) NSString *path;
@property (readonly, strong) PKPackage *pkPackage;

- (instancetype)initWithPath:(NSString *)path;

@end

@interface DVTFirstLaunchPackageInstaller : NSObject

@property (readonly, copy) NSArray *packageDirectories;
@property (weak) id delegate;
@property (readonly, copy) NSArray *packagesInDirectory;
@property (readonly, copy) NSArray *packagesToInstall;
@property (assign) BOOL useVersionOverridesInsteadOfOnDiskBundles;

- (instancetype)initWithPackagesDirectory:(NSString *)directory error:(NSError **)error;
- (instancetype)initWithPackagesDirectory_revlock:(NSString *)directory_revlock error:(NSError **)error;
- (instancetype)initWithPackageDirectories:(NSArray *)directories error:(NSError **)error;
- (id)onDiskVersionForBundlePath:(NSString *)path;
- (BOOL)_packageHasNewerVersionThanOnDiskContent:(id)content;
- (BOOL)shouldInstallPackage:(DVTFirstLaunchPackage *)package;
- (BOOL)anyKnownPathsMissingOnDiskForPackage:(DVTFirstLaunchPackage *)package;
- (void)overrideKnownPaths:(NSArray *)paths installedByPackageIdentifier:(NSString *)identifier;
- (void)overrideOnDiskVersionForBundle:(NSBundle *)bundle shortVersionString:(NSString *)string bundleVersion:(NSString *)version;
- (void)installPackagesWithAuthRef:(struct AuthorizationOpaqueRef *)authorization allowInteractiveAuthorization:(BOOL)allow;
- (void)installClientDidBegin:(id)client;
- (void)installClient:(id)client currentState:(int)state package:(id)package progress:(double)progress timeRemaining:(double)remaining;
- (void)installClient:(id)client didFailWithError:(NSError *)error;
- (void)installClientDidFinish:(id)client;

@end

@interface DVTFirstLaunchPackageInstallerCLI : NSObject
@end

@interface DVTLicenseAgreementCLI : NSObject
@end

@interface DVTSimulatorDeviceRemover : NSObject
@end

@interface DVTSystemPrerequisitesPaths : NSObject
@end

NS_ASSUME_NONNULL_END
