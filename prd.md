# Juragan Tani: PRD dan prompt Phase 1

Dec 22, 2026 · @Rafly Hidayat

## 1. PRD

Juragan Tani (judul di Roblox: **Juragan Tani 🌾 \[Tycoon\]**) adalah game tani kasual: tanam, panen, jual, lalu perluas lahan. Prinsipnya **Build → Test → Publish → Improve**.

- Bahasa game 100% Indonesia. Platform: PC, ponsel, tablet.
- Mudah untuk pemain baru, tanpa paksaan membeli Robux.
- Pembeda: **Panen Emas**. Setiap panen punya peluang 5% menghasilkan versi emas dengan harga jual 5×, ditentukan server.
- Maksimal **6 pemain per server**, masing-masing punya farm sendiri berisi 8 petak.

### Alur bermain

1. Beli benih.
2. Pilih benih, lalu tanam di petak kosong.
3. Tunggu tanaman tumbuh.
4. Panen.
5. Jual hasil panen.
6. Beli benih lagi atau buka petak baru.

### Tanaman

| Tanaman | Terbuka saat   | Harga benih | Waktu tumbuh | Harga jual | Harga jual emas |
| ------- | -------------- | ----------- | ------------ | ---------- | --------------- |
| Wortel  | Awal           | 10          | 30 detik     | 25         | 125             |
| Jagung  | Petak 4 dibuka | 30          | 60 detik     | 75         | 375             |
| Tomat   | Petak 5 dibuka | 75          | 120 detik    | 180        | 900             |

### Pemain baru dan ekspansi

Pemain baru mendapat 100 Koin, 3 petak terbuka, dan inventori kosong.

| Petak        | 4   | 5   | 6     | 7     | 8     |
| ------------ | --- | --- | ----- | ----- | ----- |
| Harga (Koin) | 100 | 200 | 1.000 | 3.000 | 8.000 |

Simulasi dengan angka ini membuka semua petak dalam sekitar 30 menit bermain sempurna (tanpa waktu jalan, emas dihitung rata-rata). Ini cukup untuk MVP, tetapi belum cukup untuk retensi berminggu-minggu, jadi tambahkan tujuan baru di Phase 2.

**Anti-macet:** jika Koin < 10 dan pemain tidak punya benih, tanaman, maupun hasil panen, server memberi 1 benih wortel gratis.

### Fitur MVP

| Prioritas                          | Fitur                                                                                              |
| ---------------------------------- | -------------------------------------------------------------------------------------------------- |
| P0, wajib sebelum publish          | Petak, benih, tanam, tumbuh, panen, inventori, jual, Koin, toko, ekspansi, anti-macet, penyimpanan |
| P1, sertakan jika tidak menghambat | Panen Emas, tutorial, efek suara, analytics funnel                                                 |
| Phase 2                            | Offline bonus, daily reward, pet, Game Pass, Developer Products                                    |

Tanaman tetap tumbuh saat pemain offline karena dihitung dari waktu tanam. Ini bagian MVP, tanpa bonus tambahan.

## 2. Teknis dan publikasi

Server menentukan semua hal yang bernilai: harga, Koin, waktu tumbuh, hasil emas, dan kepemilikan petak.

```
ReplicatedStorage
  Shared/   CropConfig, FarmConfig, GameConfig
  Remotes/  SelectSeed, BuySeed, SellCrop, BuyPlot, UpdateUI
ServerScriptService
  Main.server.lua
  Services/ PlayerDataService, FarmService, EconomyService
  Packages/ ProfileStore
ServerStorage
  FarmTemplate, CropModels
StarterGui/MainUI
StarterPlayerScripts/UIController.client.lua
Workspace
  Map, PlayerFarms, SpawnLocation
```

- **Interaksi:** tanam dan panen memakai ProximityPrompt yang ditangani server, jadi mouse dan sentuh langsung didukung.
- **Penyimpanan:** pakai library ProfileStore untuk session locking dan autosave. Jangan menulis sistem DataStore sendiri.
- **Analytics:** catat funnel onboarding lewat AnalyticsService: beli benih, tanam, panen, jual.
- **Backup:** simpan versi place sebelum setiap prompt, atau pakai Rojo + Git.

### Skema data

```lua
{
  schemaVersion = 1,
  coins = 100,
  plotsUnlocked = 3,
  seeds   = { wortel = 0, jagung = 0, tomat = 0 },
  harvest = { wortel = 0, jagung = 0, tomat = 0,
              wortelEmas = 0, jagungEmas = 0, tomatEmas = 0 },
  plots = {}, -- ["1"] = { crop = "wortel", plantedAt = os.time() }
  tutorialStep = 1,
}
```

### Syarat publikasi Roblox

Publikasi punya dua tingkat ([dokumentasi Roblox](https://create.roblox.com/docs/production/publishing/kids-and-select.md), dicek 22 Desember 2026).

| Jangkauan               | Syarat                                                                                                                                                                  |
| ----------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 16+ dan Trusted Friends | Akun berstatus baik dan berumur minimal 2 hari, cek usia, pertanyaan konten terbatas diisi                                                                              |
| Usia 9–15               | Syarat 16+, verifikasi akun (ID pemerintah jika 18+), 2-Step Verification, rating konten sesuai, lolos review keamanan, 100 pemain unik yang sangat aktif dalam 60 hari |
| Usia 5–8                | Syarat usia 9–15, rating Minimal atau Mild, ditambah biaya per game (dapat dikembalikan) atau langganan Roblox Plus/Premium 2 bulan berturut-turut                      |

## 3. Definition of Done

MVP selesai jika seluruh daftar A tercentang. Daftar B adalah target setelah publish.

### A. Publik 16+

- [ ] Setiap pemain mendapat farm sendiri, 100 Koin, dan 3 petak.
- [ ] Beli, tanam, tumbuh, panen, dan jual berjalan untuk ketiga tanaman.
- [ ] Ekspansi sampai 8 petak dan anti-macet berfungsi.
- [ ] Progres tersimpan dan dimuat kembali.
- [ ] Diuji minimal 2 pemain serta di ponsel, tanpa error kritis.
- [ ] Icon dan thumbnail terpasang, game publik.

### B. Semua umur

- [ ] Akun terverifikasi dan 2-Step Verification aktif.
- [ ] Rating konten sesuai.
- [ ] 100 pemain unik yang sangat aktif dalam 60 hari.
- [ ] Lolos review keamanan.
- [ ] Untuk usia 5–8: biaya atau langganan terpenuhi.

### Belum dikerjakan

Trading, pet, breeding, kompetisi antarpemain, quest kompleks, daily reward, Game Pass, Developer Products, bonus offline, tanaman tambahan, dan model 3D kustom.
