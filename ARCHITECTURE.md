# System Architecture

```mermaid
flowchart LR
    PC[Windows PowerShell Suite] -->|~30-100 MB/s SD/USB| Fast[fastload / custom-install]
    PC -->|0 MB Data 2.4GHz Hotspot| Net[stream / fbi3ds / update]
    Fast --> Consoles[3DS / Switch / Xbox / PS5 / Vita / Retro]
    Net --> Consoles
    PC -->|SSH Signed Commits| GH[GitHub CI + Releases + Pages]
```
