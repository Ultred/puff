# Puff audio: music, sound effects, juice, haptics

Researched 2026-12-04. Confidence: high = official page opened this session (or two independent sources); medium = one first-hand page; low = search snippet, aggregator, or old. Rows marked "carried" come from Topple's notes (`C:\topple\docs\research\sound.md`, `music.md`, opened 2026-12-02, not re-opened today). Nothing was listened to; mood fit comes from page descriptions. "Mine" = my conclusion or number, not a finding.

## Recommendation (read this)

1. **Music: buy/take one Japanese-flavoured loop pack with a clean licence, build 3 synchronized layers in Godot, do not commission yet.** Best fits found: Wabi-Sabi Loops by mumusi (itch.io, pay-what-you-want, commercial OK, credit optional, "No generative AI", 6 koto loops in 8-bar and 32-bar versions) as the calm Home/menu bed, and TEtoTE_Music "Japanese style #5" ($10+, games and apps allowed, credit not mandatory, koto/shamisen with piano and strings) for run music. Both need a listen: koto ambient may be too calm for a runner, so plan for a light drum/pluck layer made by us or added later (commission only that: short, cheap). Avoid MOMIZIZm "Free Japanese Fantasy Music Pack" (credit required, or a $3 donation) unless a credits screen is fine.
2. **SFX: ~70% from CC0 (Kenney Impact/Interface/Casino, Freesound CC0 filter), ~30% synthesized or layered in-engine.** The musical ones (gulp notes, FLOW levels, FEVER) should be generated in-engine from one pitched pluck/marimba sample on a fixed scale, so they always agree with the music key (mine; the practice is standard, see Juice).
3. **Haptics: `Input.vibrate_handheld(duration_ms, amplitude)` for v1 on both platforms; add the MIT Android plugin for clear/rich effects only if testing on the Redmi shows buzziness.** No verified Godot Core Haptics plugin was found: iOS rich haptics means writing a small iOS plugin (later, with the cloud Mac build). Keep every haptic optional (Settings has haptics) and paired with sound and picture.
4. **Loudness: music about -18 LUFS integrated, SFX peaking -6 dBFS, mastered for a phone speaker with narrow dynamic range; judge on the Redmi speaker, not headphones.** The numbers are low-confidence conventions (see section 1).

## 1. Music

| Claim | Confidence | Source (date) | Supporting text |
|---|---|---|---|
| Wabi-Sabi Loops: 6 koto-based loops, 8-bar and 32-bar (about 96 s) versions, seamless, commercial use OK, credit optional, edits allowed, no gen-AI, 191 MB | medium (one page, summarised by fetch tool) | https://mumusi-c21.itch.io/wabisabiloops (opened 2026-12-04) | "royalty-free, commercial use OK"; "No generative AI was used"; edit/pitch-shift/time-stretch allowed; credit "Music by mumusi" recommended not mandatory |
| Japanese style #5: 10 koto/shamisen tracks with piano/strings, $10+, commercial and games/apps, credit not mandatory, no redistribution or resale | medium | https://tetote-music.itch.io/free-bgm-packs-series-japanese-style-5 (2026-12-04) | permitted: "games, apps"; restrictions: "redistribution, transfer of copies, resale" |
| Free Japanese Fantasy Music Pack (momiziba): 7 tracks, 41 MB, credit required or $3+ donation instead | medium | https://momiziba.itch.io/free-japanese-music-pack (2026-12-04) | "Commercial use allowed. Credit notation required." |
| OpenGameArt has CC0 koto/shamisen items ("Asian Style", "Oriental Somber", "Treacherous Path Loop") | low: search snippet only; the OGA page returned 403 | search result 2026-12-04 | not verified; check licence on the day if used |
| Godot's `AudioStreamSynchronized` plays up to 32 sub-streams in perfect sync with per-layer volume (`set_sync_stream_volume`): the tool for vertical layers | high | https://docs.godotengine.org/en/stable/classes/class_audiostreamsynchronized.html (2026-12-04) | "streams begin at exactly the same time when play is pressed"; max 32 |
| `AudioStreamInteractive` switches clips on next beat or bar with cross-fades: the tool for horizontal changes (menu to run, run to game over) | high | https://docs.godotengine.org/en/stable/classes/class_audiostreaminteractive.html (2026-12-04) | `TRANSITION_FROM_TIME_NEXT_BEAT`: "Transition when the clip playback position reaches the next beat"; also NEXT_BAR, END |
| Mobile loudness: -16 LUFS (K-Lab), -18 LUFS +/-2 (PlayStation portable) are the figures quoted; mobile play suits a small loudness range (5-10 LU) because of noisy places and weak, easily distorted phone speakers | low (aggregated search snippet) / medium for the LU reasoning (2013 article, background) | search 2026-12-04; https://designingsound.org/2013/02/20/different-loudness-ranges-for-console-and-mobile-games (2013) | "games for mobile devices will be played on public transportation"; targets "5-10 LU" for mobile |
| Pixabay music: licence allows commercial use, bars standalone redistribution; most tracks showed Content ID "Registered" (matters for trailers) | high (carried) | Topple music.md, 2026-12-02 | see that file |

**Style (mine, from the brief, no source):** playful reef + sushi-bar: koto/shamisen plucks and light taiko-style percussion over a bouncy bass, marimba or woodblock for the goofy parts, 110 to 130 BPM (faster than Topple's 90-100 to carry speed), major or major-pentatonic so gulp notes always fit (the Japanese in-sen scale also works with the koto; keep gulp notes on the pentatonic subset both share). Keep it light: this is slapstick, not a serious samurai score.

**Adaptive layers (mine, using the Godot nodes above):** one loop length, all layers the same bar count and tempo, so they stay locked. Suggested stack on one `AudioStreamSynchronized`:
| Layer | Plays when | Fade |
|---|---|---|
| A: bed (koto/pad, calm) | always, from Home | stays |
| B: groove (bass + soft percussion) | run starts; volume follows speed multiplier | fade in about 2 bars |
| C: lead (shamisen/marimba melody) | FLOW 2+ | fade 1 bar |
| D: drive (taiko, shaker, hi-energy) | FLOW 4 and FEVER; drops out on a hit | fast fade-out at a hit, fade-in on the next bar line |
| Mega | filter sweep up (high-pass open) plus pitch-neutral boost of D; no new loop | tween on bus effect |
Loop length: 8 to 16 bars (about 16 to 32 s at 120 BPM); the 32-bar Wabi-Sabi loop (about 96 s) is long enough that repetition is unnoticed (page says about 96 s). Hits (bonk) should not stop music: duck 4 dB for 300 ms and drop layer D. Game over: switch via `AudioStreamInteractive` on next beat to a 2 to 3 s sting. Layer files exist only if the pack supplies stems; otherwise make them with a high-pass/low-pass bus effect on the one loop, or commission only stems (see below).

**Commissioning:** an aggregator guide says indie game music "commonly runs from around $50 to several hundred dollars per finished minute" and that "more complicated interactive music structures will increase the cost" (Twine rate guide via search, low confidence; pages not opened). The cheapest sensible commission is stems for 1 to 2 loops of a track you already bought. Ask for: loopable WAV stems, written work-for-hire or perpetual commercial licence covering ads/IAP and stores, no attribution, and a statement of no gen-AI.

**Licences to avoid (checked or carried):** any CC-BY-NC or "no games/apps" pack; "credit required" packs unless you build a credits screen (Settings has room; mine); Pixabay tracks if you plan YouTube trailers (Content ID, carried); Sonniss is SFX-only, not music.

## 2. Sound effects: sources

| Source | Terms | Use for Puff | Confidence |
|---|---|---|---|
| Kenney (Impact, Interface, UI, RPG, Casino, Digital, Sci-fi, Music Jingles; Voiceover Packs) | Pack pages say CC0 (carried, opened 2026-12-02 for Impact/Interface/UI/RPG/Jingles); category list confirmed today, https://kenney.nl/assets/category:Audio | Bonks, UI, pearl chimes, jingles; Casino for coin/win; check zip contents | high (carried) |
| Freesound | CC0 = "You could even sell the sound"; CC-BY needs credit, format `"sound1" by user1 (http://freesound.org/s/soundID/) licensed under CCBY 4.0`; CC-BY-NC "you can't earn any money" (https://freesound.org/help/faq/, opened 2026-12-04) | Water, bubbles, shark roar, bird, cartoon sounds. Filter CC0; never NC | high |
| Sonniss GDC bundles | "No attribution is required"; "Use for AI/ML training is strictly prohibited"; latest GDC 2024, 23.5 GB in 9 parts (https://www.sonniss.com/gameaudiogdc, 2026-12-04) | Big layered hits and ambience (shark, net, jelly): take only the folders needed; do not ship the pack or feed to AI tools | high |
| Pixabay SFX | commercial OK, no standalone redistribution (carried) | Fallback | high (carried) |
| ElevenLabs sound effects | free tier non-commercial; paid "royalty-free in commercial projects", 30 s max (carried) | Gaps only; keep invoice | medium (carried) |

## 3. Sound list (every event in RULES.md)

Priority: P0 = the loop is flat without it; P1 = juice that sells it; P2 = polish. Synth = generate in Godot (AudioStreamGenerator, pitched sample + `pitch_scale`, or bus effects) with no source file needed beyond one or two base samples. All variations: use `AudioStreamRandomizer` (pool, avoid-repeat, `random_pitch`, `random_volume_offset_db`), per Godot class docs (carried from Topple, high). Pitch ranges and dB are mine.

| Event (RULES.md) | Description and layering | Source / synth | Pri |
|---|---|---|---|
| Swim up (hold left) | Barely-there bubbly "bloop" loop or gentle water filter; quiet; no per-frame retrigger | Freesound CC0 "bubbles loop"; or filtered noise synth | P2 |
| Puff grow (hold right) | Rising rubbery squeak/inflate; pitch rises with size `a` (0 to 1) via `pitch_scale` 0.8 to 1.6; add faint creak when fully puffed | Synth: one balloon-stretch sample, pitch tied to size | P0 |
| Puff held fully (O2 drain) | Soft strained wheeze, low volume | Synth/sample loop | P2 |
| Release / boost jet | "Pfffwoosh": air blast with a downward-then-forward Doppler swish; volume and length scale with jet strength; layer a tiny cork pop at the start | Freesound CC0 "air release/whoosh"; synth noise sweep | P0 |
| Gulp bubble | Short wet "blip" plus rising pitched pluck on a scale; one note per gulp climbing C5 to E6 (RULES.md), reset after a gap | Synth: one marimba/pluck sample pitched per scale step, plus tiny "glug" | P0 |
| Overflow (gulp at O2 >= 90) | Gulp note plus a sparkle ping; Mega meter tick that rises with charge | Sample + synth | P1 |
| O2 low warning | Soft heartbeat-like pulse that speeds up; comic gasp at 0 (2.2 s gasp) | Synth pulse; Freesound CC0 cartoon gasp | P1 |
| Faint / game over | Descending sad-trombone "wah wah", then pop | Freesound CC0 "sad trombone short" (carried idea) | P0 |
| Mega ready | Rising shimmer sweep; golden "ding" | Synth sweep + Kenney jingle | P1 |
| Mega puff / giant smash | Big bass-boosted whoomp, gong or taiko hit plus sparkle shower; smashes: crunch + comic "dink" per object, pitched up with a chain | Sonniss/Freesound impacts layered with taiko | P0 |
| Mega ends / hand-over | Deflating squeak into boost whoosh | Synth | P1 |
| Chain / FLOW level up (1 to 5) | Pitched step: each level a higher pluck on the scale plus a shaker accent; sits on the beat (see Juice) | Synth from one pluck | P0 |
| FEVER start | Rising riser, sparkle burst, music layer D enters; short taiko roll | Synth + Kenney jingle | P0 |
| FEVER end / FLOW lost | Short downward slide ("dwoop") and layer D drops | Synth | P1 |
| Bonk (shark, big Puff) | Rubbery BOING + soft thump; vary 3 variants, pitch +/-8% | Freesound CC0 "boing", "cartoon bounce"; Kenney Impact | P0 |
| Hit / game over impact | Louder cartoon smack + comic "ouch" squeak, then music dip | Freesound/Kenney + synth | P0 |
| Shark | Warning: low swell; pass-by: whoosh; bonk as above | Freesound CC0 low drone; whoosh | P1 |
| Moray eel | Reach warning: wet hiss and rising grumble (0.75 s); lunge: snap/chomp; miss: slither whoosh | Freesound CC0 hiss/bite | P1 |
| Seabird | Warning: distant "caw" plus shadow whoosh; dive: screech + splash; carries you: flap | Freesound CC0 seagull | P1 |
| Tiger shark | Chase: heavier swell, faster pulse while it chases; "gives up": relieved breath/exhale | Sonniss/synth | P1 |
| Giant clam | Closing: creaky stone-grind with comic "squeak"; pearl in clam: ding as you slip through; snap shut: clack | Freesound CC0 "creak", "clap" | P1 |
| Fishing net | Rustle pass-through; hit: "thwap" tangle | Freesound CC0 rope/net | P2 |
| Jellyfish | Electric zap and wobbly "bzzt" sting | Freesound CC0 zap + synth | P1 |
| Pearl pickup | Bright glassy chime, pitched randomly within 3 notes; trails: fast arpeggio steps | Kenney Interface/Casino; synth | P0 |
| Buried pearl | Sparkle glitter loop on approach; bigger chime on pickup | Kenney + synth | P2 |
| O2 tank / Bubble Shield / pickups | Fizzy refill glug; shield: soft bubble "bwoop" and pop when used | Freesound CC0 | P1 |
| Warm-up hit (20 O2) | Softer sad "boop" instead of the hard hit | Synth | P1 |
| Blitz appears / race | Smug stinger plus sailfish whoosh; taunts: comic "hah" (voices may come later) | Sample/synth | P2 |
| Run start: Chef Tatsu | Boat shadow rumble; net splash; "THERE you are!" (voice if added; else mumble); BOING (net bounces off spikes); WHOOSH (first boost; **hard sync with the animation**); Chef's fist-shake grumble | Freesound CC0 splash, boing, whoosh; the WHOOSH is the boost sound (see jet) | P0 |
| UI: Play, Specials purchase, Crab Shack buy, pause, back | Tiny taps and register "cha-ching" for purchases | Kenney Interface/UI/Casino | P1 |
| Pearl total count-up on game over | Fast ticking, rising pitch | Kenney | P2 |
| Music: Home, run (layers), game over sting, Mega | See section 1 | Pack + in-engine layering | P0 |
| Ambience: reef | Soft underwater hum and distant bubbles, very low | Freesound CC0 | P2 |

**Synth vs sourced (mine):** synthesize in-engine: puff grow, jet, gulp notes, FLOW steps, risers, O2 pulse (all pitch-driven by game values, no need for files). Source: bonks, creatures, splash, wet foley, jingles, taiko hits. Only hear-tests settle whether the sourced sounds are "cartoon" enough; Topple's notes already list the same search terms (boing, cork pop, squeak toy) for reuse.

**Godot setup reused from Topple (carried, high):** WAV mono 44.1 kHz for short SFX, OGG for music and long loops; `AudioStreamPlayer.max_polyphony` default 1 and the oldest sound is cut off, so set it per sound; buses Master/Music/SFX (+ Voice/UI); latency: Topple found a Godot 4.6 forum thread saying `audio/driver/output_latency` is ignored on Android (single source, medium-low): measure on the Redmi. Audio under 10 MB total was Topple's size target; Puff's music packs are large (191 MB zip is source, trim before shipping, mine).

## 4. Juice, ducking, mixing

| Claim | Confidence | Source | Supporting text |
|---|---|---|---|
| Wwise/CRI middleware docs describe SFX that "trigger on the beat" and pitch to the music's key (bonus/pickup sounds played on the beat with key following the music) | low-medium (search snippet from CRI/Audiokinetic blog results; pages 403 or not opened) | search results 2026-12-04 (criware.com "Synchronizing SFX and Music", "Keeping SFX in Key") | "Sound effects like Bonus/Power Up sounds can be played on the beat with their key changing according to the music" |
| A combo as a sequence of notes that plays a melody makes the player "fill in the musical arrangement" | low (snippet) | same search | same |

My practical rules (opinion, not findings):
- **Gulp notes on a scale, not random pitches.** Ascending scale C5 to E6 is already in RULES.md; use the pentatonic subset (C D E G A) in the game's key so any combination sounds fine over the music. Reset after about 1.5 s with no gulp.
- **Quantize only the FLOW/FEVER cues, not the gulps.** A gulp must be heard on contact (feel); delaying by up to a beat feels laggy. For chain releases (a 0.38 s puff, 0.33 s release rhythm in RULES.md is about 85 BPM) schedule the FLOW-level note to the next 1/8 or 1/16 grid step with a hard cap of about 60 to 80 ms wait (mine); if it would wait longer, play it immediately. Because the player's rhythm sets FLOW, the music tempo does not have to equal 85 BPM, but a tempo of 85, 128 (1.5x) or 170 (2x) keeps the rhythm and the pulse friendly. Verify by playtest.
- **Ducking:** Music bus -4 to -6 dB for 200 to 400 ms under Mega smash, FEVER start, hit and the Chef's WHOOSH; SFX bus compressor with a ceiling (mine). Topple used the same 6 dB tween technique (carried).
- **Priority order for a phone speaker:** 1) hits and warnings (every hazard warns: RULES.md fairness), 2) boost, 3) FLOW/FEVER cues, 4) gulps and pearls, 5) swim/ambience, 6) music beds. Keep rare, important sounds in the 500 Hz to 4 kHz band; phone speakers are weak and distort easily (2013 article, background), so no content depending on bass.
- **Voice slots:** limit simultaneous gulps and pearls (max_polyphony 3) so a bubble set of 6 reads as one arpeggio, not a pile.
- **Warnings must have a sound as well as a picture** (moray 0.75 s red zone, bird shadow 0.8 s): a rising cue that ends right before the strike.

## 5. Haptics

| Claim | Confidence | Source (date) | Supporting text |
|---|---|---|---|
| `Input.vibrate_handheld(duration_ms=500, amplitude=-1.0)`: amplitude 0.0 to 1.0, -1.0 = device default; works on Android, iOS, Web only | high | https://docs.godotengine.org/en/stable/classes/class_input.html (2026-12-04) | "If set to -1.0, the default vibration strength of the device is used." |
| Android needs the `VIBRATE` permission in the export preset or nothing vibrates | high | same | "Requires the VIBRATE permission enabled in export settings" |
| iOS: duration only supported on iOS 13 and later; Web cannot set amplitude; device settings (vibration toggles, do-not-disturb, haptic preferences) may prevent vibration | high | same | same page |
| iOS amplitude: Godot docs do not say whether amplitude is honoured on iOS; I could not read the engine's iOS source (raw GitHub URL 404) | gap | - | treat amplitude as Android-only until tested on a device |
| Android: without amplitude control, "all amplitude values will map to off or on based on whether they are zero or non-zero" (so 0.3 and 1.0 feel the same); check `Vibrator.hasAmplitudeControl` | high | https://developer.android.com/develop/ui/views/haptics/haptics-apis (2026-12-04) | "Non-zero amplitude values are rounded up to 100% on devices without amplitude control." |
| Android: avoid legacy one-shot vibrations for feedback; they can be buzzy; "A good keyclick haptic feedback signal should last between 10 to 20 milliseconds", and the actuator may ring 20 to 50 ms more | high | https://developer.android.com/develop/ui/views/haptics/haptics-principles (2026-12-04) | quoted |
| Android: "Given the choice of buzzy haptics or no haptics for touch feedback, choose no haptics." | high | same | quoted |
| Android: "Too much vibration can be annoying and even numbing ... may lead the user to quickly turn off all haptics"; frequent events "should be very subtle"; important events stronger | high | same | quoted |
| Android: haptics out of sync with sound and picture "can be a bit unsettling"; "strongly recommend co-design of visual, audio, and haptic" | high | same | quoted |
| Android richer effects: predefined `CLICK`, `TICK`, `DOUBLE_CLICK` (Android 10+); primitives composition (Android 11+, check per primitive: one unsupported primitive makes the whole composition fail); `VibrationEffect.Builder` preferred on Android 16 with automatic fallback | high | https://developer.android.com/develop/ui/views/haptics/haptics-apis (2026-12-04) | "If a composition contains even a single primitive that isn't supported ... will fail to play any vibration." |
| Godot plugin for Android rich haptics: "clear and rich haptics, as opposed to the default buzzy haptics that Godot offers"; MIT; `vibratePrimitive`, `vibrateEffect`, `Composition`, `Waveform`; no fallback documented; Godot 4 per topic tags; 21 commits; (snippet: created 2024-12, last push 2025-01) | medium | https://github.com/Mobuos/godot-android-haptics (2026-12-04) | quoted; a small plugin by one author, test before relying on it |
| iOS Core Haptics: iPhone 8 and later; check `capabilitiesForHardware.supportsHaptics`; handle engine reset/stopped | medium (summarised fetch) | https://developer.apple.com/documentation/corehaptics/preparing-your-app-to-play-haptics (2026-12-04) | per fetch summary |
| Apple HIG: use haptics consistently, do not rely on haptics alone, pair with audio and visuals, avoid overuse (battery) | medium-low (fetch tool paraphrase of the HIG page) | https://developer.apple.com/design/human-interface-guidelines/playing-haptics (2026-12-04) | tool-paraphrased; re-read the page before shipping |
| A Godot iOS plugin is a `.a`/`.xcframework` plus a `.gdip`; no ready Godot 4 Core Haptics plugin found | low-medium | search snippets of Godot iOS plugin docs, 2026-12-04 | the Godot "Audio Haptics" asset (https://www.godotengine.org/asset-library/asset/3202) is desktop controllers only (Linux/Windows), not Core Haptics |

**What to buzz (mine, applying the Android rules above; amplitude is Android-only until iOS is tested):**
| Event | Duration / strength | Notes |
|---|---|---|
| Gulp | 10-15 ms, 0.15 | Very frequent: either skip, or only every second gulp; first of a set only |
| Puff grow | none while growing; one 15 ms tick at full puff | Holding a buzz would be buzzy and drain battery |
| Release / boost | 25-35 ms, scaled 0.3 to 0.8 by jet strength | The core feel |
| FLOW level up | 12-20 ms, scale 0.3 rising with level | Pair with the quantized note |
| FEVER start | double tick 20 ms + 20 ms, 0.7 | Rare, strong |
| Bonk | 35-50 ms, 0.8 | |
| Hit (game over) | 70-100 ms, 1.0, once | Max strength reserved for this and Mega |
| Mega smash | 40 ms, 0.9 per big smash, rate-limited to one per 150 ms | |
| Pearl | none (too frequent) | |
| Warning (moray/bird) | optional single 15 ms tick, 0.3 | Sound and picture carry the warning |
Rate-limit the whole system (no vibration within 40 ms of the last, mine). Settings: Haptics on/off, maybe strength light/normal. Test on the Redmi (Xiaomi vibrators vary) and on one iPhone; if the Redmi buzzes, use the Android plugin's primitives.

## Disagreements and gaps

- Mobile LUFS: -16 vs -18 depend on the source (K-Lab vs PlayStation); both are snippet-level here. The authoritative primary pages (Audiokinetic loudness article) returned 403; no measured Redmi loudness available. Settle by measuring on the phone.
- Whether Godot's `vibrate_handheld` honours `amplitude` on iOS: not found; test on a device.
- Whether the Japanese packs' loops are really seamless and adaptive-ready (stems): not verified; no audio was listened to.
- Commission prices come from an aggregator (Twine); no firm quote found.
- Sonniss: the specific files for shark/moray/net not searched.
- Kenney pack contents (zip file names/formats) not checked.
- Beat-quantization specifics (grid, latency cap) are my numbers; the CRI/Audiokinetic pages were not readable.

## Sources

https://docs.godotengine.org/en/stable/classes/class_input.html ; https://docs.godotengine.org/en/stable/classes/class_audiostreamsynchronized.html ; https://docs.godotengine.org/en/stable/classes/class_audiostreaminteractive.html ; https://developer.android.com/develop/ui/views/haptics/haptics-principles ; https://developer.android.com/develop/ui/views/haptics/haptics-apis ; https://developer.apple.com/design/human-interface-guidelines/playing-haptics ; https://developer.apple.com/documentation/corehaptics/preparing-your-app-to-play-haptics ; https://github.com/Mobuos/godot-android-haptics ; https://www.godotengine.org/asset-library/asset/3202 ; https://mumusi-c21.itch.io/wabisabiloops ; https://tetote-music.itch.io/free-bgm-packs-series-japanese-style-5 ; https://momiziba.itch.io/free-japanese-music-pack ; https://kenney.nl/assets/category:Audio ; https://freesound.org/help/faq/ ; https://www.sonniss.com/gameaudiogdc ; https://designingsound.org/2013/02/20/different-loudness-ranges-for-console-and-mobile-games ; Topple notes: C:\topple\docs\research\sound.md, music.md
