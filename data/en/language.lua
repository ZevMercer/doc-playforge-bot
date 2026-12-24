-- English language pack for doc-playforge-bot.
return {
  code = "en",
  name = "English",
  stem = "en",
  stopwords = {
    how = true, what = true, why = true, when = true, where = true,
    which = true, can = true, could = true, ["do"] = true,
    does = true, did = true, is = true, are = true, was = true,
    were = true, be = true, been = true, being = true, the = true,
    a = true, an = true, to = true, of = true, ["in"] = true,
    on = true, at = true, ["for"] = true, with = true, without = true,
    from = true, by = true, ["and"] = true, ["or"] = true, but = true,
    ["if"] = true, ["then"] = true, than = true, this = true,
    that = true, these = true, those = true, it = true, its = true,
    i = true, me = true, my = true, you = true, your = true,
    we = true, our = true, they = true, them = true, please = true,
    just = true, make = true, making = true, use = true, using = true,
    used = true, want = true, need = true, way = true, ways = true,
  },
  generic_terms = {
    player = true, object = true, scene = true, script = true,
    game = true, enemy = true, hero = true,
  },
  out_of_scope_terms = {
    python = true, javascript = true, typescript = true, html = true,
    css = true, kotlin = true, java = true, unity = true, godot = true,
    recipe = true, cook = true, cooking = true, food = true, president = true, football = true, soccer = true,
    bitcoin = true, crypto = true, story = true, fairytale = true, weather = true,
  },
  messages = {
    out_of_scope = "Sorry, I only help with the Play Forge Script API. " ..
      "Please ask about creating, changing, explaining, or fixing a Play Forge script.",
    not_found = "Sorry, I could not find matching documentation. " ..
      "Try asking about jumping, joystick movement, coins, the camera, or saving a score.",
    maybe = "Did you mean: ",
    related = "Related topics:",
  },
}
