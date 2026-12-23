-- Pack bahasa Indonesia untuk doc-playforge-bot.
return {
  code = "id",
  name = "Bahasa Indonesia",
  stem = "id",
  stopwords = {
    cara = true, gimana = true, bagaimana = true, bikin = true, buat = true,
    fungsi = true, untuk = true, yang = true, di = true, ke = true, dari = true,
    apa = true, itu = true, dong = true, aja = true, pas = true, biar = true,
    ga = true, nggak = true, sama = true, terus = true, lagi = true, udah = true,
    sudah = true, pakai = true, memakai = true, menggunakan = true, ini = true,
    ada = true, dan = true, atau = true, dengan = true, pada = true, juga = true,
    jangan = true, tanpa = true, lebih = true, hari = true, sebelum = true,
    sesudah = true, ketika = true, saat = true, kalau = true, jadi = true,
    tapi = true, karena = true, tentang = true, seperti = true, hanya = true,
    saja = true, bisa = true, belum = true,
  },
  generic_terms = {
    player = true, object = true, scene = true, script = true, game = true,
    musuh = true, hero = true,
  },
  out_of_scope_terms = {
    python = true, javascript = true, typescript = true, html = true, css = true,
    kotlin = true, java = true, unity = true, godot = true, resep = true,
    presiden = true, sepakbola = true, bitcoin = true, kripto = true,
    crypto = true, dongeng = true,
  },
  messages = {
    out_of_scope = "Maaf, saya hanya membantu Play Forge Script API. " ..
      "Silakan tanya tentang membuat, mengubah, menjelaskan, atau memperbaiki script Play Forge.",
    not_found = "Maaf, saya tidak menemukan dokumentasi yang cocok. " ..
      "Coba tanya tentang lompat, gerak joystick, koin, kamera, atau simpan skor.",
    maybe = "Mungkin maksud Anda: ",
    related = "Topik terkait:",
  },
}
