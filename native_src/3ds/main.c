#include <3ds.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <sys/stat.h>

static int install_all_cias_in_dir(const char* dir_path) {
    DIR* d = opendir(dir_path);
    if (!d) return 0;

    int installed = 0;
    struct dirent* ent;
    u8* buf = (u8*)malloc(0x40000); // 256 KB streaming buffer
    if (!buf) { closedir(d); return 0; }

    while ((ent = readdir(d)) != NULL) {
        size_t len = strlen(ent->d_name);
        if (len < 5 || strcasecmp(ent->d_name + len - 4, ".cia") != 0) continue;

        char full_path[512];
        snprintf(full_path, sizeof(full_path), "%s/%s", dir_path, ent->d_name);

        FILE* fp = fopen(full_path, "rb");
        if (!fp) continue;

        fseek(fp, 0, SEEK_END);
        u64 file_size = ftell(fp);
        fseek(fp, 0, SEEK_SET);

        // Route DSiWare (00048004) to NAND and 3DS titles to SD
        FS_MediaType media = MEDIATYPE_SD;
        if (strncasecmp(ent->d_name, "00048004", 8) == 0) media = MEDIATYPE_NAND;

        printf("\x1b[36mInstalling:\x1b[0m %.26s...\n", ent->d_name);
        gfxFlushBuffers(); gfxSwapBuffers();

        Handle cia_handle;
        Result res = AM_StartCiaInstall(media, &cia_handle);
        if (R_SUCCEEDED(res)) {
            u64 offset = 0;
            bool ok = true;
            while (offset < file_size) {
                size_t to_read = (file_size - offset > 0x40000) ? 0x40000 : (size_t)(file_size - offset);
                size_t rd = fread(buf, 1, to_read, fp);
                if (rd == 0) { ok = false; break; }
                u32 written = 0;
                res = FSFILE_Write(cia_handle, &written, offset, buf, rd, FS_WRITE_FLUSH);
                if (R_FAILED(res)) { ok = false; break; }
                offset += rd;
            }
            if (ok && R_SUCCEEDED(AM_FinishCiaInstall(cia_handle))) {
                printf("\x1b[32m  [OK] Installed & Unwrapped!\x1b[0m\n");
                installed++;
            } else {
                AM_CancelCIAInstall(cia_handle);
                printf("\x1b[31m  [ERR] Failed (0x%08lX)\x1b[0m\n", res);
            }
        }
        fclose(fp);
    }

    free(buf);
    closedir(d);
    return installed;
}

int main(int argc, char* argv[]) {
    gfxInitDefault();
    amInit();
    consoleInit(GFX_TOP, NULL);

    printf("\x1b[1;1H\x1b[36m================================================\x1b[0m");
    printf("\x1b[2;1H\x1b[33m  OMNI-3DS NATIVE ON-DEVICE BATCH INSTALLER     \x1b[0m");
    printf("\x1b[3;1H\x1b[36m================================================\x1b[0m\n");
    printf("Runs 100%% natively on 3DS ARM11 hardware (no PC tools).\n");
    printf("Supports BOTH 3DS (.cia) AND DSiWare (00048004)!\n\n");
    printf("\x1b[32m[A]\x1b[0m Batch-Install ALL .cia files in sdmc:/cias/\n");
    printf("\x1b[36m[X]\x1b[0m Unwrap PC-Fastloaded Titles (custom-install-finalize)\n");
    printf("\x1b[35m[Y]\x1b[0m Boot TWiLight Menu++ (NDS / DSi / GBA / SNES)\n");
    printf("\x1b[33m[B]\x1b[0m Launch Anemone3DS (Anime-Toon 3D Themes & Badges)\n");
    printf("\x1b[31m[START]\x1b[0m Exit to Homebrew Launcher\n\n");

    while (aptMainLoop()) {
        hidScanInput();
        u32 kDown = hidKeysDown();
        if (kDown & KEY_START) break;

        if (kDown & KEY_A) {
            printf("\x1b[33mScanning sdmc:/cias/ ...\x1b[0m\n");
            int count = install_all_cias_in_dir("sdmc:/cias");
            printf("\n\x1b[32m[DONE] Installed %d title(s) directly to Home Menu!\x1b[0m\n", count);
        }
        if (kDown & KEY_X) {
            envSetNextLoad("sdmc:/3ds/custom-install-finalize.3dsx", "sdmc:/3ds/custom-install-finalize.3dsx");
            break;
        }
        if (kDown & KEY_Y) {
            envSetNextLoad("sdmc:/boot.nds", "sdmc:/boot.nds");
            break;
        }
        if (kDown & KEY_B) {
            envSetNextLoad("sdmc:/3ds/Anemone3DS.3dsx", "sdmc:/3ds/Anemone3DS.3dsx");
            break;
        }

        gfxFlushBuffers();
        gfxSwapBuffers();
        gspWaitForVBlank();
    }

    amExit();
    gfxExit();
    return 0;
}
