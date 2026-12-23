-- Mesin pencarian TF-IDF sederhana.
-- Kecocokan pada question diberi bobot jauh lebih tinggi daripada answer.

local Engine = {}
Engine.__index = Engine

local function count_tokens(tokens)
  local counts = {}
  for _, token in ipairs(tokens or {}) do
    counts[token] = (counts[token] or 0) + 1
  end
  return counts
end

function Engine.new(nlu)
  local self = setmetatable({}, Engine)
  self.nlu = nlu
  self.dataset = {}
  self.documents = {}
  self.idf = {}
  self.vocab = {}
  self.vocab_list = {}
  return self
end

function Engine:add_vocab(term)
  if term ~= "" and not self.vocab[term] then
    self.vocab[term] = true
    self.vocab_list[#self.vocab_list + 1] = term
  end
end

-- train(dataset_list, vocab_list)
-- vocab_list opsional: kosakata tambahan, misalnya dari sinonim.
function Engine:train(dataset_list, vocab_list)
  self.dataset = dataset_list or {}
  self.documents = {}
  self.idf = {}
  self.vocab = {}
  self.vocab_list = {}

  local document_frequency = {}

  for index, item in ipairs(self.dataset) do
    local question_tokens = self.nlu:tokenize(item.question)
    local answer_tokens = self.nlu:tokenize(item.answer)
    local question_counts = count_tokens(question_tokens)
    local answer_counts = count_tokens(answer_tokens)

    local id_counts = {}
    for term in string.gmatch(string.lower(item.id or ""), "[^_]+") do
      id_counts[term] = true
    end

    self.documents[index] = {
      id = item.id,
      question = item.question,
      answer = item.answer,
      question_counts = question_counts,
      answer_counts = answer_counts,
      id_counts = id_counts,
    }

    local seen_in_question = {}
    for term in pairs(question_counts) do
      seen_in_question[term] = true
      self:add_vocab(term)
    end
    for term in pairs(answer_counts) do
      self:add_vocab(term)
    end
    for term in pairs(seen_in_question) do
      document_frequency[term] = (document_frequency[term] or 0) + 1
    end
  end

  for _, term in ipairs(vocab_list or {}) do
    self:add_vocab(string.lower(tostring(term)))
  end

  local total_documents = math.max(#self.dataset, 1)
  for term in pairs(self.vocab) do
    local df = document_frequency[term] or 0
    -- IDF halus: istilah langka pada question mendapat bobot lebih besar.
    self.idf[term] = math.log((total_documents + 1) / (df + 1)) + 1
  end

  return self
end

-- search(query_tokens)
-- query_tokens adalah array { term = "...", weight = 1.0 } dari NLU:process().
function Engine:search(query_tokens)
  local results = {}

  for _, document in ipairs(self.documents) do
    local score = 0

    for _, query_token in ipairs(query_tokens or {}) do
      local term = query_token.term
      local query_weight = query_token.weight or 1.0
      local idf = self.idf[term] or 1.0

      local question_tf = document.question_counts[term] or 0
      if question_tf > 0 then
        -- Bobot tinggi untuk kecocokan pertanyaan dokumentasi.
        score = score + query_weight * (4.0 + idf) * (1 + math.log(question_tf))
      end

      local answer_tf = document.answer_counts[term] or 0
      if answer_tf > 0 then
        -- Bobot rendah untuk kecocokan isi jawaban/kode.
        score = score + query_weight * (0.75 + idf * 0.35) * (1 + math.log(answer_tf))
      end

      -- Nama topik/API yang persis disebut user adalah sinyal kuat.
      if document.id_counts[term] then
        score = score + query_weight * 6.0
      end
      if term == string.gsub(string.lower(document.id or ""), "_", "") then
        score = score + query_weight * 18.0
      end
    end

    -- Normalisasi agar confidence gate tetap bermakna ketika sinonim
    -- menghasilkan banyak token ekspansi.
    score = score / math.sqrt(math.max(1, #(query_tokens or {})))

    if score > 0 then
      results[#results + 1] = {
        id = document.id,
        question = document.question,
        answer = document.answer,
        score = score,
      }
    end
  end

  table.sort(results, function(a, b)
    if a.score == b.score then
      return a.id < b.id
    end
    return a.score > b.score
  end)

  return results
end

return Engine
