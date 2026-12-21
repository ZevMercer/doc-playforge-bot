-- Chat interaktif sederhana untuk pengujian manual.
-- Jalankan dari root project: lua5.4 tests/cli_chat.lua
-- Ketik "keluar", "exit", atau "quit" untuk berhenti.

package.path = "./?.lua;./?/init.lua;" .. package.path

local Bot = require("bot")
Bot.init(".")

print("lua-doc-bot siap. Tanya tentang dokumentasi API, atau ketik 'keluar'.")
while true do
  io.write("> ")
  io.flush()

  local query = io.read("*l")
  if query == nil then
    print()
    break
  end

  local normalized = string.lower(query)
  if normalized == "keluar" or normalized == "exit" or normalized == "quit" then
    print("Sampai jumpa!")
    break
  elseif string.match(query, "%S") then
    print(Bot.ask(query))
    print()
  end
end
