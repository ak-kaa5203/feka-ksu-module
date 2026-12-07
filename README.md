# feka Wi-Fi & Performance Module (`munch`)

Modul KernelSU / Magisk terpadu untuk **Xiaomi POCO F4 (`munch`)** yang menggabungkan optimasi Wi-Fi, jaringan, CPU/GPU, dan storage UFS 3.1 dalam satu paket yang rapi dan mudah di-enable/disable atau di-uninstall.

## Fitur Utama
- **Wi-Fi Low-Latency (`WCNSS_qcom_cfg.ini`):**
  - Menghapus limit daya TX `10 dBm` (`TxPower2g=30`, `TxPower5g=30` agar mengikuti batas regulasi/BDF).
  - Mematikan power-save agresif & jitter DTIM/scan (`gEnableBmps=0`, `gEnableImps=0`, `gEnablePowerSaveOffload=0`, `gEnableModulatedDTIM=0`, `gRuntimePM=0`, `enable_idle_roam=false`, `roam_bg_scan_bad_rssi_thresh=-86`, `wlm_latency_flags_ultralow=0x180203`).
- **Event-Driven Wi-Fi Power Save Guard:** Memantau event `iw event` (0% CPU saat idle) untuk memastikan `iw dev wlan0 set power_save off` tetap aktif meski Wi-Fi dimatikan/nyalakan ulang atau reconnect.
- **Anti-Stuck Wi-Fi Socket:** Membersihkan socket usang `/data/vendor/wifi/wpa/sockets/wlan0` & `p2p0` sebelum `wpa_supplicant` start.
- **CPU / GPU / UFS / Network:**
  - Memastikan governor `schedutil`, clock maksimal Snapdragon 870, I/O scheduler `deadline` (dengan fallback `noop`), `read_ahead_kb=128`, `bbr` + `fq_codel`, `tcp_ecn=0`, dan `tcp_low_latency=1`.

## Cara Pakai
1. Unduh file ZIP modul dari tab **Actions** (atau flash langsung via KernelSU / MidoriSU Manager).
2. Reboot sekali setelah instalasi.
3. Bisa di-nonaktifkan atau di-uninstall kapan saja dari aplikasi KernelSU/MidoriSU.
