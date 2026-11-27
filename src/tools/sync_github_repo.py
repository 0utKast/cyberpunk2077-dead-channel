# -*- coding: utf-8 -*-
"""
sync_github_repo.py
===================
Populates/syncs the clean standalone public GitHub repository tree for Dead Channel at:
  <workspace>/dead_channel/
Preserves `.git/` if already initialized, keeps all compiled `.archive`/`.ogg`/`.wav`/`.zip`
binaries out of Git tracking (the release package ships via GitHub Releases v2.1.1+), and
updates README.md (bilingual EN & ES with full campaign, weapon stats, media showcase,
YouTube trailer, 49-page Illustrated Companion Novella & architecture diagram), CREDITS.md,
LICENSE, source trees, fanfic Typst/PDF package, and release docs.

Usage:
  python mods/dead_channel/tools/sync_github_repo.py
"""

from __future__ import annotations

import re
import shutil
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
SRC_MOD_DIR = TOOLS_DIR.parent
MODS_DIR = SRC_MOD_DIR.parent
WORKSPACE_ROOT = MODS_DIR.parent
MEDIA_PACK_DIR = WORKSPACE_ROOT / "NEXUS_MEDIA_PACK_DEAD_CHANNEL"
REPO_DIR = WORKSPACE_ROOT / "dead_channel"

RELEASE_VERSION = "2.1.1"
GITHUB_REPO_URL = "https://github.com/0utKast/cyberpunk2077-dead-channel"
NEXUS_MOD_URL = "https://www.nexusmods.com/cyberpunk2077/mods/39478"
YOUTUBE_TRAILER_URL = "https://youtu.be/taogYMiLWqQ"


_WIN_USER_TEMP_RE = re.compile(r'("ArchiveFileName"\s*:\s*")C:\\\\Users\\\\[^\\\\"]+\\\\AppData\\\\Local\\\\Temp\\\\[^\\\\"]+\\\\raw\\\\')
_AUDIO_DESKTOP_RE = re.compile(r'C:\\\\Users\\\\[^\\\\"]+\\\\Desktop\\\\([^"\s]+)')
_AUDIO_FFMPEG_RE = re.compile(r'Path\(r"C:\\Users\\[^\\"]+\\AppData\\Local\\Microsoft\\WinGet\\Links\\ffmpeg\.EXE"\)')
_BANDICAM_VID_RE = re.compile(r'pathlib\.Path\(r"C:\\Users\\[^\\"]+\\Documents\\Bandicam\\([^"]+)"\)')
_GEMINI_QA_RE = re.compile(r'pathlib\.Path\(r"C:\\Users\\[^\\"]+\\.gemini\\[^"]+"\)')


def _copy_clean_dir(src: Path, dst: Path, sanitize_cr2w: bool = False) -> int:
    if dst.exists():
        shutil.rmtree(dst)
    dst.mkdir(parents=True, exist_ok=True)
    count = 0
    for f in sorted(src.rglob("*")):
        if f.is_file() and f.name != ".gitkeep":
            rel = f.relative_to(src)
            out = dst / rel
            out.parent.mkdir(parents=True, exist_ok=True)
            if sanitize_cr2w and f.suffix.lower() == ".json":
                text = f.read_text(encoding="utf-8")
                text = _WIN_USER_TEMP_RE.sub(r'\1', text)
                out.write_text(text, encoding="utf-8")
            else:
                shutil.copy2(f, out)
            count += 1
    return count


def _copy_sanitized_tool(src: Path, dst: Path) -> None:
    if src.suffix.lower() == ".py":
        text = src.read_text(encoding="utf-8")
        text = _AUDIO_DESKTOP_RE.sub(lambda m: "~/" + m.group(1).replace("\\\\", "/"), text)
        text = _AUDIO_FFMPEG_RE.sub(
            'Path.home() / "AppData" / "Local" / "Microsoft" / "WinGet" / "Links" / "ffmpeg.EXE"',
            text,
        )
        text = _BANDICAM_VID_RE.sub(
            lambda m: f'pathlib.Path.home() / "Documents" / "Bandicam" / "{m.group(1)}"',
            text,
        )
        text = _GEMINI_QA_RE.sub('DOCS_DIR / "_qa_preview"', text)
        dst.parent.mkdir(parents=True, exist_ok=True)
        dst.write_text(text, encoding="utf-8")
    else:
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)


def _clean_repo_non_git(repo_dir: Path) -> None:
    repo_dir.mkdir(parents=True, exist_ok=True)
    for item in list(repo_dir.iterdir()):
        if item.name == ".git":
            continue
        if item.is_dir():
            shutil.rmtree(item)
        else:
            item.unlink()


def _write_gitignore(repo_dir: Path) -> None:
    content = """# Compiled / binary archives, audio streams, & distribution ZIPs (published in GitHub Releases)
*.archive
*.ogg
*.wav
*.mp3
*.zip
*.rar
*.7z

# Rendered page QA previews
fanfic/preview/
fanfic/assets/frames_qa_grid.jpg

# Python / OS / Env artifacts
__pycache__/
*.pyc
*.pyo
.env
*.tmp
*.bak
*.log
.DS_Store
Thumbs.db
"""
    (repo_dir / ".gitignore").write_text(content, encoding="utf-8")


def _write_license(repo_dir: Path) -> None:
    content = f"""MIT License & 100% Open Modding Permissions

Copyright (c) 2026 OutKast (0utKast)

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software, CR2W entity/character/workspot/journal/localization JSON
templates, ArchiveXL manifests, TweakXL records, redscript source modules
(.reds), Cyber Engine Tweaks Lua scripts, Audioware YAML manifests, Python CR2W
and localization generators, Typst illustrated novella sources, and associated
documentation files (the "Software"), to deal in the Software without
restriction, including without limitation the rights to use, copy, modify,
merge, publish, distribute, sublicense, and/or sell copies of the Software, and
to permit persons to whom the Software is furnished to do so, subject to the
following conditions:

1. Attribution: Explicit credit to the original author (0utKast) and a link to
   the original project repository ({GITHUB_REPO_URL})
   shall be included in all copies, derivative mods, translations, or substantial
   portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
"""
    (repo_dir / "LICENSE").write_text(content, encoding="utf-8")


def _write_credits(repo_dir: Path) -> None:
    content = f"""# Credits, Licenses & Open Modding Policy / Créditos, Licencias y Política de Modding Abierto

## 1. Open Modding Commitment / Compromiso de Modding Abierto (100% Open Permissions)
**Dead Channel / Canal Muerto v{RELEASE_VERSION}** (including its source code, CR2W entity/workspot/journal generators, bilingual EN/ES voice-overs, custom SFX, SimStim HUD, Analog CRT interface, narrative scripts, and the 49-page *Illustrated Companion Novella*) is released under the **MIT License** with **100% Open Modding Permissions**:
- **Modification, Asset Use, Translation & Redistribution:** Explicitly **OPEN**. Any member of the community may inspect, study, modify, translate, port, integrate, or redistribute this mod, its Python CR2W/localization/audio pipelines, Redscript modules, TweakXL records, CET scripts, and Typst novella sources freely, provided explicit credit to the original author (`0utKast`) is included.
- **100% Base Game Compatible (`2.x`, Zero Paid DLC Required):** Built strictly using vanilla `Cyberpunk 2077` `2.x` base-game assets plus open-source REDengine 4 extender frameworks. Zero *Phantom Liberty* (`ep1`) assets or external third-party content packs are used or required.
- **100% Standalone (Zero Third-Party Asset Dependencies):** Requires only standard open-source core frameworks (`RED4ext`, `ArchiveXL`, `TweakXL`, `Codeware`, `redscript`, `Audioware`, and `Cyber Engine Tweaks`), downloaded cleanly from their original authors without bundling their `.dll` or `.exe` binaries inside our release package.

---

## 2. Full Attribution Table / Tabla Completa de Reconocimiento y Autoría

| Component / Componente | Author / Autor Original | License / Permisos | Link / Referencia |
| :--- | :--- | :--- | :--- |
| **Dead Channel / Canal Muerto Engine (Phase 0 + Acts I–IV), 440×440 SimStim HUD, Analog CRT Terminal, Bilingual Script & 49-Page Illustrated Novella** | **OutKast (`0utKast`)** | **MIT License (100% Open Permissions)** | [GitHub]({GITHUB_REPO_URL}) · [Nexus Mods #39478]({NEXUS_MOD_URL}) · [4K Trailer]({YOUTUBE_TRAILER_URL}) |
| **WolvenKit & WolvenKit CLI (`9.1.1`)** | WolvenKit Team & REDModding Community | Open Source | https://github.com/WolvenKit/WolvenKit |
| **RED4ext** | WopsS & Contributors | Open Source | https://github.com/WopsS/RED4ext |
| **ArchiveXL / TweakXL / Codeware** | psiberx | MIT / Open Source | https://github.com/psiberx |
| **redscript & redscript-cli** | jac3km4 | Open Source | https://github.com/jac3km4/redscript |
| **Cyber Engine Tweaks (CET)** | yamashi, maximegmd & Contributors | MIT / Open Source | https://github.com/maximegmd/CyberEngineTweaks |
| **Audioware** | cyb3rpsych0s1s / Roms1383 | Open Source | https://github.com/cyb3rpsych0s1s/audioware |
| **Typst** *(Companion Novella & Script PDFs)* | Typst GmbH & Contributors | Apache-2.0 | https://github.com/typst/typst |
| **Original Bilingual Voice Acting (`247` EN + `253` ES Clips), 4K Showcase Narration & Analog SFX (`16` Clips)** | **Designed & Mastered by `0utKast`** via ElevenLabs Voice Design / Sound Generation & FFmpeg | **100% Open Redistribution in Mod** | https://elevenlabs.io/ |
| **Base Game Engine & Universe** | CD Projekt RED (*Cyberpunk 2077* `2.x` Base Game) | Official Base Game | https://www.cyberpunk.net/ |
"""
    (repo_dir / "CREDITS.md").write_text(content, encoding="utf-8")


def _write_readme(repo_dir: Path) -> None:
    content = f"""# Cyberpunk 2077 — Dead Channel / Canal Muerto (`v{RELEASE_VERSION}`)
### *Off-Grid Wired Analog Cyberpunk Narrative Expansion* — **Complete 5-Part Voiced Campaign** (`Phase 0` + `Acts I–IV` + `3 RPG Endings`) · **100% Bilingual (`EN` & `ES`: `500` Studio Voice Lines + `16` Analog SFX)** · **49-Page Illustrated Companion Novella** · **100% Base Game `2.x`**

[![License: MIT & Open Permissions](https://img.shields.io/badge/License-MIT%20%28100%25%20Open%20Permissions%29-brightgreen.svg)](LICENSE)
[![Nexus Mods #39478](https://img.shields.io/badge/Nexus%20Mods-%2339478-da8e35.svg)]({NEXUS_MOD_URL})
[![YouTube 4K Official Trailer](https://img.shields.io/badge/YouTube-Official%204K%20Trailer-ff0000.svg)]({YOUTUBE_TRAILER_URL})
[![Release v{RELEASE_VERSION}](https://img.shields.io/badge/Release-v{RELEASE_VERSION}%20Complete%204--Act%20Edition-fcee0a.svg)]({GITHUB_REPO_URL}/releases/tag/v{RELEASE_VERSION})
[![Companion Novella 49 Pages](https://img.shields.io/badge/Companion%20Novella-49--Page%20Illustrated%20PDF-ff9e1b.svg)](fanfic/Dead_Channel_Illustrated_Novella_EN.pdf)
[![Cyberpunk 2077 2.x](https://img.shields.io/badge/Cyberpunk%202077-2.x%20Base%20Game%20%280%20ep1%29-00f0ff.svg)](#universal-compatibility)
[![Languages EN & ES](https://img.shields.io/badge/Languages-English%20%26%20Spanish%20%28500%20Lines%29-00e676.svg)](#switching-between-english-and-spanish)

![Dead Channel Header Banner](media/00_HEADER_NEXUS_1920x1080_EN.jpg)

> **🌍 Navigation & Direct Downloads / Navegación y Descarga Directa (`v{RELEASE_VERSION}`):**
> - 🧩 **[Nexus Mods Page (`cyberpunk2077/mods/39478`)]({NEXUS_MOD_URL})**
> - 🎬 **[Watch the Official 4K Trailer on YouTube (`youtu.be/taogYMiLWqQ`)]({YOUTUBE_TRAILER_URL})**
> - 📦 **[Download `DeadChannel_v{RELEASE_VERSION}.zip` (GitHub Release `v{RELEASE_VERSION}`)]({GITHUB_REPO_URL}/releases/tag/v{RELEASE_VERSION})** — *Single Unified Bilingual Build (Full English & Full Spanish Voice-Over + Text Included)*
> - 📖 **[Download `Dead_Channel_Illustrated_Novella_EN.pdf` (`49` Pages — Collector's Edition)](fanfic/Dead_Channel_Illustrated_Novella_EN.pdf)** — *Also attached in GitHub Releases `v{RELEASE_VERSION}`*
> - 🇺🇸 **[English Documentation (Complete Campaign, Novella, Weapons & Install)](#english-documentation)**
> - 🇪🇸 **[Documentación en Español (Campaña Completa, Novela Ilustrada e Instalación)](#documentación-en-español)**
> - ⚖️ **[Credits & Open Modding Permissions (`CREDITS.md`)](CREDITS.md)** · 📜 **[MIT License (`LICENSE`)](LICENSE)**

---

<a name="english-documentation"></a>
# 🇺🇸 English Documentation

## 1. Overview & Premise
> *"The sky above the port was the color of television, tuned to a dead channel."*

**Dead Channel (`v{RELEASE_VERSION}`)** (*Canal Muerto*) is a standalone, fully voiced 4-Act narrative expansion for **Cyberpunk 2077 (`2.x` Base Game — no *Phantom Liberty* DLC required)**, freely inspired by William Gibson's *Neuromancer* (1984) and foundational 1980s analog cyberpunk fiction.

Built from the ground up with isolated off-grid custom sectors blended seamlessly into atmospheric Night City locations, Dead Channel strips away wireless netrunning inside blackout zones—forcing you onto ringing copper payphones, hardwired CCTV chains, green-phosphor 1984 CRT archives, monolithic cyberspace dataforts, and a coaxial **440×440 SimStim HUD** shared live with your operative ally **Sable**.

### What's New in `v2.0.0 – v{RELEASE_VERSION}`
- **Complete 1984 Zero Narrative Rewrite & Expansion:** Expanded every act around Zero's mycotoxin exile from The Grid, Dr. Koga's cryo-graphene bridge surgery and 4 surgically erased hours, Elias "Hex" Ward's 1984 Read-Only ROM reveal, Ivory Villa & Third Elena Vane-Kuroda, Deep Grid (`-480 m`) Black ICE barriers, and The Ash Shore confrontation with Clara and Mnemos.
- **Upgraded Bilingual Voice-Over (`500` Voice Clips + `16` Analog SFX, `708` Localized Keys):** `247` English + `253` Spanish studio-mastered dialogue lines across `12` voiced roles (with dedicated male Zero voice and diegetic archivist narrator).
- **Clean Paginated Bottom Subtitles & 4K CRT Codex:** Replaced clipped full-screen BD text boxes with crisp paginated bottom narrator subtitles across every act alongside the 4K-readable 1984 CRT Archive Codex.
- **Fast Audioware Boot Optimization (`DeadChannel.yaml`):** Slimmed the soundbank manifest from `1.24 MB` (`4,519` entries) down to `207 KB` (`727` entries targeting active locales `en-us`, `es-es`, `es-mx`), cutting Audioware startup overhead from `> 100 s` to near-instant.
- **Free 49-Page Collector's Illustrated Companion Novella:** Read *Dead Channel: Echoes of 1984* ([`Dead_Channel_Illustrated_Novella_EN.pdf`](fanfic/Dead_Channel_Illustrated_Novella_EN.pdf)) featuring bespoke 1984 graphic-novel cover art, 4 collector plates, and 24 4K gameplay stills.

---

## 2. Key Features & Content Scope
- **Complete 5-Stage Story Campaign (`Phase 0` + `Acts I–IV`) + 3 RPG Endings:** Full storyline from Watson's overcast viaduct to an orbital spire (`200 km` altitude), `-480 m` underground Black ICE dataforts, and the fog-shrouded *Ash Shore* coastline, ending with three distinct Quest-Yellow endings (*Synthesis*, *Geneva Protocol*, *Anchor on the Shore*).
- **100% Bilingual Full Voice-Over & Text Localization (`English` & `Spanish`):**
  - **`500` custom studio voice lines** (`247` English + `253` Spanish across `12` voiced roles via Audioware) + **`16` custom analog SFX** (`payphone rings`, `modem handshakes`, `relay snaps`, `ICE shatters`, `tape mechanicals`).
  - **`708` localized EN/ES strings**, clean paginated subtitles, localized speaker tags, quest objectives, banners, Shard lore, and auto-detecting bilingual CET Studio overlay (`[EN/ES]` toggleable on the fly).
- **Interactive 1984 Green-Phosphor Analog CRT Archive (`22` Dossiers):** Native Codeware `InGamePopup` pre-crash CRT terminal playable right in-world from the Kabuki `1986-X` Sarcophagus or Act IV Core Switch—every unlocked dossier automatically syncs to **Journal > Shards**.
- **True Wireless Blackout & Hardwired Systems:** Blocks mobile holocalls (`[T]`) and wireless quickhacks (`[TAB]`) in off-grid corridors, adds wired camera hijacks (`CAM-01` → `CAM-02`), autonomous Black ICE turrets with coaxial cutoff switches, and environmental capacitor traps.
- **Custom Coaxial SimStim HUD (`440×440`) & Active Combat Ally:** Live persistent Kiroshi telemetry synced dynamically across stages and objectives, alongside custom unique NPCs (`8` custom character templates, `6` custom `.workspot` loops, matte-black **Sable** combat ally with custom combat behavior, and custom unbranded **Kuro** penthouse boss fight).
- **Kabuki `1986-X` Bridge & Clean Replayability:** Native yellow GPS quest routing from Night City right to the Kabuki underpass sarcophagus (`-1148.55, 1659.40`), plus clean act-by-act replayability without duplicating eddies or iconic weapons.
- **100% Base Game `2.x` & Open Permissions:** Zero `ep1` (*Phantom Liberty*) dependencies, zero bundled framework `.dll`/`.exe` files, `46` custom CR2W entity assemblies, and `12` clean Redscript modules.

---

## 3. Complete Campaign Breakdown (`Phase 0` – `Act IV` + `3 Endings`)

| Stage | Zone / Subzones | Story Beats, Gameplay Systems & Rewards |
| :--- | :--- | :--- |
| **Entry Bridge** | **Watson (`Kabuki Overpass`)** | Locate the **1986-X Magnetic Tape Archive Sarcophagus** via native yellow GPS map routing. Replay completed acts cleanly anytime or browse the **22 Analog CRT Dossiers**. |
| **Phase 0** | **Grey Dock Alley, Coffin 44 & The Grid (`-320 m`)** | Rain-slick walled alley under **total wireless blackout** (`[T]` holo & `[TAB]` quickhacks offline). Answer copper landline payphones with **Rime**, retrieve the thermal pass and *Kuang-0* diagnostic ROM inside Capsule Hotel **Coffin 44**, and breach **The Grid** calibration walkway. **Reward:** `+1,200 E$`, XP & Iconic pistol ***Kisaragi Needle*** (`Lexington`). |
| **Act I** | **The Broken Beacon, Freight Alley & Pale Nerve Clinic** | Meet bartender **Vasko** and black-jacket operative **Sable** in the north velvet booth of *The Broken Beacon*; survive **Goro & Mako's** back-alley ambush (with optional high-voltage copper relay capacitor sabotage); undergo **Dr. Koga's** cryo-graphene bridge scan exposing **4 erased hours**; negotiate the Sensora black contract with **Colonel Mercer**. **Reward:** `+2,500 E$`, `850 XP` & Iconic tech pistol ***Sable's Mirror*** (`Kenshin`). |
| **Act II** | **The Sensora Pyramid** (*Control Room · Security Hall · Cryogenic Vault*) | Three-stage infiltration under wired **SimStim (`440×440`)** link with Sable. Hijack chained `CAM-01 → CAM-02` closed-circuit feeds and shut down the `Kuang-0` perimeter turret; fight alongside Sable through the **Geneva purge ambush** inside the Cryogenic Vault; extract **Hex's 1984 Read-Only ROM cartridge** (*Twist #1*). **Reward:** `+3,200 E$`, `1,100 XP` & Iconic precision tech rifle ***Hex's Firewall*** (`Achilles`). |
| **Act III** | **Solstice Orbital Spire (`200 km`) & Ivory Villa Penthouse** | Debrief **Colonel Mercer** in orbit (`200 km` altitude above Earth), descend by executive elevator to the **Ivory Villa** timber-and-brass penthouse, confront **Third Elena Vane-Kuroda**, and fight **side-by-side with Sable** in a dual boss duel against **Kuro** and the **Villa Sentinel** to recover the **Pre-Split Authentication Wedge** (*Twist #2*). **Reward:** `+3,800 E$`, `1,400 XP` & Iconic katana ***Ivory Edge***. |
| **Act IV Finale** | **Subzone 4A: The Deep Grid (`-480 m`) & Subzone 4B: The Ash Shore** | Breach a monolithic underground cyberspace datafort through **3 physical Black ICE barriers**, neutralize twin Black ICE turrets (destroy directly or cut the left coaxial breaker box), face **Rime** at the final firewall, and step through the framed **Frontier Portal** to the fog-blanketed NW coast (**The Ash Shore**). Meet **Clara**, enter the brutalist coastal concrete bunker housing **Mnemos**, and throw the **1984 Copper Knife Switch** across **3 Quest-Yellow RPG Endings** (*Ending A: Synthesis*, *Ending B: Geneva Protocol*, *Ending C: Anchor on the Shore*). **Reward:** Ending Keepsake Shard, `+4,500 E$`, `1,800 XP` & Iconic tech revolver ***Zero Frequency*** (`Quasar`). |

---

## 4. Custom Iconic Weapons & Rewards (`DeadChannelCore.yaml`)

| Iconic Weapon | Base Weapon Class | Quality | Verified Iconic Stat Bonuses | Unlock Act |
| :--- | :--- | :---: | :--- | :---: |
| ***Kisaragi Needle*** (`Preset_Lexington_DeadChannel`) | Power Pistol (`Lexington`) | Rare | `+20.0` Chemical Damage · `+14%` Crit Chance · `-20%` Reload Time | Phase 0 |
| ***Sable's Mirror*** (`Preset_Kenshin_DeadChannel`) | Tech Pistol (`Kenshin`) | Epic | `+26.0` Electric Damage · `+16%` Crit Chance · `-22%` Reload Time | Act I |
| ***Hex's Firewall*** (`Preset_Achilles_DeadChannel`) | Tech Precision Rifle (`Achilles`) | Legendary | `+32.0` Electric Damage · `+18%` Crit Chance · `-22%` Reload Time | Act II |
| ***Ivory Edge*** (`Preset_Katana_DeadChannel`) | Blade / Katana | Legendary | `+34.0` Electric Damage · `+40%` Total Crit Chance (`+20%` base + `+20%` mod) · `+0.25` Attacks/sec | Act III |
| ***Zero Frequency*** (`Preset_Quasar_DeadChannel`) | Tech Revolver (`Quasar`) | Legendary | `+38.0` Electric Damage · `+22%` Crit Chance · `-25%` Reload Time | Act IV Finale |

---

## 5. Illustrated Companion Novella (*Dead Channel: Echoes of 1984* — 49 Pages)

| *Dead Channel: Echoes of 1984* — Collector's Edition | Included Free Alongside the Mod |
| :---: | :--- |
| <img src="media/Dead_Channel_Novella_Cover.png" width="320" alt="Dead Channel Illustrated Novella Cover" /> | • **Format:** **`49`-Page Archival PDF** (`170 × 240 mm` dark smoked-carbon editorial layout compiled with Typst)<br>• **Direct PDF Link:** [`fanfic/Dead_Channel_Illustrated_Novella_EN.pdf`](fanfic/Dead_Channel_Illustrated_Novella_EN.pdf)<br>• **Artwork:** Custom 1984 graphic-novel **Cover** + **4 Collector Plates** (*Grey Dock*, *The Read-Only Ghost*, *The Ivory Seal & Wedge*, *The Bunker at Ash Shore*) + **24 `1920×1080` In-Game Plates** captured from `v{RELEASE_VERSION}`<br>• **Faithful Adaptation:** Features verbatim dialogue across all 4 acts + Phase 0, Dramatis Personae, In-World Tape Dossier callouts, and an Appendix documenting all **3 RPG Endings** and **5 Iconic Weapons**.<br>• **Reproducible Source:** Full Typst sources (`fanfic/dead_channel_novella.typ`, `chapters/`, `theme.typ`, `build_novella.py`) included under MIT Open Permissions! |

---

## 6. In-Game Screenshot Showcase (`1920×1080`)

| Kabuki `1986-X` Magnetic Sarcophagus (Entry Bridge) | 1984 Green-Phosphor Analog CRT Archive UI |
| :---: | :---: |
| ![Kabuki 1986-X Sarcophagus](media/01_Kabuki_1986X_Magnetic_Sarcophagus.jpg) | ![Analog CRT UI](media/02_Analog_CRT_Archive_Terminal_UI.jpg) |
| **Grey Dock Ringing Copper Payphone (Phase 0)** | **First Meeting with Sable at The Broken Beacon (Act I)** |
| ![Grey Dock Payphone](media/04_Phase0_Ringing_Landline_Payphone.jpg) | ![Broken Beacon Sable](media/07_Act1_Sable_Velvet_Booth_Meeting.jpg) |
| **Dr. Koga's Underground Nerve Clinic (Act I)** | **Sensora Pyramid 440×440 SimStim Surveillance Deck (Act II)** |
| ![Dr Koga Clinic](media/09_Act1_Dr_Koga_Underground_Nerve_Clinic.jpg) | ![Sensora SimStim Deck](media/11_Act2_Sensora_SimStim_Surveillance_Deck.jpg) |
| **Chained `CAM-01` CCTV Hijack & Turret Shutdown (Act II)** | **Debriefing Colonel Mercer at 200 km Altitude (Act III)** |
| ![CCTV Hijack](media/12_Act2_Chained_CCTV_Camera_Hijack.jpg) | ![Solstice Orbital Spire](media/15_Act3_Solstice_Orbital_Spire_Mercer.jpg) |
| **Ivory Villa Dual Boss Duel Alongside Sable (Act III)** | **Coastal Bunker, Mnemos & 1984 Core Switch — 3 Endings (Act IV)** |
| ![Ivory Villa Kuro Duel](media/17_Act3_Ivory_Villa_Kuro_Duel_With_Sable.jpg) | ![Ash Shore 1984 Switch](media/20_Act4_Ash_Shore_Bunker_And_1984_Switch.jpg) |

---

<a name="universal-compatibility"></a>
## 7. Compatibility, Requirements & Installation
- **Game Version:** **Cyberpunk 2077 `2.x` — 100% Base Game Compatible** (*Phantom Liberty* / `ep1` is **NOT** required).
- **Required Open-Source Core Frameworks** *(install separately — never bundled inside this mod's `.zip`)*:
  [RED4ext](https://github.com/WopsS/RED4ext) · [ArchiveXL](https://github.com/psiberx/cp2077-archive-xl) · [TweakXL](https://github.com/psiberx/cp2077-tweak-xl) · [Codeware](https://github.com/psiberx/cp2077-codeware) · [redscript](https://github.com/jac3km4/redscript) · [Audioware](https://github.com/cyb3rpsych0s1s/audioware) · [Cyber Engine Tweaks](https://github.com/maximegmd/CyberEngineTweaks)
- **Installation:**
  1. Ensure all required frameworks listed above are installed and up to date.
  2. Download **`DeadChannel_v{RELEASE_VERSION}.zip`** from **[Nexus Mods #39478]({NEXUS_MOD_URL})** or **[GitHub Releases (`v{RELEASE_VERSION}`)]({GITHUB_REPO_URL}/releases/tag/v{RELEASE_VERSION})**.
  3. Install via **Vortex** / **Mod Organizer 2** or extract the contents of the `.zip` directly into your `Cyberpunk 2077` root directory (`archive/`, `bin/`, `r6/`).
  4. Play on any save once past the Prelude (`SceneTier == 1`): look for **`Dead Channel`** in your Journal or follow the native yellow GPS path to Watson / Kabuki.

<a name="switching-between-english-and-spanish"></a>
### Switching Between English and Spanish (`EN` / `ES`)
`DeadChannel_v{RELEASE_VERSION}.zip` ships **both full voice-overs and complete UI localizations** in one package:
- Set **Cyberpunk 2077 → Settings → Language → Text, Subtitles, and Voice-Over** to **English** (or **Spanish / Español**) to experience all `247` English / `253` Spanish voiced lines, paginated bottom subtitles, 1984 CRT dossiers, SimStim telemetry, Journal entries, and speaker names in that language.
- The included **CET Studio Panel** (`Dead Channel / Canal Muerto — Studio`) auto-detects your UI language and also offers a live `[UI: EN / ES]` switch button.

---

## 8. Repository Architecture & Reproducible Build Pipeline

```mermaid
flowchart LR
    subgraph SRC["Mod Source Tree (src/)"]
        RS["redscript (12 Modules)
Acts 0–IV · SimStim HUD · CRT UI · WorldLock"]
        TW["TweakXL & ArchiveXL
DeadChannelCore · Actors · DeadChannel.xl"]
        CR2W["WolvenKit CR2W JSON
46 Entities · 8 NPCs · 6 Workspots · 708 Locs"]
        AUD["Audioware + CET
DeadChannel.yaml (727 Fast-Boot IDs · 500 Voices + 16 SFX)"]
    end

    subgraph NOVELLA["Companion Book (fanfic/)"]
        TYP["Typst 170×240 mm + 5 1984 Art Plates + 24 Stills
Dead_Channel_Illustrated_Novella_EN.pdf (49p)"]
    end

    subgraph TOOLS["Reproducible Python Builders (src/tools/)"]
        GEN["CR2W, Journal & Audio Pipelines
generate_sectors · custom_npcs · journal_loc · audio"]
        SYNC["sync_github_repo.py
Clean Repo Tree Export (Zero Binaries/Secrets)"]
    end

    TOOLS --> SRC
    SRC -->|"WolvenKit.CLI RDAR + redscript-cli QA"| REL["GitHub Release v{RELEASE_VERSION}
DeadChannel_v{RELEASE_VERSION}.zip + Novella PDF"]
    NOVELLA --> REL
```

```text
cyberpunk2077-dead-channel/
├── README.md                  # Full bilingual documentation (EN & ES)
├── LICENSE                    # MIT License & 100% Open Modding Permissions
├── CREDITS.md                 # Full attribution for frameworks, voices & tools
├── media/                     # Banners, 10 curated screenshots & Novella Cover
├── docs/                      # Master narrative design blueprint & full v2.1 script PDF
├── fanfic/                    # 49-Page Illustrated Companion Novella PDF + Typst sources & plates
├── release_nexus/             # Plain-text README_EN.txt, LEEME_ES.txt & Nexus BBCode
└── src/
    ├── mod.json               # Build manifest & compatibility flags (0 ep1)
    ├── redscript/             # Core/ & Acts/ (12 modular .reds source files)
    ├── tweaks/                # TweakXL YAML (items, weapons, mappins, actors)
    ├── archivexl/             # ArchiveXL resource registration (.xl)
    ├── audioware/             # Slimmed fast-boot Audioware manifest (DeadChannel.yaml)
    ├── cet/                   # Cyber Engine Tweaks bilingual Studio overlay (init.lua)
    ├── wolvenkit_cr2w/        # Serialized CR2W JSONs (characters, entities, journal, loc, workspots)
    └── tools/                 # Python generators, script exporter & GitHub repo sync tool
```

---

<a name="documentación-en-español"></a>
# 🇪🇸 Documentación en Español

![Banner Panorámico Dead Channel](media/00_BANNER_PANORAMICO_1400x400_EN.jpg)

## 1. Descripción General (`v{RELEASE_VERSION}`)
**Canal Muerto (`v{RELEASE_VERSION}`)** (*Dead Channel*) es una expansión narrativa independiente y íntegramente doblada en **4 Actos + Fase 0** para el **Juego Base de Cyberpunk 2077 (`2.x`, sin requerir *Phantom Liberty* / cero dependencias `ep1`)**, inspirada libremente en *Neuromante* (1984) de William Gibson y la ciencia ficción ciberpunk analógica de los años 80.

- **🧩 [Página en Nexus Mods (`cyberpunk2077/mods/39478`)]({NEXUS_MOD_URL})**
- **🎬 [Ver el Tráiler Oficial en 4K (YouTube)]({YOUTUBE_TRAILER_URL})**
- **📦 [Descargar `DeadChannel_v{RELEASE_VERSION}.zip` en GitHub Releases (`v{RELEASE_VERSION}`)]({GITHUB_REPO_URL}/releases/tag/v{RELEASE_VERSION})**
- **📖 [Leer o descargar la Novela Ilustrada de 49 Páginas (`Dead_Channel_Illustrated_Novella_EN.pdf`)](fanfic/Dead_Channel_Illustrated_Novella_EN.pdf)**

## 2. Novedades y Contenido Completo (`v2.0.0 – v{RELEASE_VERSION}`)
- **Historia reescrita y ampliada (`Zero 1984`):** Profundización en todos los actos (exilio por micotoxina de La Rejilla, cirugía de puente de grafeno del Dr. Koga y las 4 horas borradas, cartucho ROM de solo lectura de Hex en 1984, Villa Marfil y Tercera Elena Vane-Kuroda, La Rejilla Profunda a `-480 m` y La Orilla de Ceniza junto a Clara y Mnemos).
- **Doblaje y localización integral ES/EN (`500` clips + `16` SFX + `708` claves):** `253` clips de voz en español + `247` en inglés en `12` roles doblados (con voz masculina propia para Zero y narrador de archivo), **subtítulos inferiores paginados limpios** sin recortes en pantalla, **Archivo CRT Analógico 1984 con `22` expedientes en 4K** sincronizados con `Diario > Pinchos` y panel bilingüe automático en **Cyber Engine Tweaks**.
- **Arranque ultrarrápido de Audioware:** Manifiesto `DeadChannel.yaml` optimizado de `1,24 MB` (`4.519` entradas) a `207 KB` (`727` entradas activas para `en-us`, `es-es`, `es-mx`) para eliminar la espera al iniciar el juego.
- **Novela Ilustrada Complementaria Gratuita (`49` páginas):** Edición de coleccionista PDF con portada propia, `4` láminas artísticas estilo 1984, `24` capturas 4K del mod y apéndice completo de finales y armas icónicas.

## 3. Recompensas y Armas Icónicas
| Arma Icónica | Clase | Calidad | Bonificaciones verificadas | Acto |
| :--- | :--- | :---: | :--- | :---: |
| ***Aguja de Kisaragi*** | Pistola (`Lexington`) | Rara | `+20.0` daño químico · `+14 %` prob. crítico · `-20 %` tiempo recarga | Fase 0 |
| ***Espejo de Sable*** | Pistola tecnológica (`Kenshin`) | Épica | `+26.0` daño eléctrico · `+16 %` prob. crítico · `-22 %` tiempo recarga | Acto I |
| ***Cortafuegos de Hex*** | Fusil de precisión tec. (`Achilles`) | Legendaria | `+32.0` daño eléctrico · `+18 %` prob. crítico · `-22 %` tiempo recarga | Acto II |
| ***Filo de Marfil*** | Katana | Legendaria | `+34.0` daño eléctrico · `+40 %` prob. crítico total · `+0.25` ataques/s | Acto III |
| ***Frecuencia Cero*** | Revólver tecnológico (`Quasar`) | Legendaria | `+38.0` daño eléctrico · `+22 %` prob. crítico · `-25 %` tiempo recarga | Final Acto IV |

## 4. Instalación y Permisos Abiertos
1. Instala por separado los frameworks *open-source* requeridos (**RED4ext**, **ArchiveXL**, **TweakXL**, **Codeware**, **redscript**, **Audioware** y **Cyber Engine Tweaks** — nunca van empaquetados en este `.zip`).
2. Descarga **`DeadChannel_v{RELEASE_VERSION}.zip`** desde **[Nexus Mods #39478]({NEXUS_MOD_URL})** o **[GitHub Releases (`v{RELEASE_VERSION}`)]({GITHUB_REPO_URL}/releases/tag/v{RELEASE_VERSION})** y extráelo en la carpeta raíz de **Cyberpunk 2077** (o instálalo con Vortex / Mod Organizer 2).
3. En **Ajustes → Idioma** de Cyberpunk 2077 elige **Español** o **English** (Texto, Subtítulos y Voces) para disfrutar al instante del doblaje y textos completos en tu idioma.
4. **Permisos 100 % Abiertos (`MIT License`):** Puedes estudiar, modificar, traducir y redistribuir libremente cualquier componente citando a `0utKast` y enlazando este repositorio.
"""
    (repo_dir / "README.md").write_text(content, encoding="utf-8")


def main() -> None:
    _clean_repo_non_git(REPO_DIR)
    _write_gitignore(REPO_DIR)
    _write_license(REPO_DIR)
    _write_credits(REPO_DIR)
    _write_readme(REPO_DIR)

    # 1. Media: header, wide banner, 10 curated 1920x1080 screenshots & Novella cover
    media_dst = REPO_DIR / "media"
    media_dst.mkdir(parents=True, exist_ok=True)
    headers = (
        MEDIA_PACK_DIR / "01_CABECERAS_MOD_NEXUS" / "00_HEADER_NEXUS_1920x1080_EN.jpg",
        MEDIA_PACK_DIR / "01_CABECERAS_MOD_NEXUS" / "00_BANNER_PANORAMICO_1400x400_EN.jpg",
    )
    showcase = (
        "01_Kabuki_1986X_Magnetic_Sarcophagus.jpg",
        "02_Analog_CRT_Archive_Terminal_UI.jpg",
        "04_Phase0_Ringing_Landline_Payphone.jpg",
        "07_Act1_Sable_Velvet_Booth_Meeting.jpg",
        "09_Act1_Dr_Koga_Underground_Nerve_Clinic.jpg",
        "11_Act2_Sensora_SimStim_Surveillance_Deck.jpg",
        "12_Act2_Chained_CCTV_Camera_Hijack.jpg",
        "15_Act3_Solstice_Orbital_Spire_Mercer.jpg",
        "17_Act3_Ivory_Villa_Kuro_Duel_With_Sable.jpg",
        "20_Act4_Ash_Shore_Bunker_And_1984_Switch.jpg",
    )
    copied_media = 0
    for h in headers:
        shutil.copy2(h, media_dst / h.name)
        copied_media += 1
    for sc in showcase:
        shutil.copy2(MEDIA_PACK_DIR / "02_20_CAPTURAS_GALERIA_1920x1080" / sc, media_dst / sc)
        copied_media += 1
    novella_cover_src = SRC_MOD_DIR / "fanfic" / "assets" / "art" / "cover.png"
    if novella_cover_src.is_file():
        shutil.copy2(novella_cover_src, media_dst / "Dead_Channel_Novella_Cover.png")
        copied_media += 1

    # 2. Clean source tree (zero compiled .archive / .ogg / .zip binaries or secrets)
    src_dst = REPO_DIR / "src"
    rs_count = _copy_clean_dir(SRC_MOD_DIR / "files" / "r6" / "scripts" / "DeadChannel", src_dst / "redscript")
    cr2w_count = _copy_clean_dir(SRC_MOD_DIR / "wolvenkit_src" / "archive" / "dead_channel", src_dst / "wolvenkit_cr2w", sanitize_cr2w=True)
    tw_count = _copy_clean_dir(SRC_MOD_DIR / "files" / "r6" / "tweaks" / "DeadChannel", src_dst / "tweaks")

    (src_dst / "archivexl").mkdir(parents=True, exist_ok=True)
    shutil.copy2(SRC_MOD_DIR / "files" / "archive" / "pc" / "mod" / "DeadChannel.xl", src_dst / "archivexl" / "DeadChannel.xl")

    (src_dst / "audioware").mkdir(parents=True, exist_ok=True)
    shutil.copy2(
        SRC_MOD_DIR / "files" / "r6" / "audioware" / "DeadChannel" / "DeadChannel.yaml",
        src_dst / "audioware" / "DeadChannel.yaml",
    )

    (src_dst / "cet").mkdir(parents=True, exist_ok=True)
    cet_init = SRC_MOD_DIR / "files" / "bin" / "x64" / "plugins" / "cyber_engine_tweaks" / "mods" / "DeadChannel" / "init.lua"
    shutil.copy2(cet_init, src_dst / "cet" / "init.lua")

    (src_dst / "tools").mkdir(parents=True, exist_ok=True)
    tool_names = (
        "generate_sectors_and_entities.py",
        "generate_custom_npcs_and_workspots.py",
        "generate_journal_and_loc.py",
        "generate_dead_channel_audio.py",
        "export_guion_docs.py",
        "sync_github_repo.py",
        "audio_durations.json",
        "custom_voices.json",
        "tts_en_hashes.json",
        "tts_es_hashes.json",
    )
    copied_tools = 0
    for tname in tool_names:
        tsrc = TOOLS_DIR / tname
        if tsrc.is_file():
            _copy_sanitized_tool(tsrc, src_dst / "tools" / tname)
            copied_tools += 1

    shutil.copy2(SRC_MOD_DIR / "mod.json", src_dst / "mod.json")

    # 3. 49-Page Illustrated Companion Novella (PDF + Typst source + bespoke plates + 24 stills; skip preview/)
    fanfic_src = SRC_MOD_DIR / "fanfic"
    fanfic_dst = REPO_DIR / "fanfic"
    fanfic_files = 0
    if fanfic_src.is_dir():
        for fname in ("Dead_Channel_Illustrated_Novella_EN.pdf", "dead_channel_novella.typ", "theme.typ", "build_novella.py", "extract_frames.py"):
            f = fanfic_src / fname
            if f.is_file():
                _copy_sanitized_tool(f, fanfic_dst / fname)
                fanfic_files += 1
        fanfic_files += _copy_clean_dir(fanfic_src / "chapters", fanfic_dst / "chapters")
        fanfic_files += _copy_clean_dir(fanfic_src / "assets" / "art", fanfic_dst / "assets" / "art")
        fanfic_files += _copy_clean_dir(fanfic_src / "assets" / "frames", fanfic_dst / "assets" / "frames")

    # 4. Design & narrative script docs
    docs_dst = REPO_DIR / "docs"
    docs_dst.mkdir(parents=True, exist_ok=True)
    copied_docs = 0
    for dpath in (
        WORKSPACE_ROOT / "docs" / "PLAN_MAESTRO_PROYECTO_CANAL_MUERTO.md",
        SRC_MOD_DIR / "docs" / "GUION_NARRATIVO_COMPLETO_DEAD_CHANNEL.md",
        SRC_MOD_DIR / "docs" / "GUION_NARRATIVO_COMPLETO_DEAD_CHANNEL_v2.1.pdf",
    ):
        if dpath.is_file():
            shutil.copy2(dpath, docs_dst / dpath.name)
            copied_docs += 1

    rel_dst = REPO_DIR / "release_nexus"
    rel_dst.mkdir(parents=True, exist_ok=True)
    for doc_name in (
        "NEXUS_DESCRIPTION_BBCODE.txt",
        "NEXUS_RELEASE_V1_0_0_SUMMARY.txt",
        "README_EN.txt",
        "LEEME_ES.txt",
    ):
        src_doc = SRC_MOD_DIR / "docs" / doc_name
        if src_doc.is_file():
            shutil.copy2(src_doc, rel_dst / doc_name)

    print(
        f"[SYNC OK] {REPO_DIR} | media={copied_media}, reds={rs_count}, tweaks={tw_count}, "
        f"cr2w_json={cr2w_count}, tools={copied_tools}, fanfic_files={fanfic_files}, docs={copied_docs}"
    )


if __name__ == "__main__":
    main()
