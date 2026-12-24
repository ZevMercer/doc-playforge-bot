-- Evaluasi otomatis doc-playforge-bot untuk pack ID dan EN.
-- Jalankan dari root project:
--   lua5.4 tests/eval.lua       -- ID + EN
--   lua5.4 tests/eval.lua id    -- Bahasa Indonesia saja
--   lua5.4 tests/eval.lua en    -- English saja

package.path = "./?.lua;./?/init.lua;" .. package.path

local Bot = require("bot")

local suites = {
  { locale = "id", label = "Bahasa Indonesia", path = "tests/test_cases.lua" },
  { locale = "en", label = "English", path = "tests/test_cases_en.lua" },
}

local requested = arg and arg[1] and string.lower(arg[1]) or nil
local total_passed = 0
local total_cases = 0
local all_ok = true

for _, suite in ipairs(suites) do
  if requested == nil or requested == suite.locale then
    local test_cases = dofile(suite.path)
    Bot.init(".", suite.locale)
    local passed = 0

    print(string.format("== %s (%s) ==", suite.label, suite.locale))
    for index, test_case in ipairs(test_cases) do
      local results = Bot.search(test_case.query)
      local best = results[1]
      local actual_id = best and best.id or "(no result)"
      local score = best and best.score or 0
      local ok = actual_id == test_case.expect_id
      if test_case.expect_id == "out_of_scope" then
        local answer = Bot.ask(test_case.query)
        ok = answer:find("Play Forge Script API", 1, true) ~= nil
          and (answer:find("only help", 1, true) ~= nil
            or answer:find("hanya membantu", 1, true) ~= nil)
        actual_id = ok and "out_of_scope" or actual_id
      end
      if ok then passed = passed + 1 end
      print(string.format(
        "[%s] #%d query=%q expect=%s actual=%s score=%.2f",
        ok and "PASS" or "FAIL", index, test_case.query,
        test_case.expect_id, actual_id, score
      ))
    end

    local total = #test_cases
    local accuracy = total > 0 and (passed / total * 100) or 0
    print(string.format("Akurasi %s: %d/%d (%.2f%%)", suite.locale, passed, total, accuracy))
    total_passed = total_passed + passed
    total_cases = total_cases + total
    if passed ~= total then all_ok = false end
  end
end

if requested ~= nil and requested ~= "id" and requested ~= "en" then
  print("Locale tidak dikenal: " .. requested .. " (pakai id atau en)")
  os.exit(2)
end

if total_cases > 0 then
  print(string.format("Akurasi total: %d/%d (%.2f%%)",
    total_passed, total_cases, total_passed / total_cases * 100))
end

if not all_ok then
  os.exit(1)
end
