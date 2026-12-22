# Sound plan for chapter 1 with ElevenLabs (SOUND_PLAN_AI)

Date: 2026-12-18. What the game plays now is in `docs/SOUND_TODO.md` and `assets/audio/SOURCES.csv`: own synthesis,
CC0 packs, pitched reuses. Nobody has judged them by ear except the owner. Goal here: replace the weakest, most
frightening sounds of chapter 1 (the riverside maps) with generated ones, spending few credits.

## What is known about the service (read 2026-12-18)

Documented (elevenlabs.io/docs/overview/capabilities/sound-effects, API reference of text-to-sound-effects):
- Endpoint `POST /v1/sound-generation`; fields `text`, `duration_seconds` (0.5 to 30, omitted = guessed from the text),
  `prompt_influence` (0 to 1, default 0.3, higher = closer to the text and less varied), `loop`, `model_id`, `output_format`.
- Models: `eleven_text_to_sound_v2` (default, deprecated, removed 2027-03-01) and `eleven_text_to_sound_v3` (follows
  multi-part prompts better, less clipping on high sounds). Always pass `model_id` explicitly.
- Cost: 40 credits per second when the duration is set. API price page: $0.12 per minute. Real cost is measured on
  the first sound (credits used before and after).
- A prompt should say the action, the place and the mood, with concrete sound words (impact, whoosh, ambience,
  drone, braam). Sequences are described in order. Counts ("four times") are not always followed.
Not documented, so treated as guesses and tested: whether "no music" style negatives work; whether the loop flag gives a
clean seam at 30 s or less; the licence for shipping generated sounds on the Starter plan (read the terms before a
release). Steam wants AI-generated content disclosed.

## Prompt recipe (used for every sound)

1. One sound per request, so that it can be judged and redone alone.
2. Order: what makes the sound and how it behaves in time, then the space (distance, echo, indoors or open air), then
   the mood. About 40 to 70 words.
3. Say what is there, not what is not (no negations); mention the texture words that carry fear: hollow, wet, rattling,
   sagging pitch, long reverb tail, sub bass, distant, faint, cold wind.
4. Always set the duration to just what the game needs; 40 credits a second adds up.
5. Judge the result with numbers first (length, loudness, tail, spectrogram), then the owner listens.
6. One try per sound. If it misses, the prompt is changed on a reasoned point, not re-rolled.

## Sounds, in the order of value

| # | Sound | Why | Length | Credits |
|---|---|---|---|---|
| 1 | The cow lowing far away in the dark (the call heard while the cow hunts, `MOO_EVERY`) | The voice of the chapter; the current one is synthesis | 7 s | 280 |
| 2 | Night over the field and the road: wind in dry corn, a power line hum (loop) | The bed under everything | 20 s | 800 |
| 3 | The bridge breaking: groaning concrete and steel, then the fall | The biggest event of the chapter | 12 s | 480 |
| 4 | The cow close up: a low, wet growl; three variants | Danger, replaces the pitched-down snarl | 3 x 4 s | 480 |
| 5 | The station's dying fluorescent light: buzz, flicker, dropout | The only light in the yard | 10 s | 400 |
| 6 | Someone moving through the corn (rustle, stops, moves) | A stub today (`click` one-shots) | 15 s | 600 |
| 7 | The toilet door: creak and a latch | The door Arman opens | 4 s | 160 |
| 8 | The chapter end: a dark swell that does not resolve | The black card | 15 s | 600 |

About 3 800 credits for the set (a tenth of the balance). Voices (Arman's shout) are a different tool (text to speech)
and need a decision about the Steam disclosure; not in this plan.

## Where the files go

Rendered into a scratch folder first, judged, then converted to mono Ogg (3D one-shots) or stereo WAV loop (beds) and
copied to `assets/audio/sfx/ai/`. Each file gets a row in `assets/audio/SOURCES.csv` (licence `ai-elevenlabs`, the prompt in
the notes, the date) and `gd-sfx-licensing`'s ship gate has to learn that licence before a release build.

## Кратко (RU)

План из 8 звуков для первой главы, самые важные сверху: далёкое мычание коровы в темноте, ночной фон поля,
обрушение моста, рык коровы вблизи, умирающая лампа на заправке, шорох кукурузы, дверь туалета, конец главы.
Всего около 3 800 кредитов. Запрос к сервису: что звучит и как меняется со временем, потом пространство, потом
настроение; без «не»; длительность ровно сколько нужно; одна попытка на звук. Лицензия на использование в продаже и
отметка об ИИ для Steam ещё не проверены.
