-- OpenSAK Macro
-- Name: Translate hints
-- Author: AgreeDK
-- Version: 0.1
-- Requires-API: 5
-- Description: Translates the hints of the caches in the active filter into your language with an AI chat (Claude, ChatGPT, Le Chat or your own); the originals are kept and can be put back
-- Permissions: write, open
-- Headless: no
--
-- Works on the active filter: the caches you see in the list. Filter first,
-- e.g. one cache type at a time, then run the macro.
--
-- The macro collects the hints, builds a prompt with all of them and puts it
-- on the clipboard. A page opens in your browser with a button to the AI
-- chat you chose; paste the prompt there (Ctrl+V, Cmd+V on a Mac) if it
-- isn't filled in already. Copy the AI's whole answer, paste it into the
-- OpenSAK window and press Save. Many hints are sent in a few rounds.
--
-- The translation replaces the hint, so it shows everywhere the hint is
-- used: the detail panel, GPS and file exports and other macros. The
-- original is kept in the custom field hint_original. Run the macro with
-- Shift held to choose "Put the original hints back".
--
-- An import replaces the hint with the original again (unless the cache is
-- locked); just run the macro again. Hints already translated into the
-- chosen language are skipped, and a hint already in that language is left
-- as it is.
--
-- The macro itself contacts no web site and sends nothing anywhere: the
-- hints only leave your computer when you paste them into the AI chat.

-- ── Settings ────────────────────────────────────────────────────────────────

-- The AI chats to choose from. `url` is the page the button opens; with
-- `prefill = true` the prompt is added to it as ?q=..., so the chat opens
-- with the prompt filled in. "Other" in the form takes any URL, and
-- {prompt} in it is replaced by the prompt.
local AIS = {
    { name = "Claude",            url = "https://claude.ai/new",        prefill = true },
    { name = "ChatGPT",           url = "https://chatgpt.com/",         prefill = true },
    { name = "Le Chat (Mistral)", url = "https://chat.mistral.ai/chat", prefill = true },
}
local OTHER = "Other (my own URL)"

-- Offered in the form; you can also type any other language there.
local LANGUAGES = {
    "English", "Czech", "Danish", "Dutch", "French", "German", "Italian",
    "Norwegian", "Polish", "Portuguese", "Spanish", "Swedish",
}

-- One round sends at most this many hints / characters of hint text, so
-- the AI's answer stays complete. Hints that don't fit go in the next round.
local MAX_HINTS_PER_ROUND = 80
local MAX_CHARS_PER_ROUND = 6000
-- A longer prompt doesn't fit in a link; then the chat opens empty and you
-- paste the prompt from the clipboard.
local MAX_LINK_CHARS = 7000
-- opensak.open() works at most 5 times per run.
local MAX_PAGES = 5

-- The custom fields the macro keeps its data in.
local F_ORIGINAL = "hint_original"      -- the hint before translation
local F_TRANSLATED = "hint_translated"  -- the translation the macro wrote
local F_LANGUAGE = "hint_language"      -- the language it was translated into

local TITLE = "Translate hints"
local MODE_TRANSLATE = "Translate the hints"
local MODE_RESTORE = "Put the original hints back"

-- ── Helpers ─────────────────────────────────────────────────────────────────

local function trim(s)
    return opensak.text.trim(s or "")
end

local function plural(n, one, many)
    return string.format("%d %s", n, n == 1 and one or (many or one .. "s"))
end

-- Whether the cache's hint is a translation this macro wrote.
local function is_translated(c)
    local cu = c.custom or {}
    local t = cu[F_TRANSLATED]
    return type(t) == "string" and t ~= "" and c.hint == t
end

-- ── Which AI, which language, what to do ────────────────────────────────────

local saved = opensak.settings.load()
local names = {}
for _, a in ipairs(AIS) do names[#names + 1] = a.name end
names[#names + 1] = OTHER

local function known(name)
    for _, n in ipairs(names) do if n == name then return true end end
    return false
end

local mode = MODE_TRANSLATE
local shift = opensak.shift_key()
if not (saved.ai and known(saved.ai) and saved.language and saved.dont_ask) or shift then
    local values = opensak.form{
        title = TITLE,
        fields = {
            { type = "label", label = string.format(
                "Works on the active filter: <b>%s</b>.", plural(opensak.count(), "cache")) },
            { type = "radio", id = "mode", label = "What to do",
              options = { MODE_TRANSLATE, MODE_RESTORE }, default = MODE_TRANSLATE,
              on_change = function(f, value)
                  local on = value == MODE_TRANSLATE
                  for _, id in ipairs({ "ai", "url", "language", "dont_ask" }) do
                      f:set_enabled(id, on)
                  end
              end },
            { type = "separator" },
            { type = "choice", id = "ai", label = "AI chat", options = names,
              default = known(saved.ai) and saved.ai or names[1],
              on_change = function(f, value) f:set_visible("url", value == OTHER) end },
            { type = "text", id = "url", label = "URL",
              default = saved.url or "",
              placeholder = "https://… ({prompt} is replaced by the prompt)",
              visible = saved.ai == OTHER },
            { type = "choice", id = "language", label = "Translate into",
              options = LANGUAGES, editable = true,
              default = saved.language or "English" },
            { type = "checkbox", id = "dont_ask",
              label = "Don't ask again (hold Shift when starting the macro to change this)",
              default = saved.dont_ask or false },
        },
        validate = function(f)
            if f:get("mode") ~= MODE_TRANSLATE then return end
            if f:get("ai") == OTHER and not trim(f:get("url")):match("^https?://") then
                return "Enter the URL of the AI chat, starting with https://"
            end
            if trim(f:get("language")) == "" then
                return "Enter the language to translate into."
            end
        end,
    }
    if not values then return end
    mode = values.mode
    if mode == MODE_TRANSLATE then
        saved = {
            ai = values.ai,
            url = trim(values.url),
            language = trim(values.language),
            dont_ask = values.dont_ask,
        }
        opensak.settings.save(saved)
    end
end

-- ── Put the originals back ──────────────────────────────────────────────────

if mode == MODE_RESTORE then
    local back = {}
    for c in opensak.caches{ fields = { "hint", "custom" } } do
        local original = (c.custom or {})[F_ORIGINAL]
        if is_translated(c) and type(original) == "string" and original ~= "" then
            back[#back + 1] = { code = c.code, original = original }
        end
    end
    if #back == 0 then
        opensak.message("Active filter: no translated hints to put back.", TITLE)
        return
    end
    if not opensak.confirm(string.format(
            "Active filter: put the original hint back on %s?", plural(#back, "cache"))) then
        return
    end
    opensak.transaction(function()
        for _, b in ipairs(back) do
            opensak.update(b.code, { hint = b.original, custom = {
                [F_ORIGINAL] = false, [F_TRANSLATED] = false, [F_LANGUAGE] = false } })
        end
    end)
    opensak.refresh()
    opensak.message(string.format("Active filter: the original hint is back on %s.",
        plural(#back, "cache")), TITLE)
    return
end

-- ── Find the hints to translate ─────────────────────────────────────────────

local language = saved.language
local todo, done_before, no_hint = {}, 0, 0

for c in opensak.caches{ fields = { "hint", "custom" } } do
    if trim(c.hint) == "" then
        no_hint = no_hint + 1
    elseif is_translated(c) then
        local cu = c.custom or {}
        if trim(cu[F_LANGUAGE]):lower() == language:lower() then
            done_before = done_before + 1
        elseif type(cu[F_ORIGINAL]) == "string" and cu[F_ORIGINAL] ~= "" then
            -- translated into another language before: start from the original
            todo[#todo + 1] = { code = c.code, source = cu[F_ORIGINAL] }
        else
            todo[#todo + 1] = { code = c.code, source = c.hint }
        end
    else
        -- never translated, or an import brought the original back
        todo[#todo + 1] = { code = c.code, source = c.hint }
    end
end

local skipped = {}
if done_before > 0 then
    skipped[#skipped + 1] = string.format("%s already translated into %s",
        plural(done_before, "hint"), language)
end
if no_hint > 0 then
    skipped[#skipped + 1] = string.format("%s without a hint", plural(no_hint, "cache"))
end
local skipped_text = #skipped > 0 and ("\n(" .. table.concat(skipped, ", ") .. ")") or ""

if #todo == 0 then
    opensak.message("Active filter: no hints to translate." .. skipped_text, TITLE)
    return
end

-- Split into rounds.
local rounds, round, chars = {}, {}, 0
for _, item in ipairs(todo) do
    if #round > 0 and (#round >= MAX_HINTS_PER_ROUND
            or chars + #item.source > MAX_CHARS_PER_ROUND) then
        rounds[#rounds + 1] = round
        round, chars = {}, 0
    end
    round[#round + 1] = item
    chars = chars + #item.source
end
rounds[#rounds + 1] = round

local ai
for _, a in ipairs(AIS) do
    if a.name == saved.ai then ai = a end
end
if not ai then
    ai = { name = "the AI chat", url = saved.url, prefill = false }
end

if not opensak.confirm(string.format(
        "Active filter: translate %s into %s with %s?%s\n\n%s",
        plural(#todo, "hint"), language, ai.name, skipped_text,
        #rounds == 1 and "All hints go in one prompt."
            or string.format("The hints go in %d prompts, one round at a time.", #rounds))) then
    return
end

-- Asks for the write permission once, before the first round.
for _, name in ipairs({ F_ORIGINAL, F_TRANSLATED, F_LANGUAGE }) do
    opensak.define_custom_field{ name = name, type = "string" }
end

-- ── The prompt ──────────────────────────────────────────────────────────────

local function make_prompt(items)
    local lines = {}
    local function add(s) lines[#lines + 1] = s or "" end
    add("Translate these geocache hints into " .. language .. ".")
    add("")
    add("The hints are in the JSON object below: geocache code -> hint. They can")
    add("be in any language, often mixed in the same list or even in one hint.")
    add("")
    add("Rules:")
    add("- Answer with ONE JSON object only: exactly the same codes as keys, the")
    add("  translated hint as each value. No other text, no explanations.")
    add("- If a hint is already in " .. language .. ", return it unchanged.")
    add("- If a hint gives the same text in several languages, keep only the")
    add("  " .. language .. " version.")
    add("- Keep numbers, coordinates, units, abbreviations and names (places,")
    add("  people, brands) as they are.")
    add("- Translate literally and keep it short, like a hint. Don't explain or")
    add("  add anything.")
    add("")
    add("{")
    for i, item in ipairs(items) do
        add(string.format("  %s: %s%s", opensak.json.encode(item.code),
            opensak.json.encode(item.source), i < #items and "," or ""))
    end
    add("}")
    return table.concat(lines, "\n")
end

-- The AI's answer: code -> translated hint, or nil and what is wrong.
local function read_answer(text, items)
    text = text or ""
    local first = text:find("{", 1, true)
    local last
    for i = #text, 1, -1 do
        if text:sub(i, i) == "}" then last = i break end
    end
    if not first or not last or last < first then
        return nil, "Paste the AI's whole answer: a JSON object { \"GC…\": \"…\", … }."
    end
    local ok, data = pcall(opensak.json.decode, text:sub(first, last))
    if not ok or type(data) ~= "table" then
        return nil, "The answer is not valid JSON. Ask the AI to answer with the JSON object only, then paste it again."
    end
    local result, found = {}, 0
    for _, item in ipairs(items) do
        local t = data[item.code]
        if type(t) == "string" and trim(t) ~= "" then
            result[item.code] = trim(t)
            found = found + 1
        end
    end
    if found == 0 then
        return nil, "The answer has none of the codes in this round. Did you paste the answer to this round's prompt?"
    end
    return result, found
end

-- ── The page with the button to the AI chat ─────────────────────────────────

local esc = opensak.html.escape
local pages_opened = 0

local function make_page(prompt, n, total)
    local link, prefilled, with_prompt = ai.url, false, nil
    if ai.url:find("{prompt}", 1, true) then
        with_prompt = ai.url:gsub("{prompt}", function() return opensak.text.url_encode(prompt) end)
    elseif ai.prefill then
        with_prompt = ai.url .. (ai.url:find("?", 1, true) and "&" or "?")
            .. "q=" .. opensak.text.url_encode(prompt)
    end
    if with_prompt and #with_prompt <= MAX_LINK_CHARS then
        link, prefilled = with_prompt, true
    elseif ai.url:find("{prompt}", 1, true) then
        link = ai.url:gsub("[?&][^?&]*{prompt}.*$", ""):gsub("{prompt}", "")
    end

    local body = string.format([[
<p class="lead">%sThe prompt is on the clipboard.
%s</p>
<p><a class="btn" href="%s" target="_blank" rel="noopener">Open %s</a>
<button class="btn ghost" type="button" onclick="copyPrompt()">Copy the prompt again</button>
<span id="copied"></span></p>
<p>When the AI has answered, copy its <b>whole answer</b> and paste it into the
OpenSAK window, then press <b>Save</b>.</p>
<h2>The prompt</h2>
<textarea id="prompt" readonly>%s</textarea>
<script>
function copyPrompt() {
  var t = document.getElementById("prompt");
  var done = function () { document.getElementById("copied").textContent = "Copied."; };
  if (navigator.clipboard && window.isSecureContext) {
    navigator.clipboard.writeText(t.value).then(done, function () { t.select(); document.execCommand("copy"); done(); });
  } else {
    t.select(); document.execCommand("copy"); done();
  }
}
</script>]],
        total > 1 and string.format("<b>Round %d of %d.</b> ", n, total) or "",
        prefilled
            and "The chat should open with the prompt filled in. If it doesn't, paste it (Ctrl+V / Cmd+V)."
            or "Paste the prompt in the chat (Ctrl+V / Cmd+V).",
        esc(link), esc(ai.name), esc(prompt))

    local css = [[
.lead { font-size: 1.05em; }
.btn { display: inline-block; padding: .55em 1.1em; margin: .2em .6em .2em 0;
       border-radius: 6px; border: 1px solid #c96442; background: #c96442;
       color: #fff; text-decoration: none; font: inherit; cursor: pointer; }
.btn.ghost { background: transparent; color: inherit; }
#copied { opacity: .7; }
textarea { width: 100%; min-height: 28em; font: 13px/1.4 ui-monospace, Consolas, monospace;
           box-sizing: border-box; padding: .6em; }
]]
    local html = opensak.html.page{
        title = "Translate hints into " .. language,
        subtitle = total > 1 and string.format("Round %d of %d · %s", n, total, ai.name) or ai.name,
        css = css,
        body = body,
        footer = "Made by the OpenSAK macro \"Translate hints\". "
            .. "Nothing is sent anywhere until you paste the prompt yourself.",
    }
    return opensak.write_text(opensak.temp_dir() .. "/translate_hints.html", html)
end

local function open_page(path)
    if pages_opened >= MAX_PAGES then return false end
    pages_opened = pages_opened + 1
    opensak.open(path)
    return true
end

-- ── The rounds ──────────────────────────────────────────────────────────────

local translated, unchanged, missing = 0, 0, 0
local stopped_at

for n, items in ipairs(rounds) do
    local prompt = make_prompt(items)
    opensak.set_clipboard(prompt)
    local page = make_page(prompt, n, #rounds)
    local opened = open_page(page)

    local result
    local values, button = opensak.form{
        title = #rounds > 1 and string.format("%s – round %d of %d", TITLE, n, #rounds) or TITLE,
        width = 640,
        fields = {
            { type = "label", label = string.format(
                "The prompt with %s is on the clipboard%s.<br>"
                .. "Paste it in %s, then paste the AI's <b>whole answer</b> here and press Save.",
                plural(#items, "hint"),
                opened and " and a page with a button to the chat has opened" or "",
                esc(ai.name)) },
            { type = "memo", id = "answer", label = "The AI's answer", monospace = true,
              placeholder = "{ \"GC…\": \"…\", … }" },
        },
        buttons = {
            { type = "button", id = "copy", label = "Copy the prompt again",
              on_click = function() opensak.set_clipboard(prompt) end },
            { type = "button", id = "page", label = "Open the page again",
              on_click = function(f)
                  if not open_page(page) then
                      f:set_label("page", "Page: see your browser")
                      f:set_enabled("page", false)
                  end
              end },
            { type = "button", id = "save", label = "Save", default = true },
            { type = "button", id = "stop", label = "Stop", cancel = true },
        },
        validate = function(f, b)
            if b ~= "save" then return end
            local r, err = read_answer(f:get("answer"), items)
            if not r then return err end
            result = r
        end,
    }
    if not values or button ~= "save" or not result then
        stopped_at = n
        break
    end

    opensak.transaction(function()
        for _, item in ipairs(items) do
            local t = result[item.code]
            if not t then
                missing = missing + 1
            else
                if t == trim(item.source) then
                    unchanged = unchanged + 1
                else
                    translated = translated + 1
                end
                opensak.update(item.code, { hint = t, custom = {
                    [F_ORIGINAL] = item.source, [F_TRANSLATED] = t, [F_LANGUAGE] = language } })
            end
        end
    end)
end

opensak.refresh()

-- ── The result ──────────────────────────────────────────────────────────────

local parts = {}
parts[#parts + 1] = string.format("Active filter: %s translated into %s",
    plural(translated, "hint"), language)
if unchanged > 0 then
    parts[#parts + 1] = string.format("%s already in %s (kept as they were)",
        plural(unchanged, "hint"), language)
end
if missing > 0 then
    parts[#parts + 1] = string.format("%s missing from the AI's answer (run the macro again for them)",
        plural(missing, "hint"))
end
local text = table.concat(parts, ",\n") .. "." .. skipped_text
if stopped_at then
    local left = 0
    for i = stopped_at, #rounds do left = left + #rounds[i] end
    text = text .. string.format(
        "\n\nStopped at round %d of %d: %s not translated, nothing changed for them. "
        .. "Run the macro again to go on.", stopped_at, #rounds, plural(left, "hint"))
end
text = text .. "\n\nThe originals are kept; hold Shift when starting the macro to put them back."
opensak.message(text, TITLE)
print((text:gsub("\n+", " ")))
