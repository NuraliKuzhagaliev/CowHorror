---
name: gd-localization
description: "Localizing a Godot 4.7 GDScript game into English and Russian - translation keys, CSV with context and plurals, tr()/tr_n(), runtime locale switch, Cyrillic fonts, localized voice and subtitles, QA with pseudolocalization. Use when adding text, translations, subtitles or language settings."
---

# Localization (Godot 4.7, EN + RU, text and voice)

## 1. Rules

1. Every player-visible string goes through a translation key; no literals in UI code, notes, subtitles, hints, item names, achievements. Debug-only text may stay literal.
2. **Semantic keys**, uppercase, grouped: `MENU_MAIN_PLAY`, `HUD_PROMPT_OPEN_DOOR`, `ITEM_FLASHLIGHT_NAME`, `NOTE_BARN_01_BODY`, `BARK_TIM_SCARED_1`. Keys are unique and case-sensitive. English-as-key breaks when copy changes.
3. `Label`, `Button`, `RichTextLabel` etc. translate their text automatically when it equals a key (`auto_translate_mode`). For runtime strings call `tr()` yourself. Disable auto-translation (`auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED`) on nodes that show names or user text (player names, typed codes) so a name that happens to match a key is not translated.
4. Format after translating, and use named placeholders so translators may reorder: `tr("PICKED_UP").format({"item": tr(item.name_key)})` with the string `"Picked up {item}"`. `%s`/`%d` also work but fix the argument order.
5. Never build sentences by concatenating translated fragments; translate whole sentences.
6. One source of truth: item/bark/note data holds keys, not text.

## 2. CSV files

`translations/game.csv` (UTF-8 **without BOM**; Excel's default ANSI save corrupts Cyrillic, use LibreOffice or Google Sheets and re-check):

```csv
keys,?context,?plural,en,ru
MENU_MAIN_PLAY,,,Play,Играть
HUD_PROMPT_OPEN_DOOR,,,Open,Открыть
ITEM_KEY_NAME,,,Key,Ключ
COWS_COUNT,,COWS_COUNT_PLURAL,%d cow,%d корова
,,,%d cows,%d коровы
,,,,%d коров
```

- First row: header; top-left cell ignored. Locale columns use engine locale codes (`en`, `ru`). A column starting with `_` is a comment column and is not imported (use it for translator notes).
- `?context` and `?plural` columns are available from Godot 4.6; put them away from the first column. Plural continuation rows have an empty key; Russian needs 3 forms (1 / 2-4 / 5+), English 2. A `?pluralrule` row in the key column can override a locale's rule; built-in rules normally suffice.
- Rows with context or plural are **not** auto-translated by controls: call `tr(key, context)` / `tr_n(singular, plural, n)` in code.
- Fields with commas, quotes or line breaks need double quotes; a literal quote is doubled. Or choose another delimiter in the Import dock.
- Importing creates `.translation` files next to the CSV (compression option in the Import dock). Reimport after every edit.
- Register: Project Settings > Localization > Translations > Add the generated files (CSV import alone does not register them). Runtime add: `TranslationServer.add_translation(load("res://...") as Translation)`.
- PO files are an alternative if a translator uses Poedit/Weblate/Crowdin; for a two-language game CSV is simpler.

## 3. Code

```gdscript
var title: String = tr("MENU_MAIN_PLAY")
var line: String = tr("PICKED_UP").format({"item": tr("ITEM_KEY_NAME")})
var left: String = tr_n("COWS_COUNT", "COWS_COUNT_PLURAL", count) % count     # PO/CSV plural forms
var noun: String = tr("ITEM_FILE", "noun")                                 # context disambiguation
```

- `tr()` returns the key itself when no translation exists: a visible key in the UI is a bug to catch in QA (log missing keys in debug via a test that checks every key has `en` and `ru`).
- `tr()` is available on every `Object`; in static functions or non-Object classes use `TranslationServer.translate(&"KEY")`.
- Switching language: `TranslationServer.set_locale("ru")`; controls update automatically. Scripts that cached translated strings must refresh them when `NOTIFICATION_TRANSLATION_CHANGED` arrives (override `_notification(what)`); `TranslationServer` has no locale-changed signal.
- Startup default: saved setting, else `OS.get_locale_language()` if it is `ru` or `en`, else `en`. Fallback locale: Project Settings > General > Internationalization > Locale > Fallback = `en`. Store the choice in settings (gd-save-load). Clear the editor's Locale > Test override before committing.
- Numbers and dates: GDScript has no locale-aware formatting; Russian uses a space as thousands separator and a comma decimal. Format by hand when needed, and keep clock/timer displays locale-neutral (`mm:ss`).

## 4. Fonts and layout

- The engine default font does not cover Cyrillic. Use fonts that do (the project's PT Sans, PT Mono, Caveat all have Cyrillic) and test every UI font with Russian text; add a fallback font in the font resource's Fallbacks for symbols.
- Russian text is typically 15-30% longer than English: no fixed-width buttons, enable `autowrap_mode`, use containers and `custom_minimum_size` instead of hard-coded sizes; check the 640x360 pixel UI where space is tight.
- Handwritten/pixel fonts used for notes must have Cyrillic glyphs, or fall back automatically to a plain one (accept the look break rather than missing glyphs).
- No text baked into textures. Signs and paper props in the world should use `Label3D` with a key, or per-locale texture remaps.

## 5. Voice and subtitles

- Voice files per locale: `assets/audio/voice/<locale>/<line_id>.ogg`; the same `line_id` is the subtitle key. Loading by locale in code (`"res://assets/audio/voice/%s/%s.ogg" % [locale, id]`) with an `en` fallback if the file for `ru` is missing, so partially recorded languages still play. (Project Settings > Localization > Remaps can also swap resources per locale; avoid for many files.)
- Subtitle text is a translated key with the speaker name (also a key); subtitles must work when no voice file exists (placeholder phase) and respect the subtitles setting.
- Barks in multiplayer: send the line **id** over the network, never the translated text; each peer translates in its own locale and plays its own language's audio.
- Lip sync and timing: subtitle duration from audio length, minimum from text length (about 15 characters per second reading speed).

## 6. QA

- Preview in the editor: View > Preview Translation (2D editor viewport) shows a loaded locale without running the game. From the command line: `godot --language ru`.
- Project Settings > General > Internationalization > Pseudolocalization lengthens and accents strings: finds untranslated literals, overflow and missing glyphs. Switch it off afterwards.
- Test: a GUT test that loads `game.csv` translations and asserts every key has non-empty `en` and `ru`, every `%d`/`{name}` placeholder in `en` also exists in `ru`, and every key referenced from `.tres`/scripts exists (grep for `NAME_KEY`/`*_KEY` fields).
- Run the game fully in RU once per release; screenshot the menu, HUD prompt, notebook, subtitles, credits.
- Translations produced by AI or a human: record who/what in the project's licence/credits table; have a Russian speaker review horror text for tone.

## Pitfalls

| Symptom | Cause | Fix |
|---|---|---|
| Key shown instead of text | Translation not registered, or CSV not reimported | Add the `.translation` files in Project Settings; reimport |
| Mojibake / `????` | CSV saved as ANSI or with BOM | Re-save as UTF-8 without BOM |
| Text does not change on language switch | Cached string in a script | Handle `NOTIFICATION_TRANSLATION_CHANGED` |
| Plural wrong in Russian | Only two forms provided | Add the 3-form continuation rows |
| `%d` in output | Formatting applied to the key instead of the result | `tr("KEY") % value`, not `tr("KEY" % value)` |
| Same word, different meaning mistranslated | No context | `?context` column and `tr(key, ctx)` |
| Squares instead of letters | Font lacks glyphs | Use a Cyrillic-capable font plus fallback |
