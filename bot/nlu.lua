-- NLU ringan: tokenisasi, stopword, koreksi typo, dan ekspansi sinonim.
-- Kompatibel Lua 5.1 / LuaJ dan Lua 5.4, tanpa library eksternal.

local NLU = {}
NLU.__index = NLU

local STOPWORDS = {
  cara = true,
  gimana = true,
  bagaimana = true,
  bikin = true,
  buat = true,
  fungsi = true,
  untuk = true,
  yang = true,
  di = true,
  ke = true,
  dari = true,
  apa = true,
  itu = true,
  dong = true,
  aja = true,
  pas = true,
  biar = true,
  ga = true,
  nggak = true,
  sama = true,
  terus = true,
  lagi = true,
  udah = true,
  sudah = true,
  pakai = true,
  memakai = true,
  menggunakan = true,
  ini = true,
  ada = true,
  dan = true,
  atau = true,
  dengan = true,
  pada = true,
  juga = true,
  jangan = true,
  tanpa = true,
  lebih = true,
  hari = true,
  sebelum = true,
  sesudah = true,
  ketika = true,
  saat = true,
  kalau = true,
  jadi = true,
  tapi = true,
  karena = true,
  tentang = true,
  seperti = true,
  hanya = true,
  saja = true,
  bisa = true,
  belum = true,
}

local function add_weight(map, term, weight)
  if term == nil or term == "" or STOPWORDS[term] then
    return
  end
  if map[term] == nil or weight > map[term] then
    map[term] = weight
  end
end

local function stem_indonesian(token)
  if #token < 6 or string.find(token, "[:_]") then
    return token
  end

  local stem = token
  stem = string.gsub(stem, "nya$", "")
  stem = string.gsub(stem, "lah$", "")
  stem = string.gsub(stem, "kah$", "")

  local prefixes = {
    "meng", "meny", "men", "mem", "ber", "ter", "per", "me", "di", "ke", "se", "pe",
  }
  for _, prefix in ipairs(prefixes) do
    if string.sub(stem, 1, #prefix) == prefix and #stem - #prefix >= 4 then
      stem = string.sub(stem, #prefix + 1)
      break
    end
  end

  if #stem >= 6 then
    stem = string.gsub(stem, "kan$", "")
    stem = string.gsub(stem, "an$", "")
    stem = string.gsub(stem, "i$", "")
  end

  if #stem >= 4 then
    return stem
  end
  return token
end

function NLU.tokenize(text)
  local raw = tostring(text or "")
  local joined_camel = {}
  for word in string.gmatch(raw, "[%a_][%w_:]*") do
    if string.find(word, "[%l][%u]") then
      joined_camel[#joined_camel + 1] = string.lower(word)
    end
  end

  -- Pisahkan camelCase agar applyImpulse juga terbaca apply + impulse,
  -- dan isGrounded juga terbaca is + grounded.
  raw = string.gsub(raw, "([%l%d])([%u])", "%1 %2")
  raw = string.gsub(raw, "([%u]+)([%u][%l])", "%1 %2")

  local normalized = string.lower(raw)
  -- Pertahankan huruf, angka, underscore, dan titik dua untuk nama API
  -- seperti pf.object, self:isgrounded, dan apply_impulse.
  normalized = string.gsub(normalized, "[^%w_:]", " ")

  local tokens = {}
  local seen = {}
  local function push(token)
    token = string.gsub(token, "^:+", "")
    token = string.gsub(token, ":+$", "")
    if token ~= "" and not STOPWORDS[token] and not seen[token] then
      seen[token] = true
      tokens[#tokens + 1] = token
    end
  end

  for token in string.gmatch(normalized, "%S+") do
    push(token)
    push(stem_indonesian(token))

    -- Tambahkan bagian nama API: self:isgrounded -> self, isgrounded.
    for part in string.gmatch(token, "[^:_]+") do
      if part ~= token then
        push(part)
        push(stem_indonesian(part))
      end
    end
  end

  for _, token in ipairs(joined_camel) do
    push(token)
  end
  return tokens
end

function NLU.levenshtein(a, b)
  if a == b then
    return 0
  end

  local len_a = #a
  local len_b = #b
  if len_a == 0 then return len_b end
  if len_b == 0 then return len_a end

  local previous = {}
  local current = {}
  for j = 0, len_b do
    previous[j] = j
  end

  for i = 1, len_a do
    current[0] = i
    local char_a = string.sub(a, i, i)
    for j = 1, len_b do
      local cost = (char_a == string.sub(b, j, j)) and 0 or 1
      local deletion = previous[j] + 1
      local insertion = current[j - 1] + 1
      local substitution = previous[j - 1] + cost
      current[j] = math.min(deletion, insertion, substitution)
    end
    previous, current = current, previous
  end

  return previous[len_b]
end

function NLU.new(synonyms)
  local self = setmetatable({}, NLU)
  self.synonyms = synonyms or {}
  self.vocab = {}
  self.vocab_list = {}

  -- Kosakata awal berasal dari sinonim. Bot.init menambahkan kosakata dataset.
  for word, expansions in pairs(self.synonyms) do
    self:add_vocab(word)
    for _, expansion in ipairs(expansions) do
      self:add_vocab(expansion)
    end
  end

  return self
end

function NLU:add_vocab(term)
  term = string.lower(tostring(term or ""))
  if term ~= "" and not STOPWORDS[term] and not self.vocab[term] then
    self.vocab[term] = true
    self.vocab_list[#self.vocab_list + 1] = term
  end
end

function NLU:set_vocab(vocab_list)
  for _, term in ipairs(vocab_list or {}) do
    self:add_vocab(term)
  end
end

function NLU:correct_typo(token)
  if self.vocab[token] or #token < 4 then
    return token
  end

  local max_distance = (#token >= 8) and 2 or 1
  local best_term = nil
  local best_distance = max_distance + 1

  for _, candidate in ipairs(self.vocab_list) do
    if math.abs(#candidate - #token) <= max_distance then
      local distance = NLU.levenshtein(token, candidate)
      if distance < best_distance then
        best_distance = distance
        best_term = candidate
        if distance == 1 and max_distance == 1 then
          break
        end
      end
    end
  end

  if best_term ~= nil and best_distance <= max_distance then
    return best_term
  end
  return token
end

local GENERIC_TERMS = {
  player = true,
  object = true,
  scene = true,
  script = true,
  game = true,
  musuh = true,
  hero = true,
}

function NLU:process(query)
  local weighted = {}
  local tokens = NLU.tokenize(query)

  for _, raw_token in ipairs(tokens) do
    local token = self:correct_typo(raw_token)
    add_weight(weighted, token, GENERIC_TERMS[token] and 0.35 or 1.0)

    local expansions = self.synonyms[token]
    if expansions ~= nil then
      for _, expansion in ipairs(expansions) do
        add_weight(weighted, expansion, 0.75)
      end
    end

    -- Ekspansi dua arah: bila user memakai istilah teknis, tambahkan
    -- kata awam dan sinonim lain yang menunjuk istilah tersebut.
    for word, values in pairs(self.synonyms) do
      for _, value in ipairs(values) do
        if value == token then
          add_weight(weighted, word, 0.75)
          for _, sibling in ipairs(values) do
            if sibling ~= token then
              add_weight(weighted, sibling, 0.75)
            end
          end
          break
        end
      end
    end
  end

  local result = {}
  for term, weight in pairs(weighted) do
    result[#result + 1] = { term = term, weight = weight }
  end
  table.sort(result, function(a, b)
    if a.weight == b.weight then
      return a.term < b.term
    end
    return a.weight > b.weight
  end)

  return result
end

return NLU
