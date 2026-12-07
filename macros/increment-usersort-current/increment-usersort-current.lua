-- OpenSAK Macro
-- Name: Increment User_sort (current cache)
-- Author: FriedrGo
-- Version: 0.1
-- Requires-API: 3
-- Description: Increments the highest number of usersort and puts it in the current cache
-- Permissions: write
--
-- How it works
--   1. Takes the cache selected in the grid.
--   2. Looks up the highest number in field user_sort in the whole database
--      (not only the caches the active filter shows) and increments it by INCREMENT
--   3. Writes the new user_sort to the selected cache

---------------------------------------------------------------------
-- Settings you can change
---------------------------------------------------------------------

-- Increment
local INCREMENT = 1

local TITLE = "Increment User_sort"

---------------------------------------------------------------------
-- 1. The selected cache
---------------------------------------------------------------------

if not opensak.update then
  opensak.message("This macro needs a build of OpenSAK 1.22.0 or newer.", TITLE)
  return
end

local c = opensak.current()
if not c then
  opensak.message("Select a cache in the list first.", TITLE)
  return
end

---------------------------------------------------------------------
-- 2. Look up highest number in field user_sort and increment it
--    (all = true: every cache of the database, whatever the active filter shows)
---------------------------------------------------------------------

local max_user_sort = 0
for cs in opensak.caches{ all = true, fields = { "user_sort" } } do
  if type(cs.user_sort) == "number" and cs.user_sort > max_user_sort then
    max_user_sort = cs.user_sort
  end
end

local new_user_sort = max_user_sort + INCREMENT

---------------------------------------------------------------------
-- 3. Write
---------------------------------------------------------------------

opensak.update(c.code, { user_sort = new_user_sort })
opensak.message(c.code .. ": user_sort set to " .. new_user_sort .. ".", TITLE)