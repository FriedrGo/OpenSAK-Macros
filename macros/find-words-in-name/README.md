# find-words-in-name

**Author:** GeePa

**Version:** 1.2

**Requires-API:** 4

**Permissions:** `write`, `open`

## Overview

**find-words-in-name** is an OpenSAK Lua macro designed to help geocachers find specific words or substrings within cache names. It clears existing macro flags, flags matching caches in OpenSAK, filters to those matches, and generates an interactive, sortable HTML report listing matched geocaches along with their codes, names, owners, and found dates.

This macro is particularly useful for completing name-based challenge caches (such as finding caches with specific words or substrings in their titles) or organizing geocaching data based on naming patterns.

## Technical Specifications & Header

The macro contains the following OpenSAK header declarations:

| Header Key | Value | Description |
| ----- | ----- | ----- |
| `Name` | `Find Words In Name` | Human-readable name of the macro |
| `Author` | `GeePa` | Macro author |
| `Version` | `1.2` | Macro version number |
| `Requires-API` | `4` | Required OpenSAK API version |
| `Description` | `Find words in cache names` | One-line summary of macro function |
| `Permissions` | `write, open` | Declares database writing (flag updates) and opening HTML files |

### Required Permissions Explained

* **`write`**: Clears existing macro flags, sets `macro_flag` on matching caches, and writes the generated HTML report to the temporary directory.

* **`open`**: Opens the generated HTML report file (`find-words-in-Name.html`) using `opensak.open()`.

## Installation & File Structure

To include this macro in a repository or OpenSAK installation, use the following folder and file layout:

```text
macros/
└── find-words-in-name/
    ├── find-words-in-name.lua   ← Main macro script file
    └── README.md             ← User guide / documentation
```

* The macro folder is `find-words-in-name`.
* The Lua script file is `find-words-in-name.lua`.

## How to Use

### 1. Set Your Database Filter (Optional)

* **Search Entire Database:** Clear active filters in OpenSAK before running the macro.

* **Search Subset:** Apply a filter before running the macro; it searches within the currently available cache set.

### 2. Run the Macro

* Execute the macro in OpenSAK to open the **Find a Word in Cache Name** dialog (previous form entries are remembered).

### 3. Configure Search Options

#### A. Search Mode (Stand Alone vs. Embedded)

* **Stand Alone (Default):** Matches word boundaries using regex boundary tokens (`\b`).
  * *Example:* Searching for `Red` matches **Red River**, but not **Fred** or **Redwood**.

* **Embedded:** Matches substrings anywhere inside the cache name.
  * *Example:* Searching for `Red` matches **Red**, **Fred**, and **Redwood**.

#### B. Display Title

Enter a title for the report (for example, a challenge cache name). It appears in the HTML report header alongside a timestamp.

#### C. Search Keywords

Enter one or more words separated by commas (`,`). At least one non-whitespace keyword is required.

* *Example:* `Red, Blue, Green`

* Leading and trailing spaces around each comma-separated term are trimmed automatically, regex special characters are escaped, and matching is case-insensitive (`(?i)`).

## Interface Controls

| Control / Button | Function |
| ----- | ----- |
| **OK** | Validates input, clears existing macro flags, runs the search, flags matches, filters to matches, and opens the HTML report. |
| **Clear** | Clears the search keywords text field. |
| **Cancel** | Displays `"Macro Cancelled"` and exits without running the search. |

## Output and Results

If matches are found:

1. Matching caches have `macro_flag` set to `true`.
2. OpenSAK filters to `macro_flag = true`.
3. An HTML report (`find-words-in-Name.html` in the temp directory) opens with columns for:
   * **Code:** Geocache code (`gc_code`).
   * **Name:** Geocache name (`name`).
   * **Owner:** Cache owner (`owner_name`).
   * **Found:** Found date (`date(found_date)`).

> **Interactive Sorting:** Click any column header in the report to sort rows (including alphanumeric, numeric, and date sorting via the embedded `sorttable` script).

If no matches are found, a message displays: `"Sorry, no matches found."`