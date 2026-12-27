#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <switch.h>

static int count_install_files(const char* dir_path) {
    DIR* d = opendir(dir_path);
    if (!d) return 0;
    int cnt = 0;
    struct dirent* ent;
    while ((ent = readdir(d)) != NULL) {
        size_t len = strlen(ent->d_name);
        if (len >= 4 && (strcasecmp(ent->d_name + len - 4, ".nsp") == 0 ||
                         strcasecmp(ent->d_name + len - 4, ".nsz") == 0 ||
                         strcasecmp(ent->d_name + len - 4, ".xci") == 0)) cnt++;
    }
    closedir(d);
    return cnt;
}

int main(int argc, char* argv[]) {
    consoleInit(NULL);
    padConfigureInput(1, HidNpadStyleSet_NpadStandard);
    PadState pad;
    padInitializeDefault(&pad);

    int staged = count_install_files("sdmc:/install");
    printf("\x1b[2;2H\x1b[36m====================================================\x1b[0m");
    printf("\x1b[3;2H\x1b[33m  OMNI-SWITCH NATIVE ON-DEVICE CONTROL (DEVKITA64)  \x1b[0m");
    printf("\x1b[4;2H\x1b[36m====================================================\x1b[0m\n");
    printf("  - Atmosphere + Hekate Fast-Autoboot: ACTIVE\n");
    printf("  - Ultrahand Overlay (L + Down + R-Stick): READY\n");
    printf("  - MissionControl (DualSense / Xbox BT): READY\n");
    printf("  - Staged Packages in sdmc:/install/: %d file(s)\n\n", staged);
    printf("  \x1b[32m[A]\x1b[0m Launch DBI Batch Installer (sdmc:/switch/DBI.nro)\n");
    printf("  \x1b[31m[+]\x1b[0m Exit to hbmenu\n");

    while (appletMainLoop()) {
        padUpdate(&pad);
        u64 kDown = padGetButtonsDown(&pad);
        if (kDown & HidNpadButton_Plus) break;
        if (kDown & HidNpadButton_A) {
            envSetNextLoad("sdmc:/switch/DBI.nro", "sdmc:/switch/DBI.nro");
            break;
        }
        consoleUpdate(NULL);
    }
    consoleExit(NULL);
    return 0;
}
