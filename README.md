# doc-playforge-bot

Mesin pencarian dokumentasi Play Forge Script API yang ringan, offline, dan ditulis dengan Lua murni.

`lua-doc-bot` bukan model AI generatif. Bot ini mencari entri dokumentasi yang paling relevan memakai pack bahasa native Bahasa Indonesia (`id`) dan English/global (`en`), sinonim, toleransi typo, dan bobot TF-IDF, lalu mengembalikan jawaban yang sudah dikurasi. Dengan begitu bot tidak mengarang API yang tidak tersedia.

## Fitur

- Lua murni, kompatibel Lua 5.1/LuaJ dan Lua 5.4
- Tanpa library eksternal
- Pack bahasa native `id` untuk Indonesia dan `en` untuk global, masing-masing berisi dataset JSONL, sinonim, stopword, stemming, dan pesan bot
- Tokenisasi camelCase dan stemming sederhana per bahasa
- Levenshtein Distance untuk toleransi typo
- TF-IDF dengan bobot pertanyaan, jawaban, dan nama API
- Confidence gate untuk jawaban yakin, jawaban ragu, dan pertanyaan tidak ditemukan
- Guard untuk pertanyaan di luar Play Forge Script API
- Path dan bahasa fleksibel lewat `Bot.init(base_path, locale)` agar mudah dipindah ke assets Android

## Struktur

```text
doc-playforge-bot/
├── bot/
│   ├── init.lua
│   ├── parser.lua
│   ├── nlu.lua
│   └── engine.lua
├── data/
│   ├── id/
│   │   ├── dataset.jsonl
│   │   ├── synonyms.lua
│   │   └── language.lua
│   └── en/
│       ├── dataset.jsonl
│       ├── synonyms.lua
│       └── language.lua
└── tests/
    ├── test_cases.lua
    ├── test_cases_en.lua
    ├── eval.lua
    └── cli_chat.lua
```

## Menjalankan evaluasi

```bash
lua5.4 tests/eval.lua       # ID + EN
lua5.4 tests/eval.lua id    # Bahasa Indonesia
lua5.4 tests/eval.lua en    # English
```

Jika perintah `lua5.4` tidak tersedia, coba:

```bash
lua tests/eval.lua
```

## Chat di terminal

```bash
lua5.4 tests/cli_chat.lua --lang id
lua5.4 tests/cli_chat.lua --lang en
```

Di dalam chat tersedia perintah:

- `/help` — tampilkan bantuan
- `/lang id|en` — ganti bahasa / switch language
- `/history` — lihat riwayat pertanyaan
- `/save [file]` — simpan obrolan ke Markdown
- `/export [file]` — ekspor obrolan ke `.md` atau `.txt`
- `/color on|off` — nyalakan/matikan warna terminal
- `/autosave on|off` — simpan otomatis saat keluar
- `/clear` — bersihkan layar
- `/reset` — hapus riwayat sesi ini
- `/exit` — keluar

Contoh:

```text
/save obrolan-saya.md
/export hasil-chat.txt
```

Warna dapat dimatikan sejak awal dengan `lua5.4 tests/cli_chat.lua --no-color`.

## Test di Termux

```bash
pkg update
pkg install git lua54
git clone https://github.com/ZevMercer/doc-playforge-bot.git
cd doc-playforge-bot
lua5.4 tests/eval.lua
lua5.4 tests/cli_chat.lua
```

Jika paket `lua54` tidak ditemukan di repository Termux yang dipakai, instal paket Lua yang tersedia lalu jalankan file test dengan perintah Lua tersebut.

## Memakai sebagai library

```lua
package.path = "./?.lua;./?/init.lua;" .. package.path

local Bot = require("bot")
Bot.init(".", "id") -- Indonesia
print(Bot.ask("gimana cara player lompat sekali?"))

Bot.set_locale("en") -- English/global
print(Bot.ask("how do I make the player jump once?"))
```

Untuk Android, salin folder `bot/` dan `data/` ke assets atau direktori yang dapat dibaca aplikasi, lalu berikan path dasar dan locale ke `Bot.init(base_path, "id")` atau `Bot.init(base_path, "en")`.

## Loop pengembangan

Pengembangan bot memakai loop sederhana:

1. Tambah atau perbaiki dataset dan sinonim.
2. Jalankan `tests/eval.lua`.
3. Periksa kasus yang gagal.
4. Perbaiki dataset, sinonim, atau NLU.
5. Ulangi sampai akurasi naik tanpa merusak kasus lama.

## Status

Dataset saat ini berisi 71 entri kurasi Play Forge Script API untuk masing-masing pack `id` dan `en`, dengan 95 kasus evaluasi Bahasa Indonesia dan 110 kasus evaluasi English.
