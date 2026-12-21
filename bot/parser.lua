-- Parser JSONL sederhana tanpa library eksternal.
-- Setiap baris dataset berbentuk:
-- {"id":"...","prompt":"...","completion":"..."}
-- Hasilnya dinormalisasi menjadi { id = ..., question = ..., answer = ... }.

local Parser = {}

local function parse_json_string(text, start_pos)
  -- start_pos menunjuk karakter setelah tanda kutip pembuka.
  local out = {}
  local i = start_pos

  while i <= #text do
    local ch = string.sub(text, i, i)

    if ch == '"' then
      return table.concat(out), i + 1
    elseif ch == "\\" then
      local esc = string.sub(text, i + 1, i + 1)
      if esc == "n" then
        out[#out + 1] = "\n"
        i = i + 2
      elseif esc == "r" then
        out[#out + 1] = "\r"
        i = i + 2
      elseif esc == "t" then
        out[#out + 1] = "\t"
        i = i + 2
      elseif esc == "b" then
        out[#out + 1] = "\b"
        i = i + 2
      elseif esc == "f" then
        out[#out + 1] = "\f"
        i = i + 2
      elseif esc == '"' then
        out[#out + 1] = '"'
        i = i + 2
      elseif esc == "\\" then
        out[#out + 1] = "\\"
        i = i + 2
      elseif esc == "/" then
        out[#out + 1] = "/"
        i = i + 2
      elseif esc == "u" then
        -- Dukungan dasar \uXXXX untuk codepoint BMP.
        local hex = string.sub(text, i + 2, i + 5)
        local code = tonumber(hex, 16)
        if code == nil then
          error("Escape unicode tidak valid pada JSONL")
        elseif code < 128 then
          out[#out + 1] = string.char(code)
        elseif code < 2048 then
          out[#out + 1] = string.char(
            192 + math.floor(code / 64),
            128 + (code % 64)
          )
        else
          out[#out + 1] = string.char(
            224 + math.floor(code / 4096),
            128 + (math.floor(code / 64) % 64),
            128 + (code % 64)
          )
        end
        i = i + 6
      else
        error("Escape JSON tidak dikenal: \\" .. esc)
      end
    else
      out[#out + 1] = ch
      i = i + 1
    end
  end

  error("String JSON tidak ditutup")
end

local function extract_string_field(line, field)
  local pattern = '"' .. field .. '"%s*:%s*"'
  local _, finish = string.find(line, pattern)
  if finish == nil then
    return nil
  end
  local value = parse_json_string(line, finish + 1)
  return value
end

function Parser.parse_line(line)
  if line == nil or string.match(line, "^%s*$") then
    return nil
  end

  local id = extract_string_field(line, "id")
  local prompt = extract_string_field(line, "prompt")
  local completion = extract_string_field(line, "completion")

  if id == nil or prompt == nil or completion == nil then
    error("Baris JSONL wajib memiliki id, prompt, dan completion: " .. line)
  end

  return {
    id = id,
    question = prompt,
    answer = completion,
  }
end

function Parser.load_jsonl(path)
  local file, err = io.open(path, "r")
  if file == nil then
    error("Tidak bisa membuka dataset " .. tostring(path) .. ": " .. tostring(err))
  end

  local dataset = {}
  for line in file:lines() do
    local item = Parser.parse_line(line)
    if item ~= nil then
      dataset[#dataset + 1] = item
    end
  end
  file:close()

  return dataset
end

return Parser
