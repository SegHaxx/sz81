#import <Cocoa/Cocoa.h>
#include <libgen.h>
#include <limits.h>
#include <mach-o/dyld.h>
#include <spawn.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <unistd.h>

extern char **environ;

@interface LaunchDelegate : NSObject <NSApplicationDelegate>
@property (nonatomic, copy) NSArray<NSString *> *openedFiles;
@property (nonatomic, assign) BOOL done;
@end

@implementation LaunchDelegate
- (void)application:(NSApplication *)sender openURLs:(NSArray<NSURL *> *)urls {
    NSMutableArray<NSString *> *paths = [NSMutableArray array];
    for (NSURL *url in urls) {
        if (url.isFileURL && url.path) {
            [paths addObject:url.path];
        }
    }
    if (paths.count > 0) {
        self.openedFiles = paths;
    }
    self.done = YES;
}

- (void)application:(NSApplication *)sender openFiles:(NSArray<NSString *> *)filenames {
    if (filenames.count > 0) {
        self.openedFiles = filenames;
    }
    [sender replyToOpenOrPrint:NSApplicationDelegateReplySuccess];
    self.done = YES;
}
@end

int main(int argc, char *argv[]) {
    NSArray<NSString *> *filesToOpen = nil;
    NSArray<NSString *> *plistArgs = nil;

    @autoreleasepool {
        [NSApplication sharedApplication];
        LaunchDelegate *delegate = [[LaunchDelegate alloc] init];
        [NSApp setDelegate:delegate];
        [NSApp finishLaunching];

        // Read optional default flags from Info.plist ("LauncherArgs" array of strings)
        id rawArgs = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"LauncherArgs"];
        if ([rawArgs isKindOfClass:[NSArray class]]) {
            plistArgs = rawArgs;
        }

        // Pump AppKit's event queue briefly (up to 0.2s) to catch Finder's openURLs/openFiles
        NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:0.2];
        while (!delegate.done && [deadline timeIntervalSinceNow] > 0) {
            NSEvent *event = [NSApp nextEventMatchingMask:NSEventMaskAny
                                                untilDate:deadline
                                                   inMode:NSDefaultRunLoopMode
                                                  dequeue:YES];
            if (event) {
                [NSApp sendEvent:event];
            }
        }

        filesToOpen = [delegate.openedFiles copy];
    }

    char exe_path[PATH_MAX];
    uint32_t size = sizeof(exe_path);
    if (_NSGetExecutablePath(exe_path, &size) != 0) return 1;

    char real_exe[PATH_MAX];
    if (!realpath(exe_path, real_exe)) return 1;

    char exe_copy1[PATH_MAX], exe_copy2[PATH_MAX];
    snprintf(exe_copy1, sizeof(exe_copy1), "%s", real_exe);
    snprintf(exe_copy2, sizeof(exe_copy2), "%s", real_exe);

    char *exe_name = basename(exe_copy1);
    char *macos_dir = dirname(exe_copy2);

    char target_bin[PATH_MAX];
    snprintf(target_bin, sizeof(target_bin), "%s/%s-bin", macos_dir, exe_name);

    // Move working directory to the parent folder containing the .app bundle
    char parent_dir[PATH_MAX];
    snprintf(parent_dir, sizeof(parent_dir), "%s/../../..", macos_dir);
    chdir(parent_dir);

    // Calculate total argument count: [target_bin, plistArgs..., cli_args..., openedFiles..., NULL]
    NSUInteger extra_count = plistArgs.count + filesToOpen.count;
    char **new_argv = malloc(sizeof(char *) * (argc + extra_count + 1));
    if (!new_argv) return 1;

    int idx = 0;
    new_argv[idx++] = target_bin;

    for (id arg in plistArgs) {
        if ([arg isKindOfClass:[NSString class]]) {
            new_argv[idx++] = strdup([arg UTF8String]);
        }
    }

    for (int i = 1; i < argc; i++) {
        if (strncmp(argv[i], "-psn_", 5) != 0) {
            new_argv[idx++] = argv[i];
        }
    }

    for (NSString *path in filesToOpen) {
        new_argv[idx++] = strdup([path UTF8String]);
    }

    new_argv[idx] = NULL;

    pid_t pid;
    int status = posix_spawn(&pid, target_bin, NULL, NULL, new_argv, environ);
    if (status != 0) {
        perror("posix_spawn failed");
        return 1;
    }

    // Bring the child GUI window to the foreground once it initializes
    usleep(150000);
    NSRunningApplication *childApp = [NSRunningApplication runningApplicationWithProcessIdentifier:pid];
    [childApp activateWithOptions:0];

    int exit_code = 0;
    waitpid(pid, &exit_code, 0);
    if (WIFSIGNALED(exit_code)) {
        return 128 + WTERMSIG(exit_code);
    }
    return WEXITSTATUS(exit_code);
}
