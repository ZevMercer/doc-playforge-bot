-- lua-doc-bot: mesin pencarian dokumentasi API offline berbasis Lua murni.
--
-- Contoh pemakaian:
--   local Bot = require("bot")
--   Bot.init(".", "id") -- Bahasa Indonesia
--   Bot.init(".", "en") -- English/global
--   print(Bot.ask("gimana cara lompat?"))
--
-- Di Android, base_path dapat diarahkan ke folder hasil ekstraksi assets,
-- misalnya Bot.init("assets/lua-doc-bot").

local Bot = {}

local parser = nil
local nlu = nil
local engine = nil
local initialized = false
local current_base_path = "."
local current_locale = "id"
local language = nil

local function join_path(base_path, relative_path)
  if base_path == nil or base_path == "" or base_path == "." then
    return relative_path
  end
  local last_char = string.sub(base_path, -1)
  if last_char == "/" or last_char == "\\" then
    return base_path .. relative_path
  end
  return base_path .. "/" .. relative_path
end

local function load_lua_file(path)
  local chunk, err = loadfile(path)
  if chunk == nil then
    error("Tidak bisa memuat " .. tostring(path) .. ": " .. tostring(err))
  end
  return chunk()
end

local function normalize_locale(locale)
  locale = string.lower(tostring(locale or "id"))
  if locale == "en" or locale == "english" or locale == "global" then
    return "en"
  end
  return "id"
end

function Bot.init(base_path, locale)
  base_path = base_path or "."
  locale = normalize_locale(locale)

  local Parser = load_lua_file(join_path(base_path, "bot/parser.lua"))
  local NLU = load_lua_file(join_path(base_path, "bot/nlu.lua"))
  local Engine = load_lua_file(join_path(base_path, "bot/engine.lua"))
  local pack_path = "data/" .. locale .. "/"
  local synonyms = load_lua_file(join_path(base_path, pack_path .. "synonyms.lua"))
  local pack_language = load_lua_file(join_path(base_path, pack_path .. "language.lua"))
  local dataset = Parser.load_jsonl(join_path(base_path, pack_path .. "dataset.jsonl"))

  parser = Parser
  nlu = NLU.new(synonyms, pack_language)
  engine = Engine.new(nlu)

  local synonym_vocab = {}
  for word, expansions in pairs(synonyms) do
    synonym_vocab[#synonym_vocab + 1] = word
    for _, expansion in ipairs(expansions) do
      synonym_vocab[#synonym_vocab + 1] = expansion
    end
  end

  engine:train(dataset, synonym_vocab)
  nlu:set_vocab(engine.vocab_list)
  current_base_path = base_path
  current_locale = locale
  language = pack_language
  initialized = true

  return Bot
end

local function ensure_initialized()
  if not initialized then
    Bot.init(".", "id")
  end
end

function Bot.locale()
  ensure_initialized()
  return current_locale
end

function Bot.set_locale(locale)
  ensure_initialized()
  return Bot.init(current_base_path, locale)
end

-- Mengembalikan hasil pencarian mentah untuk kebutuhan debugging/evaluasi.
function Bot.search(query)
  ensure_initialized()
  local query_tokens = nlu:process(query)
  return engine:search(query_tokens), query_tokens
end


local function is_out_of_scope(query)
  ensure_initialized()
  local text = string.lower(tostring(query or ""))
  if string.find(text, "play forge", 1, true)
      or string.find(text, "script", 1, true)
      or string.find(text, "lua", 1, true)
      or string.find(text, "api", 1, true) then
    return false
  end
  for term in string.gmatch(text, "%a+") do
    if language.out_of_scope_terms and language.out_of_scope_terms[term] then
      return true
    end
  end
  return false
end

function Bot.ask(query)
  if is_out_of_scope(query) then
    return language.messages.out_of_scope
  end

  local results = Bot.search(query)
  local best = results[1]

  if best == nil or best.score < 3.0 then
    return language.messages.not_found
  end

  if best.score < 8.0 then
    return language.messages.maybe .. best.question .. "\n\n" .. best.answer
  end

  local response = best.answer
  local suggestions = {}
  for i = 2, math.min(#results, 4) do
    if results[i].score >= 3.0 then
      suggestions[#suggestions + 1] = "- " .. results[i].question
    end
  end

  if #suggestions > 0 then
    response = response .. "\n\n" .. language.messages.related .. "\n" .. table.concat(suggestions, "\n")
  end

  return response
end

-- Akses internal untuk pengujian dan integrasi lanjutan.
function Bot._debug()
  ensure_initialized()
  return {
    parser = parser,
    nlu = nlu,
    engine = engine,
    locale = current_locale,
    language = language,
  }
end

return Bot
