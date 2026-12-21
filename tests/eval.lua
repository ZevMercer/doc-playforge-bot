-- Evaluasi otomatis lua-doc-bot.
-- Jalankan dari root project: lua5.4 tests/eval.lua

package.path = "./?.lua;./?/init.lua;" .. package.path

local Bot = require("bot")
local test_cases = dofile("tests/test_cases.lua")

Bot.init(".")

local passed = 0

for index, test_case in ipairs(test_cases) do
  local results = Bot.search(test_case.query)
  local best = results[1]
  local actual_id = best and best.id or "(tidak ada hasil)"
  local score = best and best.score or 0
  local ok = actual_id == test_case.expect_id

  if ok then
    passed = passed + 1
  end

  print(string.format(
    "[%s] #%d query=%q expect=%s actual=%s score=%.2f",
    ok and "PASS" or "FAIL",
    index,
    test_case.query,
    test_case.expect_id,
    actual_id,
    score
  ))
end

local total = #test_cases
local accuracy = total > 0 and (passed / total * 100) or 0
print(string.format("Akurasi: %d/%d (%.2f%%)", passed, total, accuracy))

if passed ~= total then
  os.exit(1)
end
