#include <3ds.h>
#include <stdio.h>
int main(int argc, char **argv) {
    gfxInitDefault(); httpcInit(0);
    consoleInit(GFX_TOP, NULL);
    printf("\x1b[36mSAGA-CT v36.0 NATIVE 3DS CLIENT\x1b[0m\nHost: 172.16.11.117 (:8765 / :8080)\n[A] Ping Host  [START] Exit\n\n");
    while (aptMainLoop()) {
        hidScanInput(); u32 k = hidKeysDown();
        if (k & KEY_START) break;
        if (k & KEY_A) {
            httpcContext ctx;
            if (R_SUCCEEDED(httpcOpenContext(&ctx, HTTPC_METHOD_GET, "http://172.16.11", 1))) {
                if (R_SUCCEEDED(httpcBeginRequest(&ctx))) { u32 st=0; httpcGetResponseStatusCode(&ctx,&st); printf("[ONLINE] HTTP %lu\n", st); }
                else printf("[OFFLINE] Check Wi-Fi\n");
                httpcCloseContext(&ctx);
            }
        }
        gfxFlushBuffers(); gfxSwapBuffers(); gspWaitForVBlank();
    }
    httpcExit(); gfxExit(); return 0;
}