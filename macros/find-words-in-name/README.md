# find-words-in-name

**Author:** GeePa[cite: 1, 2]

**Version:** 1.1[cite: 1]

**Requires-API:** 4[cite: 1, 2]

**Permissions:** `write`, `open`[cite: 1, 2]

## Overview

**find-words-in-name** is an OpenSAK Lua macro designed to help geocachers find specific words or substrings within cache names[cite: 1, 2]. It clears existing macro flags, flags matching caches in OpenSAK, filters to those matches, and generates an interactive, sortable HTML report listing matched geocaches along with their codes, names, owners, and found dates[cite: 1, 2].

This macro is particularly useful for completing name-based challenge caches (such as finding caches with specific words or substrings in their titles) or organizing geocaching data based on naming patterns[cite: 1, 2].

## Technical Specifications & Header

The macro contains the following OpenSAK header declarations[cite: 1, 2]:

| Header Key | Value | Description |
| ----- | ----- | ----- |
| `Name` | `Find Words In Name`[cite: 1] | Human-readable name of the macro[cite: 2] |
| `Author` | `GeePa`[cite: 1, 2] | Macro author[cite: 2] |
| `Version` | `1.1`[cite: 1] | Macro version number[cite: 2] |
| `Requires-API` | `4`[cite: 1, 2] | Required OpenSAK API version[cite: 2] |
| `Description` | `Find words in cache names`[cite: 1] | One-line summary of macro function[cite: 2] |
| `Permissions` | `write, open`[cite: 1, 2] | Declares database writing (flag updates) and opening HTML files[cite: 2] |

### Required Permissions Explained

* **`write`**: Clears existing macro flags, sets `macro_flag` on matching caches, and writes the generated HTML report to the temporary directory[cite: 1, 2].

* **`open`**: Opens the generated HTML report file (`find-words-in-Name.html`) using `opensak.open()`[cite: 1, 2].

## Installation & File Structure

To include this macro in a repository or OpenSAK installation, use the following folder and file layout[cite: 2]:

```text
macros/
└── find-words-in-name/
    ├── find-words-in-name.lua   ← Main macro script file
    └── README.md             ← User guide / documentation
```[cite: 2]

* The macro folder is `find-words-in-name`[cite: 2].
* The Lua script file is `find-words-in-name.lua`[cite: 1, 2].

## How to Use

### 1. Set Your Database Filter (Optional)

* **Search Entire Database:** Clear active filters in OpenSAK before running the macro[cite: 1, 2].

* **Search Subset:** Apply a filter before running the macro; it searches within the currently available cache set[cite: 1, 2].

### 2. Run the Macro

* Execute the macro in OpenSAK to open the **Find a Word in Cache Name** dialog (previous form entries are remembered)[cite: 1].

### 3. Configure Search Options

#### A. Search Mode (Stand Alone vs. Embedded)

* **Stand Alone (Default):** Matches word boundaries using regex boundary tokens (`\b`)[cite: 1, 2].
  * *Example:* Searching for `Red` matches **Red River**, but not **Fred** or **Redwood**[cite: 1, 2].

* **Embedded:** Matches substrings anywhere inside the cache name[cite: 1, 2].
  * *Example:* Searching for `Red` matches **Red**, **Fred**, and **Redwood**[cite: 1, 2].

#### B. Display Title

Enter a title for the report (for example, a challenge cache name)[cite: 1]. It appears in the HTML report header alongside a timestamp[cite: 1, 2].

#### C. Search Keywords

Enter one or more words separated by commas (`,`)[cite: 1, 2]. At least one non-whitespace keyword is required[cite: 1].

* *Example:* `Red, Blue, Green`[cite: 2]

* Leading and trailing spaces around each comma-separated term are trimmed automatically, regex special characters are escaped, and matching is case-insensitive (`(?i)`)[cite: 1, 2].

## Interface Controls

| Control / Button | Function |
| ----- | ----- |
| **OK** | Validates input, clears existing macro flags, runs the search, flags matches, filters to matches, and opens the HTML report[cite: 1, 2]. |
| **Clear** | Clears the search keywords text field[cite: 1, 2]. |
| **Cancel** | Displays `"Macro Cancelled"` and exits without running the search[cite: 1, 2]. |

## Output and Results

If matches are found[cite: 1, 2]:

1. Matching caches have `macro_flag` set to `true`[cite: 1, 2].
2. OpenSAK filters to `macro_flag = true`[cite: 1, 2].
3. An HTML report (`find-words-in-Name.html` in the temp directory) opens with columns for[cite: 1, 2]:
   * **Code:** Geocache code (`gc_code`)[cite: 1, 2].
   * **Name:** Geocache name (`name`)[cite: 1, 2].
   * **Owner:** Cache owner (`owner_name`)[cite: 1, 2].
   * **Found:** Found date (`date(found_date)`)[cite: 1, 2].

> **Interactive Sorting:** Click any column header in the report to sort rows (including alphanumeric, numeric, and date sorting via the embedded `sorttable` script)[cite: 1, 2].

If no matches are found, a message displays: `"Sorry, no matches found."`[cite: 1, 2]