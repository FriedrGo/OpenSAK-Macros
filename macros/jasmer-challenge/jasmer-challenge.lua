-- OpenSAK Macro
-- Name: Jasmer Challenge
-- Author: HJGT
-- Version: 1.5
-- Requires-API: 3
-- Description: Filters a database to caches placed in months you have not yet found a cache for, based on a second database with your finds.
-- Permissions: none
-- Headless: no
--
-- Usage: Choose a database containing all candidate caches (A), a database
-- containing your finds (B), and the first month to include. The macro marks
-- a month covered when Database B has at least one found cache placed in it,
-- then filters Database A to caches from uncovered months.

-- Check optional cache-table columns before adding their filters to a query.
local function has_column(list, name)
  for _, c in ipairs(list) do
    local n = type(c) == "table" and (c.name or c[1]) or c
    if n == name then return true end
  end
  return false
end

-- Normalize database entries for the form; the API may return names or
-- tables containing a name.
local names = {}
for _, d in ipairs(opensak.databases()) do
  names[#names + 1] = type(d) == "table" and (d.name or d[1]) or d
end
if #names < 2 then
  opensak.message("You need at least two databases: one with all caches and one with your finds.", "Jasmer Challenge")
  return
end

-- Suggest a finds database by name when possible; otherwise use the second
-- database, and keep the two defaults distinct.
local default_found = names[2]
for _, n in ipairs(names) do
  if n:lower():find("found", 1, true) then default_found = n break end
end
local default_all = names[1]
if default_all == default_found then default_all = names[2] end

-- ---------------------------------------------------------------
-- Choose databases and options
-- A is the database to filter; B determines which placement months are
-- already covered. The start month limits candidate caches in A.
-- ---------------------------------------------------------------
local values = opensak.form{
  title = "Jasmer Challenge",
  fields = {
    { id = "db_all",   type = "choice", label = "Database with all caches (A)",
      options = names, default = default_all },
    { id = "db_found", type = "choice", label = "Database with your finds (B)",
      options = names, default = default_found },
    { id = "start",    type = "text",   label = "First month (YYYY-MM)",
      default = "2000-05" },
    { id = "one",      type = "checkbox", label = "Only the first candidate per missing month",
      default = true },
  },
}
if not values then return end  -- cancelled

-- Read the user's choices and reject invalid database/month combinations
-- before issuing any queries.
local DB_ALL        = values.db_all
local DB_FOUND      = values.db_found
local START_MONTH   = values.start
local ONE_PER_MONTH = values.one

if DB_ALL == DB_FOUND then
  opensak.message("Database A and B must be two different databases.", "Jasmer Challenge")
  return
end
local start_year, start_month = tostring(START_MONTH):match("^(%d%d%d%d)%-(%d%d)$")
start_year = tonumber(start_year)
start_month = tonumber(start_month)
if not start_year or not start_month or start_month < 1 or start_month > 12 then
  opensak.message("First month must look like 2000-05.", "Jasmer Challenge")
  return
end
local current_month = os.date("%Y-%m")

-- ---------------------------------------------------------------
-- Database tables for macros use hidden_date for the placed date. Read A's
-- columns so optional filters below are only used when those fields exist.
local placed = "hidden_date"
local cols = opensak.columns("caches", { database = DB_ALL })

-- Step 1: Find covered months in B. Only found caches count; DISTINCT makes
-- each placement month appear once, and covered is used for fast membership
-- checks when processing A.
local covered = {}
local n_covered = 0
for _, r in ipairs(opensak.sql(
  "SELECT DISTINCT substr(" .. placed .. ", 1, 7) AS ym FROM caches " ..
  "WHERE " .. placed .. " IS NOT NULL AND found = 1",
  nil, { database = DB_FOUND })) do
  if r.ym then
    covered[r.ym] = true
    n_covered = n_covered + 1
  end
end

-- Step 2: Query eligible caches in A. Always require a placement date on or
-- after the requested start month; apply found/archive/availability filters
-- only if those columns are present in A.
local where = { placed .. " IS NOT NULL", "substr(" .. placed .. ", 1, 7) >= ?" }
if has_column(cols, "found")     then where[#where + 1] = "found = 0" end
if has_column(cols, "archived")  then where[#where + 1] = "archived = 0" end
if has_column(cols, "available") then where[#where + 1] = "available = 1" end

local rows = opensak.sql(
  "SELECT gc_code, substr(" .. placed .. ", 1, 7) AS ym FROM caches WHERE " ..
  table.concat(where, " AND ") .. " ORDER BY ym, " .. placed .. ", gc_code",
  { START_MONTH }, { database = DB_ALL })

-- Keep candidates only from uncovered months. Since the query sorts by month
-- and placement date, the first cache for a month is the earliest candidate.
-- Track months with candidates separately for the summary message.
local codes, seen, missing_with_cache = {}, {}, 0
for _, r in ipairs(rows) do
  if r.ym and not covered[r.ym] then
    if not ONE_PER_MONTH or not seen[r.ym] then
      codes[#codes + 1] = r.gc_code
    end
    if not seen[r.ym] then
      seen[r.ym] = true
      missing_with_cache = missing_with_cache + 1
    end
  end
end

-- Build the complete list of uncovered calendar months between the selected
-- start month and the current month, including months with no candidate cache.
local missing_months = {}
local current_year, current_month_number = current_month:match("^(%d%d%d%d)%-(%d%d)$")
local first_index = start_year * 12 + start_month - 1
local last_index = tonumber(current_year) * 12 + tonumber(current_month_number) - 1
for index = first_index, last_index do
  local year = math.floor(index / 12)
  local month = index % 12 + 1
  local ym = string.format("%04d-%02d", year, month)
  if not covered[ym] then
    missing_months[#missing_months + 1] = ym
  end
end
local missing_month_text = #missing_months > 0 and table.concat(missing_months, ", ") or "None"

-- Step 3: Switch to A and apply the cache-code filter. If no eligible caches
-- exist, report uncovered months without applying an empty filter.
if opensak.database() ~= DB_ALL then
  opensak.switch_database(DB_ALL)
end

if #codes == 0 then
  opensak.message("No candidate caches found.\nUncovered months from " .. START_MONTH ..
        " through " .. current_month .. ": " .. missing_month_text, "Jasmer Challenge")
  return
end

opensak.filter{ codes = codes }

-- Summarize covered months, months that have candidates, all uncovered
-- months in the requested date range, and the number of caches displayed.
opensak.message(string.format(
  "Months covered by %s: %d.\nMissing months with a cache in %s: %d.\nUncovered months from %s through %s: %s.\nCaches shown: %d.",
  DB_FOUND, n_covered, DB_ALL, missing_with_cache,
  START_MONTH, current_month, missing_month_text, #codes), "Jasmer Challenge")
