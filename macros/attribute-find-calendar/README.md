# Attribute find calendar

Shows on which of the 366 calendar days (day and month, any year) you have
found a cache with a chosen attribute — and which days are still missing.
Handy for challenges like "find a cache with the Bonus cache attribute on
every day of the year", or just for curiosity.

The result is an HTML report with:

- key figures: days covered, days missing, finds with the attribute, first
  and latest find
- a calendar with one row per month: found days are green and show how
  many finds fall on that day (rest the mouse on a day to see them), missing
  days are grey
- the missing days, month by month
- optionally, a table of the caches behind each found day

## What it needs

- OpenSAK 1.22.0 or newer (macro API 3)
- Permissions: `open` — to show the report in your browser when it is done.
  The report is written to OpenSAK's temp folder, which needs no permission.

## How to use it

1. Open the database that holds your finds — for example one imported from
   a *My Finds* pocket query, or a GSAK database with your finds. The macro
   uses found caches that have a find date.
2. Run the macro from **Macros → Macro manager…**.
3. Pick the attribute. The list only shows attributes that occur on your
   found caches, with the number of finds for each. Attributes set to "no"
   (e.g. *Dogs allowed: no*) are listed separately.
4. Choose whether to list the caches for each found day, and press OK.
5. The report opens in your browser. It is saved as
   `attribute-find-calendar.html` in OpenSAK's temp folder and replaced on
   the next run, so save it elsewhere if you want to keep it.

The form remembers your choices for the next run.

## Notes

- 29 February counts as one of the 366 days.
- Only your find date is used, not the date of the log text, and a cache
  counts on one day only.
- The attributes come from your last import of each cache. If an owner has
  added or removed an attribute since then, re-import the cache to update it.

## Changes

- 1.0 — first version
