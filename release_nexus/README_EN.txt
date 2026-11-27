Dead Channel / Canal Muerto (v2.1.1 — Complete 4-Act Edition + Full English & Spanish Voice/UI Localization + 49-Page Illustrated Novella)
Author: 0utKast
Compatibility: Cyberpunk 2077 2.x — 100% Base Game Compatible (No Phantom Liberty / Zero ep1 dependencies)
Required Core Frameworks: RED4ext, ArchiveXL, TweakXL, Codeware, redscript, Audioware, Cyber Engine Tweaks

OVERVIEW:
Dead Channel is a standalone wired-analog narrative expansion for Cyberpunk 2077 blending isolated off-grid sectors with real Night City environments, freely inspired by William Gibson's Neuromancer (1984) and foundational 1980s cyberpunk fiction.

COMPLETE CAMPAIGN (PHASE 0 + ACTS I–IV + 3 RPG ENDINGS):
- Entry Bridge in Watson (Kabuki): 1986-X Magnetic Tape Archive Sarcophagus under the overpass with native yellow GPS quest routing, 22 unlockable analog CRT dossiers (readable in-world and synced to Journal > Shards), and full Act I–IV replayability without duplicating rewards.
- Phase 0 (Grey Dock & The Grid): Wireless-blackout walled alley (no mobile holo [T] or quickhacks [TAB]), ringing public payphones with Rime, Coffin 44 Capsule Hotel, The Grid calibration room, +1,200 E$, XP, and iconic pistol "Kisaragi Needle" (Lexington).
- Act I (The Broken Beacon, Back Freight Alley & Underground Nerve Clinic): Speak with Vasko and Sable in The Broken Beacon, ambush & optional high-voltage copper capacitor sabotage in the freight yard, Dr. Koga's surgical scan revealing 4 erased hours, contract negotiation with Colonel Mercer, +2,500 E$, 850 XP, and iconic pistol "Sable's Mirror".
- Act II (The Sensora Pyramid): Three-zone infiltration (Control Room, Security Hall, and Cryogenic Vault), 440x440 wired SimStim monitor with Sable, linked CAM-01 / CAM-02 CCTV camera sweep + Kuang-0 turret shutdown, Geneva purge battle alongside Sable, Hex's ROM cartridge revelation (Twist #1), +3,200 E$, 1,100 XP, and iconic rifle "Hex's Firewall".
- Act III (Solstice Orbital Spire & Ivory Villa): High-altitude orbital platform (200 km) with Colonel Mercer, executive elevator descent to Ivory Villa, confrontation with Third Elena and dual boss duel against Kuro and the Villa Sentinel (fighting alongside Sable), Pre-Split Authentication Wedge extraction (Twist #2), +3,800 E$, 1,400 XP, and iconic katana "Ivory Edge".
- Act IV Finale (The Deep Grid & The Ash Shore + 3 RPG Endings):
  * Subzone 4A (Deep Grid, -480 m): Monolithic cyberspace datafort with 3 physical Black ICE barriers breached with Hex's wedge, twin autonomous Black ICE turrets (destroy directly or cut the left coaxial breaker box), and final firewall showdown with Rime before crossing the Frontier Portal.
  * Subzone 4B (The Ash Shore): Dense-fog NW coastline outside Night City featuring Clara's memory echo, a brutalist coastal concrete bunker housing Mnemos, and the 1984 Copper Knife Switch offering 3 distinct endings (Ending A: Synthesis, Ending B: Geneva Protocol, Ending C: Anchor on the Shore), awarding ending keepsake shards, +4,500 E$, 1,800 XP, and iconic tech revolver "Zero Frequency" (Quasar).

CHANGES IN v2.0.0 – v2.1.1:
- Complete 1984 Zero Narrative Rewrite & Expansion: Deepened every act around Zero's mycotoxin exile from The Grid, Dr. Koga's cryo-graphene bridge surgery and 4 surgically erased hours, Elias "Hex" Ward's 1984 Read-Only ROM reveal, Ivory Villa & Third Elena Vane-Kuroda, Deep Grid (-480 m) Black ICE barriers, and The Ash Shore confrontation with Clara and Mnemos at the 1984 Copper Knife Switch.
- Upgraded Bilingual Voiceover & Script (500 Voice Clips + 16 SFX, 708 Localized Entries): Includes 247 English + 253 Spanish studio-mastered voice clips across 12 voiced roles (with a dedicated male Zero protagonist voice and diegetic archivist narrator).
- Clean Paginated Bottom Subtitles & 4K CRT Codex: Replaced clipped full-screen BD text boxes with clean paginated bottom narrator subtitles across all acts while preserving the 4K-readable 1984 CRT Archive Codex.
- Fast Audioware Boot Optimization (DeadChannel.yaml): Slimmed the soundbank manifest from 1.24 MB (4,519 entries) down to 207 KB (727 entries targeting active locales en-us, es-es, and es-mx), eliminating the >100-second Audioware startup bottleneck on launch.
- Free 49-Page Collector's Illustrated Companion Novella ("Dead Channel: Echoes of 1984"): Available separately as an optional PDF download alongside the mod on Nexus Mods and GitHub Releases.

CHANGES IN v1.1.0:
- Diegetic Analog BD / Tape-Splice Transitions with Narrator: replaced hard scene-jump cuts with a full-screen 3840x2160 1986-X Analog BD-SimStim link transition overlay, dedicated magnetic splice SFX (dc_sfx_bd_splice), and 15 bilingual (EN/ES) voiced archivist narrator bridges so off-grid sector streaming happens smoothly behind the link veil (optional [F / X] skip after sector teleport completes).
- 4K CRT Archive Codex Typography & Controller Fix: expanded the 1984 green-phosphor CRT reader popup from 2680x1540 to 3360x1860, scaled body text from 31 px to 46 px, dossier titles to 48 px, directory index rows from 18 px to 28 px, and footer/button hints to 28 px for effortless reading on 4K displays; removed redundant global proceed/UI_Apply handling so pressing A on a directory row never accidentally flips pages.

RELEASE v1.0.0 (INITIAL PUBLIC RELEASE):
- Consolidated Complete 4-Act Campaign (Phase 0 + Acts I–IV + 3 RPG Endings), 100% bilingual EN/ES voicing (404 voice clips + 15 SFX) and 667 localized entries, 22 analog CRT dossiers, live 440x440 SimStim HUD, full anti-Arasaka visual/UI sweep, and final Act I & Act IV Deep Grid / Frontier Portal architectural grounding.
- Source code and documentation repository published on GitHub (https://github.com/0utKast/cyberpunk2077-dead-channel) with official 4K showcase trailer (https://youtu.be/taogYMiLWqQ).

CHANGES IN v0.7.3:
- Act I booth & courtyard placement polish: switched V's sitting pose with Sable in The Broken Beacon from tabletop-lean to relaxed `sit_chair_lean_back` (`2h_on_lap`) and shifted/aimed the booth seat clear of the noodle bowl and bottles (`1637.74, -794.71`, yaw `-63.00`); moved the copper relay switch (`dc_alley_hardwire_box.ent`) off the low concrete curb onto flat open courtyard pavement (`-1672.50, 2385.75, 18.22`).
- Act IV Deep Grid & Phase 0 Grid structural grounding: replaced the stepped hollow tile strips with continuous monolithic cyberspace floor decks (`mikoshi_cs_prison_archi_platform_a.mesh` at exact `Z = -480.00 / -479.99` across `Y = 2015.6..2108.0` and `Z = -320.00` in Phase 0), eliminating all floating road barriers, coaxial cutoff box, and twin Black ICE turrets; added symmetrical black plinths under the Gate 1/2/3 ICE nodes (`dc_grid_ice_node.ent`); grounded the Frontier Portal (`dc_grid_core_portal.ent`) on an extended north plaza with left/right plinths, sill, lintel crossbeam, centered translucent blue veil, and pedestal-mounted console screen.

CHANGES IN v0.7.2:
- Full anti-Arasaka visual & UI sweep: dynamically covered all visible Arasaka 3D signage, corridor logos, and glowing emblems in Act II Security Hall (pillar locker & overhead fascia) and Act III Solstice Orbital Spire (flush 1984 coaxial bulkhead & instrumentation) without touching vanilla world sectors; replaced vanilla "ENTERING A NEW AREA" / minimap location names and hid the Arasaka emblem across all off-grid acts; reassigned all Geneva Division guards, Villa Sentinel, and Kuro to Factions.UnaffiliatedCorpo with non-Arasaka combat outfits (including custom unbranded black-masked Kuro and Sable's matte-black jacket) and removed the remaining text reference on Ivory Edge.
- Fixed SimStim 440x440 HUD freeze after CCTV camera takeover (secondary QuestTrackerGameController instances no longer unregister the active HUD widget), fixed right-edge clipping of [COAX 1984], and lowered/compacted the SimStim panel below 3-line quest objectives.
- Structural & framing fixes: removed the crooked redundant airlock door in Act II Control Room (bound directly to the open vanilla bulkhead threshold), reduced door light bloom, fixed V's surgical chair position in Act I so Dr. Koga is clearly framed above the footrest, added warm key light in Mercer's room, moved Sable clear of the new Act III orbital bulkhead, rotated Act IV Ash Shore Return Terminal away from the distant skyline toward the bunker ramp, and guarded Orbital Station prewarm against rapid enable/disable thrashing.

CHANGES IN v0.7.1:
- Fixed Act IV dialogue hub choice colors: previously, asked/optional investigative choices (!askedClara, !askedMercer, !askedHow, !askedHours, !askedPaths, !askedHex) were rendered yellow and turned blue only after selection. Now optional questions render BLUE and disappear once asked, while only main quest progression choices (and the three Ending choices at the 1984 Core Switch) render YELLOW. In Kabuki's 1986-X hub, Act IV replay also turns BLUE once completed.
- Completed 100% English (en-us) and Spanish (es-es) localization across all 640+ localized entries, 202 bilingual voiced lines per language (404 voice clips total + 15 SFX), synchronized timed subtitles, SimStim telemetry overlays, CRT archive controls, speaker names, quest markers/banners, and an auto-detecting + switchable bilingual CET Studio panel.

SWITCHING TO FULL ENGLISH:
Set Cyberpunk 2077 Settings -> Language -> Text, Subtitles, and Voice-Over all to English to play the entire campaign with original English voices and complete English UI/CRT/journal/HUD text. Switch all three back to Spanish (es-es / es-mx text) at any time for full Spanish voice & text.

INSTALLATION:
1. Install the required open-source frameworks separately (RED4ext, ArchiveXL, TweakXL, Codeware, redscript, Audioware, and Cyber Engine Tweaks — never bundled in this archive).
2. Extract the contents of this ZIP directly into your Cyberpunk 2077 root directory (or install via Vortex / Mod Organizer 2).

PERMISSIONS & CREDITS:
100% Open Permissions: You are free to modify, reuse assets, translate, and redistribute this mod freely with credit.
Built with open-source Cyberpunk 2077 community tools:
- WolvenKit & WolvenKit CLI (WolvenKit Team & REDModding Community)
- RED4ext (WopsS & Contributors)
- ArchiveXL, TweakXL & Codeware (psiberx)
- redscript & redscript-cli (jac3km4)
- Cyber Engine Tweaks (yamashi, maximegmd & Contributors)
- Audioware (cyb3rpsych0s1s / Roms1383)
- Original bilingual voices (EN & ES) & SFX designed with ElevenLabs Voice Design / TTS / Sound Generation and mastered with FFmpeg.
