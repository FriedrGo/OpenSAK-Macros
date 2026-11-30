# Jasmer Challenge

Filters one database down to the caches you still need for a Jasmer challenge
(one found cache for every month since May 2000, by placed date).

## What it does

1. Reads the placed months of found caches in your **found** database (B).
2. Looks in your **candidate** database (A) for caches placed in months not
   covered by B (not found, not archived, not disabled).
3. Switches to A and filters to just those caches.

By default it shows only the first (oldest) candidate per missing month.
Untick the checkbox in the form to see all candidates.
The results include a year-by-month grid showing only years with at least one
missing month, in ascending order, with months 1 through 12 as columns. `M`
means missing, `C` means covered, and `-` means the month is outside the
selected date range.

## Using it

When you run the macro, a form opens with dropdown menus where you pick:

- the database with all caches (A)
- the database with your finds (B)
- the first month of the challenge (default `2000-05`)
- whether to show only the first candidate per missing month

## Permissions

None. The macro only reads the databases and applies a filter.

## Notes

The placed date is read from the documented `hidden_date` cache column.

## Changes
1.0 Initial version
1.1 Minor changes to text 
1.2 Missing elements in header
1.3 Added list of missing months not covered by the caches in the result.
1.4 Minor change to the month list, as the first and the last months were missing. 
1.5 Header updated with Headless: no. |  Making sure all in found database are tagged with found. 
