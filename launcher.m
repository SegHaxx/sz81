#import <Cocoa/Cocoa.h>
#include <libgen.h>
#include <limits.h>
#include <mach-o/dyld.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main(int argc, char *argv[]) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        [NSApp activateIgnoringOtherApps:YES];
    }

    char exe_path[PATH_MAX];
    uint32_t size = sizeof(exe_path);
    if (_NSGetExecutablePath(exe_path, &size) != 0) {
        return 1;
    }

    char real_exe[PATH_MAX];
    if (!realpath(exe_path, real_exe)) {
        return 1;
    }

    int is_fullscreen = (strcasestr(real_exe, "full screen") != NULL);

    char macos_dir[PATH_MAX];
    snprintf(macos_dir, sizeof(macos_dir), "%s", dirname(real_exe));

    char target_bin[PATH_MAX];
    snprintf(target_bin, sizeof(target_bin), "%s/SZ81-bin", macos_dir);

    // Move working directory to the parent folder of the .app bundle
    // so ./SZ81.app/Contents/Resources/data always resolves
    char parent_dir[PATH_MAX];
    snprintf(parent_dir, sizeof(parent_dir), "%s/../../..", macos_dir);
    chdir(parent_dir);

    if (is_fullscreen) {
        char **new_argv = malloc(sizeof(char *) * (argc + 2));
        if (!new_argv) return 1;
        new_argv[0] = target_bin;
        new_argv[1] = "-f";
        for (int i = 1; i < argc; i++) {
            new_argv[i + 1] = argv[i];
        }
        new_argv[argc + 1] = NULL;
        execv(target_bin, new_argv);
    } else {
        argv[0] = target_bin;
        execv(target_bin, argv);
    }

    perror("execv failed");
    return 1;
}
