-- OpenSAK Macro
-- Name: Attribute find calendar
-- Author: AB Green
-- Version: 1.0
-- Requires-API: 3
-- Description: Shows on which of the 366 calendar days you have found a cache with a chosen attribute, and which days are still missing.
-- Permissions: open

-- How it works: every found cache in the active database that has a find date
-- and the chosen attribute is placed on its calendar day (day and month, the
-- year doesn't matter). The result is an HTML report with a 12 x 31 calendar,
-- the missing days, and the caches behind each found day.

local MONTHS = { "January", "February", "March", "April", "May", "June", "July",
                 "August", "September", "October", "November", "December" }
local SHORT = { "Jan", "Feb", "Mar", "Apr", "May", "Jun",
                "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
local DAYS_IN_MONTH = { 31, 29, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 }  -- 29 Feb counts
local TOTAL_DAYS = 366

local esc = opensak.html.escape

-- 1. The attributes that occur on found caches with a find date -------------

local attrs = opensak.sql([[
    SELECT a.attribute_id AS aid, a.is_on AS is_on, MAX(a.name) AS name,
           COUNT(DISTINCT c.id) AS n
    FROM attributes a
    JOIN caches c ON c.id = a.cache_id
    WHERE c.found = 1 AND c.found_date IS NOT NULL
    GROUP BY a.attribute_id, a.is_on
    ORDER BY MAX(a.name), a.is_on DESC]])

if #attrs == 0 then
    opensak.message(
        "No found caches with a find date and attributes in the active database ("
        .. opensak.database() .. ").\n\n"
        .. "Switch to the database that holds your finds (e.g. one imported from "
        .. "a My Finds pocket query or from GSAK) and run the macro again.",
        "Attribute find calendar")
    return
end

local function attr_title(a)
    local name = a.name
    if name == nil or name == "" then name = "Attribute " .. a.aid end
    if a.is_on == 0 then name = name .. ": no" end
    return name
end

local labels, by_label = {}, {}
for _, a in ipairs(attrs) do
    local label = string.format("%s  (%d %s)", attr_title(a), a.n, a.n == 1 and "find" or "finds")
    labels[#labels + 1] = label
    by_label[label] = a
end

-- 2. Ask which attribute ------------------------------------------------------

local v = opensak.form{
    title = "Attribute find calendar",
    remember = true,
    fields = {
        { type = "label", label = "Shows on which calendar days you have found a cache "
            .. "with the attribute, and which days are missing.<br>"
            .. "Database: <b>" .. esc(opensak.database()) .. "</b>" },
        { type = "choice", id = "attribute", label = "Attribute", options = labels,
          required = true },
        { type = "checkbox", id = "list_caches", label = "List the caches for each found day",
          default = true },
    },
}
if not v then return end

local chosen = by_label[v.attribute]
if not chosen then
    -- A remembered label whose find count has changed since last run.
    opensak.message("Please choose the attribute again.", "Attribute find calendar")
    return
end
local title = attr_title(chosen)

-- 3. The finds with that attribute -------------------------------------------

local finds = opensak.sql([[
    SELECT c.gc_code AS code, c.name AS name, c.cache_type AS type,
           substr(c.found_date, 1, 10) AS fd
    FROM caches c
    JOIN attributes a ON a.cache_id = c.id
    WHERE c.found = 1 AND c.found_date IS NOT NULL
      AND a.attribute_id = ? AND a.is_on = ?
    ORDER BY c.found_date, c.gc_code]], { chosen.aid, chosen.is_on })

local by_day = {}          -- by_day[month][day] = { find, find, ... }
for m = 1, 12 do by_day[m] = {} end
local first_date, last_date
for _, f in ipairs(finds) do
    local y, m, d = tostring(f.fd):match("^(%d%d%d%d)-(%d%d)-(%d%d)$")
    if y then
        m, d = tonumber(m), tonumber(d)
        local list = by_day[m][d]
        if not list then
            list = {}
            by_day[m][d] = list
        end
        f.year = y
        list[#list + 1] = f
        first_date = first_date or f.fd
        last_date = f.fd
    end
end

local covered = 0
local missing_by_month = {}
for m = 1, 12 do
    missing_by_month[m] = {}
    for d = 1, DAYS_IN_MONTH[m] do
        if by_day[m][d] then
            covered = covered + 1
        else
            table.insert(missing_by_month[m], d)
        end
    end
end
local missing = TOTAL_DAYS - covered

-- 4. The report --------------------------------------------------------------

local css = [[
table.cal { border-collapse: collapse; margin: 0.5em 0 1.5em; font-size: 0.85em; }
table.cal th, table.cal td { border: 1px solid #8884; padding: 0; text-align: center;
  width: 1.9em; height: 1.9em; }
table.cal th.m { width: auto; padding: 0 0.6em; text-align: left; font-weight: 600; }
table.cal td.hit { background: #2e9e4f; color: #fff; font-weight: 600; cursor: default; }
table.cal td.miss { background: #8881; color: #8888; }
table.cal td.na { background: transparent; border: none; }
.legend span { display: inline-block; width: 1em; height: 1em; vertical-align: middle;
  border: 1px solid #8884; margin: 0 0.3em 0 1em; }
.legend .hit { background: #2e9e4f; }
.legend .miss { background: #8881; }
ul.missing { columns: 2; padding-left: 1.2em; }
ul.missing li { break-inside: avoid; margin-bottom: 0.3em; }
@media print { table.cal td.hit { -webkit-print-color-adjust: exact; print-color-adjust: exact; } }
]]

local function day_label(m, d) return d .. " " .. SHORT[m] end

-- Calendar grid: one row per month, columns 1..31.
local grid = { '<table class="cal"><tr><th class="m"></th>' }
for d = 1, 31 do grid[#grid + 1] = "<th>" .. d .. "</th>" end
grid[#grid + 1] = "</tr>"
for m = 1, 12 do
    grid[#grid + 1] = '<tr><th class="m">' .. SHORT[m] .. "</th>"
    for d = 1, 31 do
        if d > DAYS_IN_MONTH[m] then
            grid[#grid + 1] = '<td class="na"></td>'
        else
            local list = by_day[m][d]
            if list then
                local tip = {}
                for _, f in ipairs(list) do
                    tip[#tip + 1] = f.fd .. "  " .. f.code .. "  " .. (f.name or "")
                end
                grid[#grid + 1] = string.format('<td class="hit" title="%s">%d</td>',
                    esc(day_label(m, d) .. "\n" .. table.concat(tip, "\n")), #list)
            else
                grid[#grid + 1] = string.format('<td class="miss" title="%s">&middot;</td>',
                    esc(day_label(m, d) .. ": missing"))
            end
        end
    end
    grid[#grid + 1] = "</tr>"
end
grid[#grid + 1] = "</table>"

-- Missing days, by month.
local missing_html
if missing == 0 then
    missing_html = "<p><b>All 366 days are covered.</b> Well done!</p>"
else
    local items = { '<ul class="missing">' }
    for m = 1, 12 do
        local days = missing_by_month[m]
        if #days > 0 then
            local nums = {}
            for _, d in ipairs(days) do nums[#nums + 1] = tostring(d) end
            items[#items + 1] = string.format("<li><b>%s</b> (%d): %s</li>",
                MONTHS[m], #days, table.concat(nums, ", "))
        end
    end
    items[#items + 1] = "</ul>"
    missing_html = table.concat(items)
end

-- Caches behind each found day.
local list_html = ""
if v.list_caches and covered > 0 then
    local rows = { "<table><tr><th>Day</th><th>Found</th><th>GC code</th><th>Name</th><th>Type</th></tr>" }
    for m = 1, 12 do
        for d = 1, DAYS_IN_MONTH[m] do
            local list = by_day[m][d]
            if list then
                for i, f in ipairs(list) do
                    rows[#rows + 1] = string.format(
                        "<tr><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>",
                        i == 1 and esc(day_label(m, d)) or "",
                        esc(f.fd), esc(f.code), esc(f.name), esc(f.type))
                end
            end
        end
    end
    rows[#rows + 1] = "</table>"
    list_html = "<h2>Found days</h2>" .. table.concat(rows)
end

local page = opensak.html.page{
    title = "Attribute find calendar: " .. title,
    subtitle = "Database: " .. opensak.database(),
    css = css,
    opensak.html.tiles{
        { label = "days covered", value = covered .. " / " .. TOTAL_DAYS },
        { label = "days missing", value = missing },
        { label = "finds with the attribute", value = #finds },
        { label = "first find", value = first_date or "–" },
        { label = "latest find", value = last_date or "–" },
    },
    "<h2>Calendar</h2>",
    '<p class="legend">Day and month of your find, any year. The number is how many '
        .. 'finds fall on that day; rest the mouse on a day to see them.'
        .. '<span class="hit"></span>found<span class="miss"></span>missing</p>',
    table.concat(grid),
    "<h2>Missing days (" .. missing .. ")</h2>",
    missing_html,
    list_html,
    footer = "Made with the OpenSAK macro Attribute find calendar",
}

local path = opensak.write_text(opensak.temp_dir() .. "/attribute-find-calendar.html", page)
print(string.format("%s: %d of %d days covered, %d missing (%d finds).",
    title, covered, TOTAL_DAYS, missing, #finds))
opensak.open(path)
