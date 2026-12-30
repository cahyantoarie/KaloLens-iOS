# KaloLens — Aplikasi iOS Analisis Kalori Foto & Diet Plan Anti-Perut Buncit

Aplikasi iOS native (**SwiftUI, iOS 16.0+**) yang **100% statik dan tanpa database** (*Zero-Database, Zero-Login, Ephemeral RAM Session*).

## Fitur Utama
1. **Scan Foto Makanan (Photo-First):** Kamera langsung (`AVFoundation`) + Galeri (`PhotosPicker`) + Katalog 88+ Makanan & Minuman Indonesia statik, analisis on-device (`Core ML` / Apple `Vision`) + opsi *Stateless Vision AI (BYOK)*, pengatur porsi `0.25x–2.5x`, komposisi piring multi-item, serta **Skor Ramah Perut Buncit (Hijau/Kuning/Merah)** dan saran *Smart Swap*.
2. **Diet Plan Anti-Perut Buncit:** 6 bracket kalori (`1.300–2.300 kkal`) × 7 hari menu lokal Indonesia, Panduan Strategi Anti-Buncit (*Isi Piringku*, pemicu lemak viseral, tidur & kortisol, langkah harian), dan 10 *Smart Swaps* makanan/minuman populer.
3. **Target, Berat Badan Ideal Adaptif Usia & Sesi Sementara:** Kalkulator Mifflin-St Jeor + guardrail batas aman minimum, **Berat Badan Ideal adaptif usia** (WHO Asia-Pasifik, Kemenkes RI, Broca Modifikasi, mode pertumbuhan remaja `<19 th`, mode lansia sehat `≥65 th` IMT 23–27), tabel **AKG Kemenkes RI 2019**, rasio lingkar perut (`WHtR`), persentase lemak sehat (Gallagher), serta ekspor ringkasan ke Clipboard dan Reset Sesi.

## Cara Build & Export `.ipa`
### Opsi 1: Langsung di Mac (Xcode 16+)
```bash
brew install xcodegen
xcodegen generate
open KaloLens.xcodeproj
```
Pilih target iPhone Anda -> **Product -> Archive -> Distribute App** (Ad Hoc / Development / TestFlight).

### Opsi 2: Otomatis via GitHub Actions (Tanpa Mac)
Push folder `KaloLens` ini ke repository GitHub Anda, lalu jalankan workflow **Build & Test KaloLens iOS (.ipa)** di tab **Actions**. Unduh artifact `KaloLens-unsigned.ipa` dan instal ke iPhone Anda menggunakan **AltStore**, **SideStore**, atau **Sideloadly**.
