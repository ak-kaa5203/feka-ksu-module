# feka Wi-Fi & Performance Module (`munch`)

Modul KernelSU / Magisk terpadu untuk **Xiaomi POCO F4 (`munch`)** yang menggabungkan optimasi Wi-Fi, jaringan, CPU/GPU, dan storage UFS 3.1 dalam satu paket yang rapi dan mudah di-enable/disable atau di-uninstall.

## Fitur Utama (v1.1 — Mode Seimbang & Hemat Baterai)
- **Wi-Fi Seimbang (`WCNSS_qcom_cfg.ini`):**
  - Menghapus limit daya TX `10 dBm` (`TxPower2g=30`, `TxPower5g=30` agar mengikuti batas regulasi/BDF) dan menenangkan background roaming (`enable_idle_roam=false`, `roam_bg_scan_bad_rssi_thresh=-86`).
  - Mempertahankan firmware power-save bawaan (`gEnablePowerSaveOffload=2`, `gEnableModulatedDTIM=3`, `gRuntimePM=2`) agar hemat saat idle/layar mati, dengan `wlm_latency_flags_ultralow=0x180203`.
- **Game-Aware Wi-Fi Power Save Guard:** Otomatis mengaktifkan `iw dev wlan0 set power_save off` hanya saat layar nyala dan game terpantau berjalan (`com.mobile.legends`, `com.tencent.igfit`, `com.xd.xdtglobal.gp`, `air.com.aqw.spider`), lalu mengembalikan `power_save on` saat idle/layar mati.
- **Anti-Stuck Wi-Fi Socket:** Membersihkan socket usang `/data/vendor/wifi/wpa/sockets/wlan0` & `p2p0` sebelum `wpa_supplicant` start.
- **Charging & Performa Aman:**
  - Batas arus charging ramah baterai `2000000` uA (2.0A, tetap menghormati `thermal_daemon`).
  - Governor `schedutil` (`rate_limit_us=2000`), clock maksimal Snapdragon 870, I/O scheduler `deadline` (`read_ahead_kb=128`, `iostats=0`), `bbr` + `fq_codel`, `tcp_ecn=0`, dan `tcp_low_latency=1`.
  - Helper `apply_sysctl()` otomatis melewati & mencatat sysctl VM yang terkunci `0444` oleh kernel/ROM.

## Cara Pakai
1. Unduh file ZIP modul dari tab **Actions** (atau flash langsung via KernelSU / MidoriSU Manager).
2. Reboot sekali setelah instalasi.
3. Bisa di-nonaktifkan atau di-uninstall kapan saja dari aplikasi KernelSU/MidoriSU.
