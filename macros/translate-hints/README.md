# Translate hints

Translates the hints of the caches in the **active filter** into the language
you choose, with an AI chat: Claude, ChatGPT, Le Chat (Mistral) or one of your
own choice. Handy when a hint list is a mix of languages, for instance
English and Spanish on Tenerife.

The translation replaces the hint, so it shows everywhere the hint is used:
the detail panel, GPS and file exports (also to a Garmin) and other macros.
The original hint is kept, and the macro can put it back.

## What it needs

- **OpenSAK 1.23.0** or newer (macro API 5; in beta until 1.23.0 is released)
- The companion database (custom fields), which is on by default from 1.22.0
- Permissions:
  - `write` — to change the hints and keep the originals in custom fields
  - `open` — to open the page with the button to the AI chat in your browser
- Network: none. The macro contacts no web site itself.
- An account with the AI chat you choose, if that service needs one.

## How to use it

1. Filter the cache list to the caches whose hints you want translated, for
   example one cache type at a time. The macro works on the caches you see
   in the list.
2. Run the macro from **Macros → Macro manager…**.
3. The first time, choose the AI chat and the language to translate into.
   Tick **Don't ask again** to skip this question next time; hold **Shift**
   when you start the macro to change your choice later.
4. The macro says how many hints it will translate and asks you to go on.
5. The prompt is put on the clipboard and a page opens in your browser.
   Press **Open …** to go to the AI chat. If the chat doesn't open with the
   prompt filled in, paste it with **Ctrl+V** (**Cmd+V** on a Mac).
6. Copy the AI's **whole answer**, paste it into the OpenSAK window and press
   **Save**. The macro checks the answer first: if it isn't the JSON object
   it asked for, the window stays open and says what is wrong.

Many hints are sent in a few rounds (at most 80 hints or 6,000 characters per
round), so the AI's answer stays complete. Each round is saved when you press
Save. **Stop** ends the run: the rounds already saved stay, nothing else is
changed, and the next run goes on with the hints that are left.

## What the macro skips

- Caches without a hint.
- Hints it has already translated into the chosen language.
- A hint the AI says is already in that language is left as it is (and isn't
  sent again next time).

A hint translated into another language before is translated again from the
original, not from the earlier translation.

## Putting the originals back

Hold **Shift** when you start the macro and choose **Put the original hints
back**. It works on the active filter too.

## Where the data is kept

Three custom fields of the active database, which the macro defines on its
first run (you can show them as columns in the cache list):

| Field | What it holds |
|---|---|
| `hint_original` | The hint before the translation |
| `hint_translated` | The translation the macro wrote |
| `hint_language` | The language it was translated into |

An import that brings the cache's hint again (unless the cache is locked)
puts the original back in the hint. Just run the macro again: it sees that
the hint is no longer its translation and translates it again.

## Privacy

The macro sends nothing anywhere. It puts the prompt on your clipboard and
opens a page on your own computer. The hints only leave your computer when
you paste the prompt into the AI chat yourself (or open a link that carries
it), and from then on that service's own terms and privacy policy apply.

The prompt holds the GC codes and hints of the caches being translated,
nothing else.

## A word on quality

AI translations of short hints are usually good, but not always right:
a hint can play on a word, or name something only the original language has
a word for. When a translated hint doesn't make sense on site, look at the
original in the `hint_original` column.
