-- Chat interaktif doc-playforge-bot untuk terminal dan Termux.
-- Jalankan dari root project: lua5.4 tests/cli_chat.lua
-- Opsi: --lang id|en, --color, --no-color, --autosave, --help

package.path = "./?.lua;./?/init.lua;" .. package.path

local Bot = require("bot")
local locale = "id"
local use_color = os.getenv("NO_COLOR") == nil and os.getenv("TERM") ~= "dumb"
local autosave = false

local arg_index = 1
while arg_index <= #(arg or {}) do
  local option = arg[arg_index]
  if option == "--lang" or option == "--locale" then
    locale = string.lower(arg[arg_index + 1] or "id")
    arg_index = arg_index + 1
  elseif string.match(option, "^--lang=") then
    locale = string.lower(string.sub(option, 8))
  elseif option == "--color" then
    use_color = true
  elseif option == "--no-color" then
    use_color = false
  elseif option == "--autosave" then
    autosave = true
  elseif option == "--help" or option == "-h" then
    print("Penggunaan: lua5.4 tests/cli_chat.lua [--lang id|en] [--color|--no-color] [--autosave]")
    print("Di dalam chat, ketik /help untuk melihat perintah, /lang id|en untuk ganti bahasa.")
    os.exit(0)
  end
  arg_index = arg_index + 1
end

if locale ~= "id" and locale ~= "en" then
  print("Locale tidak dikenal: " .. locale .. " (pakai id atau en)")
  os.exit(2)
end
Bot.init(".", locale)

local ESC = string.char(27)
local COLORS = {
  reset = ESC .. "[0m",
  bold = ESC .. "[1m",
  dim = ESC .. "[2m",
  cyan = ESC .. "[36m",
  teal = ESC .. "[38;5;43m",
  magenta = ESC .. "[35m",
  yellow = ESC .. "[33m",
  green = ESC .. "[32m",
  red = ESC .. "[31m",
}

local function paint(text, color)
  if not use_color then return text end
  return (COLORS[color] or "") .. text .. COLORS.reset
end

local function trim(text)
  return string.match(text or "", "^%s*(.-)%s*$") or ""
end

local history = {}
local started_at = os.date("%Y-%m-%d %H:%M:%S")

local function print_banner()
  local line = string.rep("─", 54)
  print(paint("╭" .. line .. "╮", "teal"))
  print(paint("│", "teal") .. paint("  doc-playforge-bot", "bold") ..
    paint("  •  Play Forge Script API offline", "dim") .. paint("      │", "teal"))
  local tagline = Bot.locale() == "en"
    and "  Ask in English, slang, or with typos. /lang id for Indonesian."
    or "  Tanya bebas Bahasa Indonesia, gaul, atau typo. /lang en untuk English."
  print(paint("│", "teal") .. tagline .. paint(" │", "teal"))
  print(paint("│", "teal") .. paint("  Ketik /help untuk perintah, /exit untuk keluar.", "dim") ..
    paint("   │", "teal"))
  print(paint("╰" .. line .. "╯", "teal"))
  print()
end

local function print_help()
  print(paint("Perintah chat:", "bold"))
  print("  " .. paint("/help", "cyan") .. "                 tampilkan bantuan")
  print("  " .. paint("/lang id|en", "cyan") .. "           ganti bahasa / switch language")
  print("  " .. paint("/history", "cyan") .. "              lihat riwayat pertanyaan")
  print("  " .. paint("/save [file]", "cyan") .. "          simpan obrolan ke Markdown")
  print("  " .. paint("/export [file]", "cyan") .. "        ekspor obrolan (.md atau .txt)")
  print("  " .. paint("/color on|off", "cyan") .. "         nyalakan/matikan warna")
  print("  " .. paint("/autosave on|off", "cyan") .. "      simpan otomatis saat keluar")
  print("  " .. paint("/clear", "cyan") .. "                bersihkan layar")
  print("  " .. paint("/reset", "cyan") .. "                hapus riwayat sesi ini")
  print("  " .. paint("/exit", "cyan") .. "                 keluar")
  print()
  print(paint("Contoh: /save obrolan-saya.md", "dim"))
  print(paint("Contoh: /export hasil-chat.txt", "dim"))
end

local function format_answer(answer)
  local in_code = false
  for line in string.gmatch(answer .. "\n", "(.-)\n") do
    if string.match(line, "^```") then
      in_code = not in_code
      print(paint(line, "dim"))
    elseif in_code then
      print(paint(line, "green"))
    elseif string.match(line, "^Topik terkait:") or string.match(line, "^Related topics:") then
      print(paint(line, "yellow"))
    elseif string.match(line, "^%- ") then
      print(paint("•", "cyan") .. string.sub(line, 2))
    elseif string.match(line, "^Mungkin maksud Anda") or string.match(line, "^Did you mean") then
      print(paint(line, "yellow"))
    elseif string.match(line, "^Maaf,") or string.match(line, "^Sorry,") then
      print(paint(line, "red"))
    else
      print(line)
    end
  end
end

local function default_filename(prefix)
  return prefix .. os.date("%Y%m%d-%H%M%S") .. ".md"
end

local function ensure_parent_dir(path)
  local dir = string.match(path, "^(.*)/[^/]+$")
  if dir == nil or dir == "" then return end
  local escaped = string.gsub(dir, "'", "'\\''")
  os.execute("mkdir -p '" .. escaped .. "' 2>/dev/null")
end

local function write_transcript(path)
  if #history == 0 then
    return nil, "Belum ada obrolan yang bisa disimpan."
  end
  if not string.match(path, "%.[%w]+$") then
    path = path .. ".md"
  end
  ensure_parent_dir(path)
  local file, err = io.open(path, "w")
  if file == nil then
    return nil, "Gagal menulis " .. path .. ": " .. tostring(err)
  end

  local is_text = string.match(string.lower(path), "%.txt$") ~= nil
  if is_text then
    file:write("doc-playforge-bot\n")
    file:write("Sesi dimulai: " .. started_at .. "\n")
    file:write(string.rep("=", 54) .. "\n\n")
    for _, entry in ipairs(history) do
      file:write("[" .. entry.time .. "] Kamu: " .. entry.query .. "\n\n")
      file:write("Bot:\n" .. entry.answer .. "\n\n")
      file:write(string.rep("-", 54) .. "\n\n")
    end
  else
    file:write("# Obrolan doc-playforge-bot\n\n")
    file:write("- Sesi dimulai: " .. started_at .. "\n")
    file:write("- Jumlah pertanyaan: " .. #history .. "\n\n")
    for index, entry in ipairs(history) do
      file:write("## " .. index .. ". " .. entry.query .. "\n\n")
      file:write("_" .. entry.time .. "_\n\n")
      file:write(entry.answer .. "\n\n")
    end
  end
  file:close()
  return path
end

local function save_chat(kind, requested_path)
  local prefix = kind == "export" and "doc-playforge-export-" or "doc-playforge-chat-"
  local path = requested_path ~= "" and requested_path or default_filename(prefix)
  local saved, err = write_transcript(path)
  if saved then
    print(paint("✓ Obrolan tersimpan: ", "green") .. saved)
  else
    print(paint("✗ " .. err, "red"))
  end
end

local function print_history()
  if #history == 0 then
    print(paint("Riwayat masih kosong.", "dim"))
    return
  end
  print(paint("Riwayat pertanyaan:", "bold"))
  for index, entry in ipairs(history) do
    print("  " .. paint(tostring(index) .. ".", "cyan") .. " " .. entry.query ..
      paint("  (" .. entry.time .. ")", "dim"))
  end
end

local function handle_command(input)
  local command, rest = string.match(input, "^/(%S+)%s*(.-)%s*$")
  if command == nil then return false end
  command = string.lower(command)
  rest = trim(rest)

  if command == "help" or command == "bantuan" then
    print_help()
  elseif command == "lang" or command == "language" or command == "bahasa" then
    local next_locale = string.lower(rest)
    if next_locale == "id" or next_locale == "en" then
      Bot.set_locale(next_locale)
      if next_locale == "en" then
        print(paint("✓ Language switched to English (global).", "green"))
      else
        print(paint("✓ Bahasa diganti ke Bahasa Indonesia.", "green"))
      end
    else
      print("Penggunaan: /lang id atau /lang en (sekarang: " .. Bot.locale() .. ")")
    end
  elseif command == "history" or command == "riwayat" then
    print_history()
  elseif command == "save" or command == "simpan" then
    save_chat("save", rest)
  elseif command == "export" or command == "ekspor" then
    save_chat("export", rest)
  elseif command == "color" or command == "warna" then
    if rest == "on" then
      use_color = true
      print(paint("✓ Warna dinyalakan.", "green"))
    elseif rest == "off" then
      use_color = false
      print("✓ Warna dimatikan.")
    else
      print("Penggunaan: /color on atau /color off")
    end
  elseif command == "autosave" then
    if rest == "on" then
      autosave = true
      print(paint("✓ Autosave dinyalakan.", "green"))
    elseif rest == "off" then
      autosave = false
      print("✓ Autosave dimatikan.")
    else
      print("Penggunaan: /autosave on atau /autosave off")
    end
  elseif command == "clear" or command == "bersihkan" then
    io.write(ESC .. "[2J" .. ESC .. "[H")
    print_banner()
  elseif command == "reset" then
    history = {}
    print(paint("✓ Riwayat sesi dihapus.", "yellow"))
  elseif command == "exit" or command == "quit" or command == "keluar" then
    return "exit"
  else
    print(paint("Perintah tidak dikenal: /" .. command, "red"))
    print("Ketik /help untuk melihat perintah.")
  end
  print()
  return true
end

print_banner()

while true do
  io.write(paint("Kamu ❯ ", "magenta"))
  io.flush()
  local query = io.read("*l")
  if query == nil then
    print()
    break
  end
  query = trim(query)
  local normalized = string.lower(query)
  if normalized == "keluar" or normalized == "exit" or normalized == "quit" then
    break
  elseif query ~= "" then
    local handled = handle_command(query)
    if handled == "exit" then
      break
    elseif not handled then
      local answer = Bot.ask(query)
      history[#history + 1] = {
        time = os.date("%Y-%m-%d %H:%M:%S"),
        query = query,
        answer = answer,
      }
      print(paint("Bot ❯", "teal"))
      format_answer(answer)
      print()
    end
  end
end

if autosave and #history > 0 then
  save_chat("save", "")
end

print(paint("Sampai jumpa! 👋", "teal"))
