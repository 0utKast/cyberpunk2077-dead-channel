"""
Generates bilingual (ES / EN, including V fem & male) dialogue voice clips and analog SFX
for Canal Muerto / Dead Channel (Phase 0 — Vertical Slice) using ElevenLabs + FFmpeg:
  - files/r6/audioware/DeadChannel/audio/{es,en,sfx}/*.ogg
  - files/r6/audioware/DeadChannel/DeadChannel.yaml
  - tools/custom_voices.json
  - tools/audio_durations.json
  - ~/Audicion_Voces_Canal_Muerto/Rime_{ES,EN}_Candidata_0X.wav

Security: reads ELEVENLABS_API_KEY via cp2077_config.load_env_var without ever logging it.
Idempotent: skips existing .ogg files > 1024 bytes unless --force / --force-voices is passed.
"""

from __future__ import annotations

import argparse
import base64
import concurrent.futures
import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
import wave
from pathlib import Path
from typing import Any

import numpy as np
import yaml

MOD_ROOT = Path(__file__).resolve().parent.parent
WORKSPACE_ROOT = MOD_ROOT.parent.parent
sys.path.insert(0, str(WORKSPACE_ROOT / "scripts"))

import cp2077_config as cfg  # noqa: E402

AUDIO_ROOT = MOD_ROOT / "files" / "r6" / "audioware" / "DeadChannel"
AUDIO_ES_DIR = AUDIO_ROOT / "audio" / "es"
AUDIO_EN_DIR = AUDIO_ROOT / "audio" / "en"
AUDIO_SFX_DIR = AUDIO_ROOT / "audio" / "sfx"
MANIFEST_YAML = AUDIO_ROOT / "DeadChannel.yaml"
DURATIONS_JSON = MOD_ROOT / "tools" / "audio_durations.json"
CUSTOM_VOICES_JSON = MOD_ROOT / "tools" / "custom_voices.json"
TTS_ES_HASHES_JSON = MOD_ROOT / "tools" / "tts_es_hashes.json"
TTS_EN_HASHES_JSON = MOD_ROOT / "tools" / "tts_en_hashes.json"
V_2077_IDS: set[str] = {
    "dc_p0_v_bridge_react",
    "dc_narr_p0_outro_v",
    "dc_a4_v_outro_a",
    "dc_a4_v_outro_b",
    "dc_a4_v_outro_c",
}
AUDITION_DIR = Path.home() / "Desktop" / "Audicion_Voces_Canal_Muerto"

DEFAULT_MODEL_ID = "eleven_v3"
FALLBACK_MODEL_ID = "eleven_multilingual_v2"
VOICE_DESIGN_MODEL_ID = "eleven_ttv_v3"

# Reuse V (fem/male) custom voice IDs for consistent protagonist identity across projects
SEEDED_VOICES: dict[str, dict[str, str]] = {
    "v_fem": {"es": "yKSdWc9iLoqy8SKr3vVg", "en": "vxoKa9xE9HoypzlDGiGk"},
    "v_male": {"es": "zIybPyqdVFC18UIjxJ7x", "en": "bXIrwX7pHsqRGsEHMrWA"},
}

VOICE_DESIGN_SPECS: dict[str, dict[str, dict[str, Any]]] = {
    "rime": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Rime_ES",
            "f0_band": (125.0, 160.0, 195.0),
            "voice_description": (
                "Voz de mujer adulta en español neutro peninsular, registro grave-medio, "
                "serena, fría, analítica e inquietantemente precisa. Dicción de estudio cristalina, "
                "cadencia pausada y calculada de inteligencia estratégica nocturna, sin dramatismos ni timbre infantil."
            ),
            "sample_text": (
                "No busques cobertura en tu holoteléfono, Cero; en Dársena Gris no existe red inalámbrica ni satélites escuchando. "
                "Camina junto a las cabinas de monedas bajo la lluvia, descuelga la línea fija y sube al cuarto del Ataúd cuarenta y cuatro."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Rime_EN",
            "f0_band": (125.0, 160.0, 195.0),
            "voice_description": (
                "Mature adult female voice in neutral American English, low-mid register, calm, cool, "
                "analytical, and eerily precise. Crisp studio diction with measured nocturnal pacing, "
                "quiet authority and zero theatricality, never shrill or childlike."
            ),
            "sample_text": (
                "Stop checking your holophone, Zero; Grey Dock runs zero wireless bandwidth and no satellites reach this frequency. "
                "Walk past the coin booths in the rain, lift the landline receiver, and head inside Coffin Forty-Four."
            ),
        },
    },
    "sable": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Sable_ES",
            "f0_band": (135.0, 158.0, 190.0),
            "voice_description": (
                "Voz femenina adulta de unos treinta y dos años en español neutro peninsular, contralto seca y ahumada, "
                "pragmática, cortante y segura de sí misma como una mercenaria veterana de cine negro. "
                "Dicción limpia de estudio sin tono juvenil ni exageración."
            ),
            "sample_text": (
                "Siéntate despacio, Cero. En Dársena Gris nadie dispara por diversión ni trabaja gratis. "
                "Coge la llave del relé eléctrico, cruza ese patio cubierto y no me hagas recoger tus electrodos del suelo."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Sable_EN",
            "f0_band": (135.0, 158.0, 190.0),
            "voice_description": (
                "Adult woman early thirties in crisp American English, low smoky contralto, pragmatic, clipped, "
                "and street-hardened noir mercenary tone. Clean studio diction, dry confidence, never breathy teen or shrill."
            ),
            "sample_text": (
                "Sit down slow, Zero. Nobody burns ammo for charity in Grey Dock and nobody asks questions for free. "
                "Take the copper relay key, clear the freight yard, and don't make me drag your wire out of the rain."
            ),
        },
    },
    "mercer": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Mercer_ES",
            "f0_band": (88.0, 114.0, 145.0),
            "voice_description": (
                "Voz de hombre maduro de cincuenta años en español peninsular sobrio, barítono militar contenido y frío, "
                "cadencia pausada, impecable control emocional y autoridad inquietante bajo una máscara cortés."
            ),
            "sample_text": (
                "El doctor ha hecho su trabajo y nuestro fideicomiso ha liquidado la factura, muchacho. "
                "Tienes ante ti un contrato limpio por cable, un cartucho sellado bajo llave y una última oportunidad de volver a proyectar."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Mercer_EN",
            "f0_band": (88.0, 114.0, 145.0),
            "voice_description": (
                "Mature man early fifties in neutral American English, controlled military baritone, clipped precision, "
                "eerily composed and polite yet coldly intimidating. Crisp studio vocal clarity."
            ),
            "sample_text": (
                "The surgeon completed his work and our Geneva trust cleared every cent of your debt. "
                "Before you lies one hardwired contract, a sealed archive tape, and your sole path back onto the wire."
            ),
        },
    },
    "vasko": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Vasko_ES",
            "f0_band": (85.0, 108.0, 142.0),
            "voice_description": (
                "Voz masculina grave de tabernero veterano de casi sesenta años en español peninsular, "
                "timbre rasposo y cansado pero perfectamente inteligible, tono descreído de viejo lobo de muelle."
            ),
            "sample_text": (
                "Ojos quemados y abrigo empapado... Escarcha llamó a mi cabina de pared hace diez minutos. "
                "La mujer de los espejos en los ojos espera al fondo del reservado, lejos de la puerta y las preguntas tontas."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Vasko_EN",
            "f0_band": (85.0, 108.0, 142.0),
            "voice_description": (
                "Weathered dockside bartender in his late fifties speaking neutral American English, gravelly low bass-baritone, "
                "world-weary noir cadence, gravelly yet crystal-clear studio articulation."
            ),
            "sample_text": (
                "Burned-out eyes and a rain-soaked coat... Rime rang my wall phone ten minutes back. "
                "The woman with mirror lenses is waiting in the dark booth north, clear of the street doors."
            ),
        },
    },
    "koga": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Koga_ES",
            "f0_band": (95.0, 122.0, 152.0),
            "voice_description": (
                "Voz masculina adulta de cirujano clandestino de sesenta años en español neutro, "
                "barítono seco, sereno y clínico, dicción meticulosa y calma casi quirúrgica al explicar un diagnóstico."
            ),
            "sample_text": (
                "Quédate quieto sobre la mesa metálica, Cero. No trabajo con anestesia digital ni redes abiertas. "
                "Tus nervios muestran una cicatriz quirúrgica demasiado limpia donde faltan exactamente cuatro horas de memoria."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Koga_EN",
            "f0_band": (95.0, 122.0, 152.0),
            "voice_description": (
                "Sixty-year-old underground neurosurgeon speaking crisp English, dry calm baritone, measured clinical cadence "
                "with quiet precision and clear studio diction."
            ),
            "sample_text": (
                "Hold still on the steel bench, Zero. No wireless diagnostics or digital anesthesia here. "
                "Your synaptic scan reveals a clean excision scar where exactly four hours of memory should sit."
            ),
        },
    },
    "goro": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Goro_ES",
            "f0_band": (90.0, 118.0, 150.0),
            "voice_description": (
                "Voz masculina adulta de matón o guardia de muelle de treinta y cinco años en español peninsular, "
                "registro grave y áspero, brusco, tenso y amenazante, con proyección firme y clara."
            ),
            "sample_text": (
                "¡Quietos ahí en la lluvia! Nadie cruza este patio de carga hacia la clínica sin pagar peaje o enseñar la contraseña."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Goro_EN",
            "f0_band": (90.0, 118.0, 150.0),
            "voice_description": (
                "Tough dockyard enforcer in his late thirties speaking American English, gruff low baritone, "
                "blunt, aggressive street bark with sharp studio articulation."
            ),
            "sample_text": (
                "Freeze right there under the floodlights! Nobody crosses this freight yard toward the clinic without paying toll."
            ),
        },
    },
    "hex": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Hex_ES",
            "f0_band": (82.0, 108.0, 138.0),
            "voice_description": (
                "Voz masculina madura de cincuenta y cinco años en español neutro peninsular, grave, cascada, "
                "sardónica y seca como un viejo hacker veterano de consola por cable que ya no teme a nada. "
                "Humor negro contenido y dicción clarísima de estudio sin exageración teatral."
            ),
            "sample_text": (
                "Vaya, mira quién ha vuelto de entre los nervios quemados. No te pongas sentimental con un casete de silicio, "
                "Cero; sácame de este bus helado y júrame que me borrarás cuando acabes."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Hex_EN",
            "f0_band": (82.0, 108.0, 138.0),
            "voice_description": (
                "Weathered male veteran in his mid-fifties speaking crisp American English, low gravelly baritone, "
                "dry, sardonic, caustic old-school console mentor. Razor-sharp studio articulation, weary dark humor, zero caricature."
            ),
            "sample_text": (
                "Well, look who crawled back out of the nerve burn. Spare me the tears over a cold silicon block, Zero; "
                "pull me off this bus and swear you will wipe the cartridge clean when the job ends."
            ),
        },
    },
    "geneva": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Geneva_ES",
            "f0_band": (95.0, 122.0, 152.0),
            "voice_description": (
                "Voz masculina adulta de cuarenta años en español neutro peninsular, barítono táctico disciplinado, "
                "frío, autoritario y cortante como un oficial de seguridad corporativa de élite bajo órdenes estrictas."
            ),
            "sample_text": (
                "Brecha confirmada en el subnivel de cobre. Todas las unidades de la División Ginebra cierren las compuertas "
                "de la cámara criogénica y ejecuten el protocolo de purga sin supervivientes."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Geneva_EN",
            "f0_band": (95.0, 122.0, 152.0),
            "voice_description": (
                "Disciplined male corporate security captain around forty in crisp American English, cool controlled baritone, "
                "clipped tactical command tone with sharp studio clarity."
            ),
            "sample_text": (
                "Sub-level copper breach confirmed. All Geneva Division security teams seal the cryogenic vault bulkheads "
                "and execute containment purge protocol on sight."
            ),
        },
    },
    "elena": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Elena_ES",
            "f0_band": (132.0, 162.0, 194.0),
            "voice_description": (
                "Voz de mujer aristocrática de cuarenta y dos años en español neutro peninsular, "
                "registro contralto-medio aterciopelado, sereno, culto e implacablemente frío. "
                "Autoridad dinástica silenciosa, jamás estridente ni juvenil, dicción cristalina de estudio."
            ),
            "sample_text": (
                "Cierra ese abrigo manchado de lluvia, Cero. En Villa Marfil nadie levanta la voz ni rompe un acuerdo por accidente. "
                "Si buscas la llave anterior a la escisión, primero tendrás que sobrevivir al acero de Kuro."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Elena_EN",
            "f0_band": (132.0, 162.0, 194.0),
            "voice_description": (
                "Aristocratic woman in her early forties speaking crisp neutral English, velvety low-mid contralto, "
                "serene, cultured, and chillingly composed. Quiet dynastic authority, never shrill or girlish, studio clarity."
            ),
            "sample_text": (
                "Keep your rain-soaked coat closed inside Ivory Villa, Zero. Nobody raises their voice here or breaks a seal by accident. "
                "If you want the pre-split key beneath this floor, step past Kuro's blade first."
            ),
        },
    },
    "kuro": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Kuro_ES",
            "f0_band": (84.0, 110.0, 140.0),
            "voice_description": (
                "Voz masculina adulta de guardaespaldas samurái de treinta y ocho años en español neutro sobrio, "
                "barítono muy contenido, tenso, lacónico y letal. Frase corta y cortante antes de desenvainar la hoja, "
                "dicción limpia y precisa de estudio sin gritos exagerados."
            ),
            "sample_text": (
                "Un paso más sobre esta tarima de Villa Marfil y no quedará pulso que proyectar hacia la red. "
                "Guarde silencio ante la señora Vane-Kuroda y desenfunde."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Kuro_EN",
            "f0_band": (84.0, 110.0, 140.0),
            "voice_description": (
                "Disciplined thirty-eight-year-old samurai bodyguard speaking crisp neutral English, tightly controlled low baritone, "
                "sparse, tense, and lethal calm right before drawing steel. Clean studio clarity without theatrical shouting."
            ),
            "sample_text": (
                "One more step across Ivory Villa timber and there will be no pulse left to project back down the wire. "
                "Keep silence before Lady Vane-Kuroda, and draw steel."
            ),
        },
    },
    "clara": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Clara_ES",
            "f0_band": (145.0, 175.0, 210.0),
            "voice_description": (
                "Voz femenina adulta de treinta años en español neutro peninsular, registro medio cálido e íntimo, "
                "serena, melancólica y cercana, como un recuerdo querido que vuelve tras años de lluvia y silencio. "
                "Dicción limpia de estudio sin timbre infantil ni artificio robótico."
            ),
            "sample_text": (
                "No sabía si volvería a oír tus pasos sobre esta arena gris, Vance. "
                "Cada vez que la marea sube en la niebla, sigo recordando aquella última noche antes de que apagaran todas las cabinas."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Clara_EN",
            "f0_band": (145.0, 175.0, 210.0),
            "voice_description": (
                "Adult woman around thirty speaking warm neutral American English, gentle natural medium register, "
                "intimate, wistful, and quietly human like a cherished memory surviving beneath decades of coastal mist. "
                "Clear studio diction, never shrill, girlish, or synthetic."
            ),
            "sample_text": (
                "I was never sure I would hear your footsteps on this wet grey sand again, Vance. "
                "Every time the tide rises under the fog, I still trace back to that final night before every street booth went dead."
            ),
        },
    },
    "mnemos": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Mnemos_ES",
            "f0_band": (82.0, 106.0, 136.0),
            "voice_description": (
                "Voz masculina profunda y envolvente de cincuenta y cinco años en español neutro peninsular, "
                "bajo-barítono sereno, filosófico y atemporal. Cadencia reposada y honda autoridad reflexiva, "
                "claridad vocal de estudio sin exageración teatral."
            ),
            "sample_text": (
                "Bienvenido al otro lado de la frontera, Vance Kovacs. "
                "Fuiste tú quien dividió este archivo hace cuarenta años para que la memoria viva de Clara sobreviviera al olvido."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Mnemos_EN",
            "f0_band": (82.0, 106.0, 136.0),
            "voice_description": (
                "Deep resonant male voice around fifty-five in neutral American English, calm bass-baritone, "
                "philosophical, hypnotic, and timeless gravitas. Measured studio clarity and quiet warmth without bombast."
            ),
            "sample_text": (
                "Welcome past the frontier wall, Vance Kovacs. "
                "You were the architect who wrote the wedge decades back so living human memory would survive Geneva's erasure."
            ),
        },
    },
    "narrator": {
        "es": {
            "voice_name": "CP2077_DeadChannel_Narrator_ES",
            "f0_band": (85.0, 108.0, 132.0),
            "voice_description": (
                "Voz masculina adulta de cuarenta y cinco años en español neutro peninsular, barítono grave, cálido y cinematográfico "
                "de narrador clásico de cine negro de los años ochenta. Dicción impecable de estudio, cadencia serena, envolvente "
                "y evocadora para relatar crónicas nocturnas bajo la lluvia, sin tono agresivo ni timbre infantil."
            ),
            "sample_text": (
                "Night City, año dos mil setenta y siete. Bajo el hormigón húmedo de Kabuki descansa un sarcófago magnético "
                "de mil novecientos ochenta y seis que todavía conserva la memoria viva de Vance Kovacs."
            ),
        },
        "en": {
            "voice_name": "CP2077_DeadChannel_Narrator_EN",
            "f0_band": (85.0, 108.0, 132.0),
            "voice_description": (
                "Mature forty-five-year-old male voice in crisp neutral American English, deep warm noir baritone "
                "of a classic nineteen-eighties cyberpunk thriller narrator. Measured atmospheric pacing, smoky gravity, "
                "impeccable studio clarity, never shrill or overly theatrical."
            ),
            "sample_text": (
                "Night City, twenty seventy-seven. Beneath Kabuki's wet concrete rests a nineteen eighty-six magnetic sarcophagus "
                "still holding the living neural tape of Vance Kovacs."
            ),
        },
    },
}

# Clean studio normalization — ZERO destructive telephone/metallic band-pass filtering
CLEAN_VOCAL_FILTER = (
    "highpass=f=70,"
    "acompressor=threshold=-18dB:ratio=2.2:attack=5:release=80,"
    "alimiter=limit=0.812"
)

SFX_SPECS: list[dict[str, Any]] = [
    {
        "id": "dc_sfx_tape_boot",
        "duration": 2.5,
        "prompt": "1980s analog reel-to-reel magnetic tape deck motor spin-up, heavy mechanical relay click, and warm cathode CRT hum",
    },
    {
        "id": "dc_sfx_payphone_ring",
        "duration": 2.4,
        "prompt": "Classic 1980s public coin payphone mechanical double brass bell ring echoing subtly in a rain-soaked night alley",
    },
    {
        "id": "dc_sfx_handset_pickup",
        "duration": 1.4,
        "prompt": "Heavy black bakelite public payphone handset lifted off metal cradle with crisp analog switch click and faint line tone",
    },
    {
        "id": "dc_sfx_thermal_print",
        "duration": 2.2,
        "prompt": "Retro 1980s green-phosphor CRT computer beep followed by rapid thermal dot-matrix ticket printing and paper tear",
    },
    {
        "id": "dc_sfx_deck_jack_in",
        "duration": 2.3,
        "prompt": "Heavy analog quarter-inch cyberdeck cable plug-in snap followed by deep warm sub-bass neural projection pulse",
    },
    {
        "id": "dc_sfx_ice_pulse",
        "duration": 2.0,
        "prompt": "Clean resonant 1980s synthesizer digital pulse calibration lock inside monochrome cyberspace grid",
    },
    {
        "id": "dc_sfx_relay_surge",
        "duration": 2.2,
        "prompt": "1980s industrial copper breaker switch throw followed by heavy three-phase transformer arc flash and capacitor discharge boom",
    },
    {
        "id": "dc_sfx_nerve_splice",
        "duration": 2.6,
        "prompt": "Analog cryo neurosurgical pneumatic hiss, faint mechanical optical relay click, and steady 1980s green CRT heart monitor flat-pulse",
    },
    {
        "id": "dc_sfx_simstim_click",
        "duration": 1.4,
        "prompt": "1980s heavy mechanical toggle switch snap locking coaxial video link followed by short warm cathode CRT phosphor hum",
    },
    {
        "id": "dc_sfx_vault_alarm",
        "duration": 2.2,
        "prompt": "Deep subterranean corporate vault containment low analog klaxon pulse with heavy bulkhead magnetic lock clunk",
    },
    {
        "id": "dc_sfx_orbital_hatch",
        "duration": 2.2,
        "prompt": "Heavy orbital station pressurized steel bulkhead airlock depressurization hiss followed by deep metallic latch thud",
    },
    {
        "id": "dc_sfx_seal_unlock",
        "duration": 2.0,
        "prompt": "Precision 1980s analog cryptographic relay click followed by deep cryogenic floor vault mechanical unsealing chime",
    },
    {
        "id": "dc_sfx_ice_shatter",
        "duration": 1.9,
        "prompt": "Deep monochrome cyberspace digital firewall overload crack followed by resonant crystalline glass shatter and low sub-bass drop",
    },
    {
        "id": "dc_sfx_ash_portal",
        "duration": 2.4,
        "prompt": "Dreamlike analog synthesizer sweep dissolving softly into distant foggy ocean surf and slow reel-to-reel magnetic tape hum",
    },
    {
        "id": "dc_sfx_core_switch",
        "duration": 2.2,
        "prompt": "Heavy 1980s brutalist bunker industrial copper knife switch clunk followed by twin magnetic tape reel lock and deep warm chord",
    },
    {
        "id": "dc_sfx_bd_splice",
        "duration": 2.4,
        "prompt": "1980s analog braindance neural link sync pulse mixed with magnetic reel-to-reel tape splice click, soft CRT static sweep, and warm low analog synth hum",
    },
]

DIALOGUE_LINES: list[dict[str, Any]] = [
    {
        "id": 'dc_p0_zero_wake',
        "speaker": 'v',
        "en_sub": "Sky over Grey Dock the color of a television tuned to a dead channel. A year ago the Grid was my home: towers of pure light, infinite bandwidth, and zero gravity while Clara waited for me on the other side of the wire. Now that toxin has sentenced me to the prison of my own flesh. My spine catches fire at the slightest touch of a jack, I can't remember what happened the night I lost Clara, and I'm two weeks behind on rent for Coffin 44. Everything I had is gone.",
        "es_sub": 'El cielo sobre Dársena Gris tiene el color de un televisor sintonizado en un canal muerto. Hace un año la Rejilla era mi hogar: torres de luz pura, flujo infinito y cero gravedad mientras Clara me esperaba al otro lado del cable. Ahora esa toxina me ha condenado a la cárcel de mi propia carne. Me quema la espalda al rozar cualquier puerto, no recuerdo qué pasó la noche que perdí a Clara, y llevo dos semanas sin poder pagar ni el cuchitril del Ataúd 44. Lo he perdido absolutamente todo.',
        "en_tts": "Sky over Grey Dock the color of a television tuned to a dead channel. A year ago the Grid was my home: towers of pure light, infinite bandwidth, and zero gravity while Clara waited for me on the other side of the wire. Now that toxin has sentenced me to the prison of my own flesh. My spine catches fire at the slightest touch of a jack, I can't remember what happened the night I lost Clara, and I'm two weeks behind on rent for Coffin forty-four. Everything I had is gone.",
        "es_tts": 'El cielo sobre Dársena Gris tiene el color de un televisor sintonizado en un canal muerto. Hace un año la Rejilla era mi hogar: torres de luz pura, flujo infinito y cero gravedad mientras Clara me esperaba al otro lado del cable. Ahora esa toxina me ha condenado a la cárcel de mi propia carne. Me quema la espalda al rozar cualquier puerto, no recuerdo qué pasó la noche que perdí a Clara, y llevo dos semanas sin poder pagar ni el cuchitril del Ataúd cuarenta y cuatro. Lo he perdido absolutamente todo.',
    },
    {
        "id": 'dc_p0_rime_phone_01',
        "speaker": 'rime',
        "en_sub": "You finally picked up, Zero. Don't scan for a wireless carrier and keep your hands off your optics—no radio signal survives here. Listen closely: a client of mine just bought up your debts and controls the only dockside surgeon who can rebuild your scorched nerves with graphene to give you full access to the Grid again. Only one job in return... if you prove over copper first that your brain is still intact.",
        "es_sub": 'Por fin descuelgas, Cero. No busques portadora por aire ni metas la mano en implantes inalámbricos: ninguna señal entra aquí. Escúchame con atención: un cliente mío acaba de comprar tus deudas y tiene al único cirujano del puerto capaz de reconstruir con grafeno tus nervios quemados para devolverte el acceso completo a La Rejilla. Solo pide un trabajo a cambio... si antes demuestras en una prueba por cable que tu cerebro sigue intacto.',
        "en_tts": "You finally picked up, Zero. Don't scan for a wireless carrier and keep your hands off your optics—no radio signal survives here. Listen closely: a client of mine just bought up your debts and controls the only dockside surgeon who can rebuild your scorched nerves with graphene to give you full access to the Grid again. Only one job in return... if you prove over copper first that your brain is still intact.",
        "es_tts": 'Por fin descuelgas, Cero. No busques portadora por aire ni metas la mano en implantes inalámbricos: ninguna señal entra aquí. Escúchame con atención: un cliente mío acaba de comprar tus deudas y tiene al único cirujano del puerto capaz de reconstruir con grafeno tus nervios quemados para devolverte el acceso completo a La Rejilla. Solo pide un trabajo a cambio... si antes demuestras en una prueba por cable que tu cerebro sigue intacto.',
    },
    {
        "id": 'dc_p0_zero_ask_who',
        "speaker": 'v',
        "en_sub": 'Who the hell are you, and how are you ringing coin-operated payphones down this dead alley one booth after another?',
        "es_sub": '¿Quién demonios eres y cómo haces sonar teléfonos públicos de monedas uno detrás de otro por este callejón muerto?',
        "en_tts": 'Who the hell are you, and how are you ringing coin-operated payphones down this dead alley one booth after another?',
        "es_tts": '¿Quién demonios eres y cómo haces sonar teléfonos públicos de monedas uno detrás de otro por este callejón muerto?',
    },
    {
        "id": 'dc_p0_rime_ans_who',
        "speaker": 'rime',
        "en_sub": "Call me Rime. I don't touch the open Net or satellites; I switch the port's old electromechanical copper relays over landline. As long as you walk between these concrete walls, another handset will ring ten meters ahead of you.",
        "es_sub": 'Llámame Escarcha. No toco la red abierta ni los satélites; conmuto las viejas centralitas electromecánicas de cobre por línea física. Mientras camines entre estos muros de hormigón, siempre habrá un auricular sonando diez metros por delante de ti.',
        "en_tts": "Call me Rime. I don't touch the open Net or satellites; I switch the port's old electromechanical copper relays over landline. As long as you walk between these concrete walls, another handset will ring ten meters ahead of you.",
        "es_tts": 'Llámame Escarcha. No toco la red abierta ni los satélites; conmuto las viejas centralitas electromecánicas de cobre por línea física. Mientras camines entre estos muros de hormigón, siempre habrá un auricular sonando diez metros por delante de ti.',
    },
    {
        "id": 'dc_p0_zero_ask_toxin',
        "speaker": 'v',
        "en_sub": 'I burned through my last credits at three street clinics, and every ripper told me the mycotoxin killed my link to the Grid for good. What kind of surgery is your client offering?',
        "es_sub": 'He quemado mis últimos créditos en tres clínicas y todas me dijeron que la micotoxina me dejó muerto para siempre respecto a La Rejilla. ¿Qué diablos va a operarme tu cliente?',
        "en_tts": 'I burned through my last credits at three street clinics, and every ripper told me the mycotoxin killed my link to the Grid for good. What kind of surgery is your client offering?',
        "es_tts": 'He quemado mis últimos créditos en tres clínicas y todas me dijeron que la micotoxina me dejó muerto para siempre respecto a La Rejilla. ¿Qué diablos va a operarme tu cliente?',
    },
    {
        "id": 'dc_p0_rime_ans_toxin',
        "speaker": 'rime',
        "en_sub": "Back-alley butchers only patch cheap meat. My contractor's neurosurgeon replaces your spine's necrotized synapses with cryogenic graphene bridges. You'll fly across the Grid at 100% bandwidth again... but my client won't bankroll a surgical miracle without testing over direct copper with a Kuang-0 throttle whether your cortex still survives the current.",
        "es_sub": 'Esos carniceros callejeros solo saben parchear carne barata. El cirujano de mi contratista sustituye las sinapsis necrosadas de tu médula por puentes criogénicos de grafeno. Volverás a volar por La Rejilla al 100 % de ancho de banda... pero mi cliente no financia un milagro quirúrgico sin comprobar primero por cable directo con el regulador Kuang-0 si tu corteza soporta la corriente sin freírse.',
        "en_tts": "Back-alley butchers only patch cheap meat. My contractor's neurosurgeon replaces your spine's necrotized synapses with cryogenic graphene bridges. You'll fly across the Grid at one hundred percent bandwidth again... but my client won't bankroll a surgical miracle without testing over direct copper with a Kuang Zero throttle whether your cortex still survives the current.",
        "es_tts": 'Esos carniceros callejeros solo saben parchear carne barata. El cirujano de mi contratista sustituye las sinapsis necrosadas de tu médula por puentes criogénicos de grafeno. Volverás a volar por La Rejilla al cien por cien de ancho de banda... pero mi cliente no financia un milagro quirúrgico sin comprobar primero por cable directo con el regulador Kuang Cero si tu corteza soporta la corriente sin freírse.',
    },
    {
        "id": 'dc_p0_zero_accept_pod',
        "speaker": 'v',
        "en_sub": "I've got nothing left to lose and nobody waiting out here. If that surgery gives me back the Grid and clears up what happened to Clara, I'll run your test. Heading into Coffin 44.",
        "es_sub": 'No tengo nada que perder ni nadie esperándome ahí fuera. Si esa operación me devuelve a La Rejilla y despeja qué pasó con Clara, hago tu prueba. Voy al Ataúd 44.',
        "en_tts": "I've got nothing left to lose and nobody waiting out here. If that surgery gives me back the Grid and clears up what happened to Clara, I'll run your test. Heading into Coffin forty-four.",
        "es_tts": 'No tengo nada que perder ni nadie esperándome ahí fuera. Si esa operación me devuelve a La Rejilla y despeja qué pasó con Clara, hago tu prueba. Voy al Ataúd cuarenta y cuatro.',
    },
    {
        "id": 'dc_p0_rime_phone_outro',
        "speaker": 'rime',
        "en_sub": 'Read the CRT terminal log first, pick up the Kuang-0 cartridge, and jack into the wall deck. Prove to us inside Test Sector Zero that Vance Kovacs is still in there.',
        "es_sub": 'Lee primero el registro del monitor CRT, coge el cartucho regulador Kuang-0 y conéctate a la consola de pared. Demuéstranos dentro del Sector de Prueba Cero que todavía eres Vance Kovacs.',
        "en_tts": 'Read the CRT terminal log first, pick up the Kuang Zero cartridge, and jack into the wall deck. Prove to us inside Test Sector Zero that Vance Kovacs is still in there.',
        "es_tts": 'Lee primero el registro del monitor CRT, coge el cartucho regulador Kuang Cero y conéctate a la consola de pared. Demuéstranos dentro del Sector de Prueba Cero que todavía eres Vance Kovacs.',
    },
    {
        "id": 'dc_p0_grid_intro',
        "speaker": 'rime',
        "en_sub": "Hardwire link stable. Feel that weightlessness again, Zero—you're inside Test Sector Zero. Walk the causeway to the far Ice Node and fire the calibration pulse. Your future surgeon is measuring every millisecond of your cortex from the far end of this copper wire.",
        "es_sub": 'Enlace cableado estable. Siente otra vez la ausencia de peso, Cero: estás dentro del Sector de Prueba Cero. Avanza por la pasarela hasta el Nodo de Hielo del fondo y dispara el pulso de calibración. Tu futuro cirujano está midiendo cada milisegundo de tu corteza desde la otra punta del hilo.',
        "en_tts": "Hardwire link stable. Feel that weightlessness again, Zero—you're inside Test Sector Zero. Walk the causeway to the far Ice Node and fire the calibration pulse. Your future surgeon is measuring every millisecond of your cortex from the far end of this copper wire.",
        "es_tts": 'Enlace cableado estable. Siente otra vez la ausencia de peso, Cero: estás dentro del Sector de Prueba Cero. Avanza por la pasarela hasta el Nodo de Hielo del fondo y dispara el pulso de calibración. Tu futuro cirujano está midiendo cada milisegundo de tu corteza desde la otra punta del hilo.',
    },
    {
        "id": 'dc_p0_grid_complete',
        "speaker": 'rime',
        "en_sub": 'Clean reading at 100% with zero thermal bleed. Your mind still commands the Grid; only your physical nerves are broken. The client has just greenlit full neural reconstruction with Dr. Koga. Return to the dock anchor to close this reel and get ready for surgery.',
        "es_sub": 'Lectura limpia al 100 % sin fuga térmica. Tu mente sigue intacta para La Rejilla; lo único roto son tus nervios físicos. El cliente acaba de aprobar la reconstrucción neuronal completa con el doctor Koga. Vuelve al anclaje del muelle para cerrar esta cinta y prepárate para la operación.',
        "en_tts": 'Clean reading at one hundred percent with zero thermal bleed. Your mind still commands the Grid; only your physical nerves are broken. The client has just greenlit full neural reconstruction with Dr. Koga. Return to the dock anchor to close this reel and get ready for surgery.',
        "es_tts": 'Lectura limpia al cien por cien sin fuga térmica. Tu mente sigue intacta para La Rejilla; lo único roto son tus nervios físicos. El cliente acaba de aprobar la reconstrucción neuronal completa con el doctor Koga. Vuelve al anclaje del muelle para cerrar esta cinta y prepárate para la operación.',
    },
    {
        "id": 'dc_a1_rime_phone_01',
        "speaker": 'rime',
        "en_sub": "Copper lines are singing again, Zero. You cleared the synaptic exam. The trust booked Dr. Koga's cryo-operating bay for tonight, though you won't walk in blind: cross the west arch into The Broken Beacon tavern and speak with Vasko behind the bar.",
        "es_sub": 'Las líneas de cobre vuelven a cantar, Cero. Has aprobado el examen sináptico. El fideicomiso ha reservado el quirófano criogénico del doctor Koga para esta misma noche, pero no entrarás a ciegas: cruza el arco oeste al bar El Faro Roto y habla primero con Vasko tras la barra.',
        "en_tts": "Copper lines are singing again, Zero. You cleared the synaptic exam. The trust booked Dr. Koga's cryo-operating bay for tonight, though you won't walk in blind: cross the west arch into The Broken Beacon tavern and speak with Vasko behind the bar.",
        "es_tts": 'Las líneas de cobre vuelven a cantar, Cero. Has aprobado el examen sináptico. El fideicomiso ha reservado el quirófano criogénico del doctor Koga para esta misma noche, pero no entrarás a ciegas: cruza el arco oeste al bar El Faro Roto y habla primero con Vasko tras la barra.',
    },
    {
        "id": 'dc_a1_zero_ask_bar',
        "speaker": 'v',
        "en_sub": 'If I already passed your wire test, why send me through a dockside dive instead of spelling out what job your boss wants for my surgery?',
        "es_sub": 'Si ya aprobé tu prueba de cable, ¿por qué me haces rodear por un antro portuario en vez de decirme ya qué trabajo quiere tu patrón a cambio de operarme?',
        "en_tts": 'If I already passed your wire test, why send me through a dockside dive instead of spelling out what job your boss wants for my surgery?',
        "es_tts": 'Si ya aprobé tu prueba de cable, ¿por qué me haces rodear por un antro portuario en vez de decirme ya qué trabajo quiere tu patrón a cambio de operarme?',
    },
    {
        "id": 'dc_a1_rime_ans_bar',
        "speaker": 'rime',
        "en_sub": "Because walls have ears and nobody negotiates military-grade neural reconstruction over coin booths. Your client's escort is waiting inside the bar to lay down the contract face to face before you step into Koga's cellar.",
        "es_sub": 'Porque las paredes tienen oídos y nadie negocia una reconstrucción neuronal de grado militar a través de teléfonos públicos. En el bar te espera la escolta del cliente para sellar el acuerdo delante de ti antes de poner un pie en el sótano de Koga.',
        "en_tts": "Because walls have ears and nobody negotiates military-grade neural reconstruction over coin booths. Your client's escort is waiting inside the bar to lay down the contract face to face before you step into Koga's cellar.",
        "es_tts": 'Porque las paredes tienen oídos y nadie negocia una reconstrucción neuronal de grado militar a través de teléfonos públicos. En el bar te espera la escolta del cliente para sellar el acuerdo delante de ti antes de poner un pie en el sótano de Koga.',
    },
    {
        "id": 'dc_a1_zero_accept_bar',
        "speaker": 'v',
        "en_sub": "Fine. Crossing the west arch into The Broken Beacon to hear what they're asking for that operation.",
        "es_sub": 'De acuerdo. Cruzo el arco oeste hacia El Faro Roto y escucho lo que tienen que ofrecerme sobre esa operación.',
        "en_tts": "Fine. Crossing the west arch into The Broken Beacon to hear what they're asking for that operation.",
        "es_tts": 'De acuerdo. Cruzo el arco oeste hacia El Faro Roto y escucho lo que tienen que ofrecerme sobre esa operación.',
    },
    {
        "id": 'dc_a1_rime_bar_outro',
        "speaker": 'rime',
        "en_sub": 'Speak with Vasko at the bar, then ask for the woman in sealed mirror optics in the north corner booth. Keep Geneva off your tongue near the door.',
        "es_sub": 'Habla con Vasko en la barra y pregunta luego por la mujer de ópticas selladas en el reservado norte. Y no menciones a Ginebra junto a la puerta.',
        "en_tts": 'Speak with Vasko at the bar, then ask for the woman in sealed mirror optics in the north corner booth. Keep Geneva off your tongue near the door.',
        "es_tts": 'Habla con Vasko en la barra y pregunta luego por la mujer de ópticas selladas en el reservado norte. Y no menciones a Ginebra junto a la puerta.',
    },
    {
        "id": 'dc_a1_vasko_greet',
        "speaker": 'vasko',
        "en_sub": "Console-burned eyes and the stride of a man shut out of the Net for months... Rime rang my wall landline ten minutes back. Word around the pier says you're heading into Dr. Koga's theater tonight. Your silver-lensed contact waits in the north booth.",
        "es_sub": 'Ojos quemados de consola y paso de quien lleva meses exiliado de la Red... Escarcha me avisó por el fijo de pared hace diez minutos. Dicen en el muelle que esta noche entras por fin en el quirófano del doctor Koga. Tu enlace de lentes espejadas espera en el reservado norte.',
        "en_tts": "Console-burned eyes and the stride of a man shut out of the Net for months... Rime rang my wall landline ten minutes back. Word around the pier says you're heading into Dr. Koga's theater tonight. Your silver-lensed contact waits in the north booth.",
        "es_tts": 'Ojos quemados de consola y paso de quien lleva meses exiliado de la Red... Escarcha me avisó por el fijo de pared hace diez minutos. Dicen en el muelle que esta noche entras por fin en el quirófano del doctor Koga. Tu enlace de lentes espejadas espera en el reservado norte.',
    },
    {
        "id": 'dc_a1_zero_ask_vasko',
        "speaker": 'v',
        "en_sub": "I spotted armed gunmen blocking the back alley toward Koga's clinic on my way in. Are they with this client?",
        "es_sub": 'Al llegar vi hombres armados bloqueando la entrada trasera hacia la clínica de Koga. ¿Son matones del cliente?',
        "en_tts": "I spotted armed gunmen blocking the back alley toward Koga's clinic on my way in. Are they with this client?",
        "es_tts": 'Al llegar vi hombres armados bloqueando la entrada trasera hacia la clínica de Koga. ¿Son matones del cliente?',
    },
    {
        "id": 'dc_a1_vasko_warn',
        "speaker": 'vasko',
        "en_sub": "Dead opposite, Kovacs. That's Goro and Mako—enforcers for the same dock syndicate that poisoned you a year ago. Rumor leaked that heavy money's buying you graphene grafts from Koga... and they're terrified of what you'll remember once your reflexes wake up. Get the copper relay key from Sable before stepping out back.",
        "es_sub": 'Todo lo contrario, Kovacs. Son Goro y Mako, perros de presa del mismo sindicato portuario que te envenenó hace un año. Se filtró el rumor de que alguien poderoso va a pagarte injertos de grafeno con Koga... y están aterrorizados de que recuperes los reflejos y recuerdes qué pasó la noche de tu caída. Pídele a Sable la llave del relé eléctrico antes de cruzar al patio.',
        "en_tts": "Dead opposite, Kovacs. That's Goro and Mako—enforcers for the same dock syndicate that poisoned you a year ago. Rumor leaked that heavy money's buying you graphene grafts from Koga... and they're terrified of what you'll remember once your reflexes wake up. Get the copper relay key from Sable before stepping out back.",
        "es_tts": 'Todo lo contrario, Kovacs. Son Goro y Mako, perros de presa del mismo sindicato portuario que te envenenó hace un año. Se filtró el rumor de que alguien poderoso va a pagarte injertos de grafeno con Koga... y están aterrorizados de que recuperes los reflejos y recuerdes qué pasó la noche de tu caída. Pídele a Sable la llave del relé eléctrico antes de cruzar al patio.',
    },
    {
        "id": 'dc_a1_sable_bar_01',
        "speaker": 'sable',
        "en_sub": "Sit down slow and keep your hands where I see them, Kovacs. I'm under direct orders from Colonel Mercer and we didn't come to dance: you want back inside the Grid without your skull exploding, and we need the sharpest hardwire thief of '84. Here's the deal: Mercer pays Dr. Koga right now for full neural reconstruction and wipes your dock debts. The second you walk off that table, you run one wired vault hit for him... and walk away free.",
        "es_sub": 'Siéntate despacio y deja las manos a la vista, Kovacs. Tengo órdenes directas del Coronel Mercer y no hemos venido a marearte: tú quieres volver a La Rejilla sin que te estalle la cabeza, y nosotros necesitamos al mejor ladrón por cable físico del 84. El trato es claro: Mercer paga ahora mismo la reconstrucción completa de tus nervios con el doctor Koga y borra tus deudas del muelle. En cuanto salgas de la camilla, haces un único asalto cableado para él... y eres hombre libre.',
        "en_tts": "Sit down slow and keep your hands where I see them, Kovacs. I'm under direct orders from Colonel Mercer and we didn't come to dance: you want back inside the Grid without your skull exploding, and we need the sharpest hardwire thief of eighty-four. Here's the deal: Mercer pays Dr. Koga right now for full neural reconstruction and wipes your dock debts. The second you walk off that table, you run one wired vault hit for him... and walk away free.",
        "es_tts": 'Siéntate despacio y deja las manos a la vista, Kovacs. Tengo órdenes directas del Coronel Mercer y no hemos venido a marearte: tú quieres volver a La Rejilla sin que te estalle la cabeza, y nosotros necesitamos al mejor ladrón por cable físico del ochenta y cuatro. El trato es claro: Mercer paga ahora mismo la reconstrucción completa de tus nervios con el doctor Koga y borra tus deudas del muelle. En cuanto salgas de la camilla, haces un único asalto cableado para él... y eres hombre libre.',
    },
    {
        "id": 'dc_a1_zero_ask_sable',
        "speaker": 'v',
        "en_sub": "Nobody drops a fortune on cryo-neurosurgery without an owner behind them. Who backs this Colonel Mercer... and what are my odds on Koga's bench?",
        "es_sub": 'Nadie suelta una fortuna en cirugía criogénica sin dueño detrás. ¿Para quién trabaja realmente ese Coronel Mercer... y de qué depende que sobreviva en la mesa de Koga?',
        "en_tts": "Nobody drops a fortune on cryo-neurosurgery without an owner behind them. Who backs this Colonel Mercer... and what are my odds on Koga's bench?",
        "es_tts": 'Nadie suelta una fortuna en cirugía criogénica sin dueño detrás. ¿Para quién trabaja realmente ese Coronel Mercer... y de qué depende que sobreviva en la mesa de Koga?',
    },
    {
        "id": 'dc_a1_sable_ans_eyes',
        "speaker": 'sable',
        "en_sub": "Mercer commands a covert unit tied to Geneva Division, and this target demands a ghost invisible on the open airwaves. Koga will open your dorsal nerve bundles and solder cold graphene bridges past the toxin scars; your Test Sector Zero numbers proved your cortex takes the voltage, so you'll wake up at 100% bandwidth.",
        "es_sub": 'Mercer manda sobre un destacamento secreto vinculado a la División Ginebra, pero el trabajo que nos espera es tan delicado que necesita alguien invisible en red abierta. Koga abrirá tus haces nerviosos dorsales y colocará puentes de grafeno directamente alrededor de las zonas quemadas por la toxina; en tu prueba del Sector Cero demostraste aguantar la carga, así que saldrás con el 100 % de ancho de banda.',
        "en_tts": "Mercer commands a covert unit tied to Geneva Division, and this target demands a ghost invisible on the open airwaves. Koga will open your dorsal nerve bundles and solder cold graphene bridges past the toxin scars; your Test Sector Zero numbers proved your cortex takes the voltage, so you'll wake up at one hundred percent bandwidth.",
        "es_tts": 'Mercer manda sobre un destacamento secreto vinculado a la División Ginebra, pero el trabajo que nos espera es tan delicado que necesita alguien invisible en red abierta. Koga abrirá tus haces nerviosos dorsales y colocará puentes de grafeno directamente alrededor de las zonas quemadas por la toxina; en tu prueba del Sector Cero demostraste aguantar la carga, así que saldrás con el cien por cien de ancho de banda.',
    },
    {
        "id": 'dc_a1_zero_accept_alley',
        "speaker": 'v',
        "en_sub": "Now I know exactly what I'm buying and what's at stake. Reclaiming the Grid and finding Clara is worth any hardwire job. Hand over that relay key; I'll clear the alley and meet you on Koga's table.",
        "es_sub": 'Ahora sé exactamente qué compro y qué pongo en juego. Recuperar La Rejilla y encontrar a Clara vale cualquier golpe por cable. Dame la llave del relé; despejaré ese callejón y nos vemos sobre la camilla de Koga.',
        "en_tts": "Now I know exactly what I'm buying and what's at stake. Reclaiming the Grid and finding Clara is worth any hardwire job. Hand over that relay key; I'll clear the alley and meet you on Koga's table.",
        "es_tts": 'Ahora sé exactamente qué compro y qué pongo en juego. Recuperar La Rejilla y encontrar a Clara vale cualquier golpe por cable. Dame la llave del relé; despejaré ese callejón y nos vemos sobre la camilla de Koga.',
    },
    {
        "id": 'dc_a1_sable_bar_outro',
        "speaker": 'sable',
        "en_sub": 'Clean deal. Catch the copper breaker key. Straight through the east arch sits a high-voltage relay box on your right—overload it over copper to drop Goro and Mako quiet, or put them down from cover. See you inside the clinic.',
        "es_sub": 'Trato profesional, así me gusta. Toma la llave eléctrica de cobre. Nada más cruzar el arco este verás la caja de alta tensión a la derecha: sobrecárgala para dejar fritos a Goro y Mako sin perder tiempo, o abátelos desde cobertura. Te espero en la clínica.',
        "en_tts": 'Clean deal. Catch the copper breaker key. Straight through the east arch sits a high-voltage relay box on your right—overload it over copper to drop Goro and Mako quiet, or put them down from cover. See you inside the clinic.',
        "es_tts": 'Trato profesional, así me gusta. Toma la llave eléctrica de cobre. Nada más cruzar el arco este verás la caja de alta tensión a la derecha: sobrecárgala para dejar fritos a Goro y Mako sin perder tiempo, o abátelos desde cobertura. Te espero en la clínica.',
    },
    {
        "id": 'dc_a1_goro_bark',
        "speaker": 'goro',
        "en_sub": 'Hold it right there, console rat! Syndicate says you stay rotting out here away from the Grid! Break his hands before he reaches that door!',
        "es_sub": '¡Quietos ahí, rata de consola! ¡El sindicato ordenó que sigas pudriéndote lejos de La Rejilla! ¡Rompedle las manos antes de que toque ese quirófano!',
        "en_tts": 'Hold it right there, console rat! Syndicate says you stay rotting out here away from the Grid! Break his hands before he reaches that door!',
        "es_tts": '¡Quietos ahí, rata de consola! ¡El sindicato ordenó que sigas pudriéndote lejos de La Rejilla! ¡Rompedle las manos antes de que toque ese quirófano!',
    },
    {
        "id": 'dc_a1_sable_alley_clear',
        "speaker": 'sable',
        "en_sub": "Yard's clean, Kovacs. Your reflexes snap back even before surgery. Step through the north steel door into Koga's cellar—bay's sterilized and Colonel Mercer is waiting behind the inner bulkhead.",
        "es_sub": 'Patio despejado, Kovacs. Tus reflejos responden incluso antes de operarte. Entra por la puerta de acero norte al sótano del doctor Koga; ya está todo esterilizado y el Coronel Mercer espera detrás de la cámara contigua.',
        "en_tts": "Yard's clean, Kovacs. Your reflexes snap back even before surgery. Step through the north steel door into Koga's cellar—bay's sterilized and Colonel Mercer is waiting behind the inner bulkhead.",
        "es_tts": 'Patio despejado, Kovacs. Tus reflejos responden incluso antes de operarte. Entra por la puerta de acero norte al sótano del doctor Koga; ya está todo esterilizado y el Coronel Mercer espera detrás de la cámara contigua.',
    },
    {
        "id": 'dc_a1_koga_intro',
        "speaker": 'koga',
        "en_sub": "Onto the steel bench, Kovacs. We open the dorsal base under local cold without wireless anesthesia to excise the mycotoxin-scarred tissue and weld cryo-graphene bridges straight onto your terminals. When you wake, you'll carry full console current back into the Grid.",
        "es_sub": 'Tumbado sobre el acero, Kovacs. Vamos a abrir la base dorsal sin anestesia inalámbrica para extirpar el tejido quemado por la micotoxina y soldar puentes de grafeno frío directamente sobre tus terminales. Cuando despiertes, podrás soportar corriente completa de consola y volver a entrar en La Rejilla.',
        "en_tts": "Onto the steel bench, Kovacs. We open the dorsal base under local cold without wireless anesthesia to excise the mycotoxin-scarred tissue and weld cryo-graphene bridges straight onto your terminals. When you wake, you'll carry full console current back into the Grid.",
        "es_tts": 'Tumbado sobre el acero, Kovacs. Vamos a abrir la base dorsal sin anestesia inalámbrica para extirpar el tejido quemado por la micotoxina y soldar puentes de grafeno frío directamente sobre tus terminales. Cuando despiertes, podrás soportar corriente completa de consola y volver a entrar en La Rejilla.',
    },
    {
        "id": 'dc_a1_zero_wince',
        "speaker": 'v',
        "en_sub": "Keep it sharp, doc. I've spent a year trapped inside this broken frame listening to static every time I touch a deck.",
        "es_sub": 'Hágalo limpio, doctor. Llevo un año atrapado dentro de este cuerpo roto escuchando estática cada vez que intento conectarme.',
        "en_tts": "Keep it sharp, doc. I've spent a year trapped inside this broken frame listening to static every time I touch a deck.",
        "es_tts": 'Hágalo limpio, doctor. Llevo un año atrapado dentro de este cuerpo roto escuchando estática cada vez que intento conectarme.',
    },
    {
        "id": 'dc_a1_koga_post_op',
        "speaker": 'koga',
        "en_sub": "Graphene bridges sealed and pathways rock-steady. Buys you 48 clean hours of full bandwidth before recalibration. Hold on and keep your voice low before going behind that curtain: cleaning the toxin scars, my deep temporal probe hit something no street poison caused. Someone used a lab-grade scalpel to cleanly excise exactly 4 hours of your memory right around Clara's final night.",
        "es_sub": 'Puentes de grafeno sellados y vías estables. Te compran 48 horas limpias de ancho de banda total antes de necesitar calibración. Pero oye esto muy bajo antes de pasar tras la cortina: al limpiar las cicatrices de la toxina, mi sonda encontró algo que no causó ningún veneno callejero. Alguien realizó con bisturí de laboratorio una escisión perfecta para amputarte exactamente 4 horas de memoria alrededor de la última noche de Clara.',
        "en_tts": "Graphene bridges sealed and pathways rock-steady. Buys you forty-eight clean hours of full bandwidth before recalibration. Hold on and keep your voice low before going behind that curtain: cleaning the toxin scars, my deep temporal probe hit something no street poison caused. Someone used a lab-grade scalpel to cleanly excise exactly four hours of your memory right around Clara's final night.",
        "es_tts": 'Puentes de grafeno sellados y vías estables. Te compran cuarenta y ocho horas limpias de ancho de banda total antes de necesitar calibración. Pero oye esto muy bajo antes de pasar tras la cortina: al limpiar las cicatrices de la toxina, mi sonda encontró algo que no causó ningún veneno callejero. Alguien realizó con bisturí de laboratorio una escisión perfecta para amputarte exactamente cuatro horas de memoria alrededor de la última noche de Clara.',
    },
    {
        "id": 'dc_a1_mercer_offer',
        "speaker": 'mercer',
        "en_sub": "Steady pulse at last, Kovacs, and 100% neural lines. My trust cleared Koga's full surgical ledger and your Coffin 44 arrears. Now comes your half: one clean hardwire intrusion inside the subterranean Sensora Pyramid vault, one ROM cartridge pulled, and you reclaim your life on the Grid.",
        "es_sub": 'Pulso firme al fin, Kovacs, y vías neuronales al 100 %. Mi fideicomiso saldó ya toda la clínica y tu deuda del Ataúd 44. Ahora cumplimos tu parte del contrato: un asalto cableado dentro de la bóveda subterránea de la Pirámide Sensora, un cartucho ROM extraído, y vuelves a ser dueño de tu vida en La Rejilla.',
        "en_tts": "Steady pulse at last, Kovacs, and one hundred percent neural lines. My trust cleared Koga's full surgical ledger and your Coffin forty-four arrears. Now comes your half: one clean hardwire intrusion inside the subterranean Sensora Pyramid vault, one ROM cartridge pulled, and you reclaim your life on the Grid.",
        "es_tts": 'Pulso firme al fin, Kovacs, y vías neuronales al cien por cien. Mi fideicomiso saldó ya toda la clínica y tu deuda del Ataúd cuarenta y cuatro. Ahora cumplimos tu parte del contrato: un asalto cableado dentro de la bóveda subterránea de la Pirámide Sensora, un cartucho ROM extraído, y vuelves a ser dueño de tu vida en La Rejilla.',
    },
    {
        "id": 'dc_a1_zero_ask_patron',
        "speaker": 'v',
        "en_sub": "You paid for my nerves, Colonel—now give me the whole target: who owns the Sensora Pyramid and what's locked inside that ROM cartridge?",
        "es_sub": 'Ya pagaste mis nervios, Coronel, ahora dame el blanco completo: ¿qué es esa Pirámide Sensora y quién diablos está encerrado dentro de ese cartucho ROM?',
        "en_tts": "You paid for my nerves, Colonel—now give me the whole target: who owns the Sensora Pyramid and what's locked inside that ROM cartridge?",
        "es_tts": 'Ya pagaste mis nervios, Coronel, ahora dame el blanco completo: ¿qué es esa Pirámide Sensora y quién diablos está encerrado dentro de ese cartucho ROM?',
    },
    {
        "id": 'dc_a1_mercer_ans_patron',
        "speaker": 'mercer',
        "en_sub": "Sensora is my own outfit's Faraday citadel—Geneva Division—wrapped in triple copper shielding no antenna breaches. Inside its cryogenic vault they keep your old mentor, Elias 'Hex' Ward, frozen on read-only silicon. I'll level with you: this extraction runs completely off the books. If our own patrols spot you down there, they shoot to kill.",
        "es_sub": 'Sensora es la ciudadela Faraday de mi propia organización, la División Ginebra: triple blindaje de cobre donde ninguna antena penetra. En su bóveda criogénica mantienen confinado en un cartucho de solo lectura a tu antiguo mentor, Elias «Hex» Ward. Te lo digo sin rodeos: esta extracción es encubierta y fuera de cadena de mando oficial. Si nuestras propias patrullas os descubren abajo, abrirán fuego.',
        "en_tts": "Sensora is my own outfit's Faraday citadel—Geneva Division—wrapped in triple copper shielding no antenna breaches. Inside its cryogenic vault they keep your old mentor, Elias 'Hex' Ward, frozen on read-only silicon. I'll level with you: this extraction runs completely off the books. If our own patrols spot you down there, they shoot to kill.",
        "es_tts": 'Sensora es la ciudadela Faraday de mi propia organización, la División Ginebra: triple blindaje de cobre donde ninguna antena penetra. En su bóveda criogénica mantienen confinado en un cartucho de solo lectura a tu antiguo mentor, Elias Hex Ward. Te lo digo sin rodeos: esta extracción es encubierta y fuera de cadena de mando oficial. Si nuestras propias patrullas os descubren abajo, abrirán fuego.',
    },
    {
        "id": 'dc_a1_zero_ask_cut',
        "speaker": 'v',
        "en_sub": 'Koga found a razor-clean 4-hour memory excision alongside the toxin. Did Geneva Division carve out my head to bury what you did to Clara?',
        "es_sub": 'Koga halló un corte quirúrgico exacto de 4 horas en mi cabeza junto a la toxina. ¿Fue la División Ginebra quien me borró la memoria para tapar qué hicisteis con Clara?',
        "en_tts": 'Koga found a razor-clean four-hour memory excision alongside the toxin. Did Geneva Division carve out my head to bury what you did to Clara?',
        "es_tts": 'Koga halló un corte quirúrgico exacto de cuatro horas en mi cabeza junto a la toxina. ¿Fue la División Ginebra quien me borró la memoria para tapar qué hicisteis con Clara?',
    },
    {
        "id": 'dc_a1_mercer_ans_cut',
        "speaker": 'mercer',
        "en_sub": "Too many questions for a thief who couldn't hold a jack yesterday, Kovacs. Nine months ago I executed sealed containment orders without medical briefings. Still, every flight manifest from that dawn sits recorded on Sensora's internal bus. Pull Ward from the vault... and read for yourself how far Clara's shuttle flew.",
        "es_sub": 'Demasiadas preguntas para alguien que ayer no sostenía un cable, Kovacs. Hace nueve meses ejecuté órdenes selladas de contención desde arriba sin conocer historiales clínicos. Pero los archivos de vuelo de aquella noche siguen grabados en los servidores internos de Sensora. Recupera a Ward en la bóveda... y lee tú mismo hasta dónde llegó el vuelo de Clara.',
        "en_tts": "Too many questions for a thief who couldn't hold a jack yesterday, Kovacs. Nine months ago I executed sealed containment orders without medical briefings. Still, every flight manifest from that dawn sits recorded on Sensora's internal bus. Pull Ward from the vault... and read for yourself how far Clara's shuttle flew.",
        "es_tts": 'Demasiadas preguntas para alguien que ayer no sostenía un cable, Kovacs. Hace nueve meses ejecuté órdenes selladas de contención desde arriba sin conocer historiales clínicos. Pero los archivos de vuelo de aquella noche siguen grabados en los servidores internos de Sensora. Recupera a Ward en la bóveda... y lee tú mismo hasta dónde llegó el vuelo de Clara.',
    },
    {
        "id": 'dc_a1_zero_deal_accept',
        "speaker": 'v',
        "en_sub": "Word's good, Colonel. My operator hands are back, and I'm pulling Hex out of that freezer. Ready the switch for Sensora.",
        "es_sub": 'Palabra cumplida, Coronel. Tengo otra vez manos de operador y voy a sacar a Hex de ese agujero. Prepara el conmutador hacia Sensora.',
        "en_tts": "Word's good, Colonel. My operator hands are back, and I'm pulling Hex out of that freezer. Ready the switch for Sensora.",
        "es_tts": 'Palabra cumplida, Coronel. Tengo otra vez manos de operador y voy a sacar a Hex de ese agujero. Prepara el conmutador hacia Sensora.',
    },
    {
        "id": 'dc_a1_zero_deal_skeptic',
        "speaker": 'v',
        "en_sub": "I'll breach Sensora, Mercer... not because I trust Geneva an inch, but to rescue my mentor and find out what you did to Clara.",
        "es_sub": 'Entraré en Sensora, Mercer... pero para rescatar a mi maestro y averiguar qué hicisteis con Clara, no porque confíe un pelo en Ginebra.',
        "en_tts": "I'll breach Sensora, Mercer... not because I trust Geneva an inch, but to rescue my mentor and find out what you did to Clara.",
        "es_tts": 'Entraré en Sensora, Mercer... pero para rescatar a mi maestro y averiguar qué hicisteis con Clara, no porque confíe un pelo en Ginebra.',
    },
    {
        "id": 'dc_a1_mercer_seal',
        "speaker": 'mercer',
        "en_sub": "Settled. Take the infiltration magtape. Sable will ride your SimStim coaxial switch on descent. Test your new electrodes on Koga's deck before jacking back to Kabuki.",
        "es_sub": 'Cerrado. Toma la cinta magnética de infiltración. Sable cubrirá tu entrada por conmutador SimStim cableado. Verifica tus electrodos en la consola clínica de Koga antes de desconectar hacia Kabuki.',
        "en_tts": "Settled. Take the infiltration magtape. Sable will ride your SimStim coaxial switch on descent. Test your new electrodes on Koga's deck before jacking back to Kabuki.",
        "es_tts": 'Cerrado. Toma la cinta magnética de infiltración. Sable cubrirá tu entrada por conmutador SimStim cableado. Verifica tus electrodos en la consola clínica de Koga antes de desconectar hacia Kabuki.',
    },
    {
        "id": 'dc_a1_rime_electrode_ok',
        "speaker": 'rime',
        "en_sub": "Synaptic bandwidth verified at 100% with zero thermal loss. You're Vance Kovacs whole again, Zero. Return to Kabuki bridge to slot Track Two toward the Sensora Pyramid.",
        "es_sub": 'Ancho de banda sináptico verificado al 100 % sin pérdidas térmicas. Ya vuelves a ser Vance Kovacs al completo, Cero. Regresa al puente de Kabuki para cargar la segunda pista rumbo a la Pirámide Sensora.',
        "en_tts": "Synaptic bandwidth verified at one hundred percent with zero thermal loss. You're Vance Kovacs whole again, Zero. Return to Kabuki bridge to slot Track Two toward the Sensora Pyramid.",
        "es_tts": 'Ancho de banda sináptico verificado al cien por cien sin pérdidas térmicas. Ya vuelves a ser Vance Kovacs al completo, Cero. Regresa al puente de Kabuki para cargar la segunda pista rumbo a la Pirámide Sensora.',
    },
    {
        "id": 'dc_narr_p0_bridge',
        "speaker": 'narrator',
        "en_sub": "Night City, 2077. Beneath Kabuki's damp concrete rests an impossible relic from before the DataKrash: a 1986 magnetic sarcophagus. Inside lie no ordinary logs, but the living neural tape of Vance 'Zero' Kovacs—an elite console cowboy torn out of the digital world when someone scorched his nerves with toxin... leaving him without memories, without a net, and with five drawers sealed under a copper lock.",
        "es_sub": 'Night City, año 2077. Bajo el hormigón húmedo de Kabuki descansa un vestigio imposible anterior al DataKrash: un sarcófago magnético de 1986. Dentro no hay archivos comunes, sino la cinta neuronal viva de Vance «Cero» Kovacs: un vaquero de consola de élite arrancado del mundo digital cuando alguien le abrasó los nervios con toxina... dejándole sin memoria, sin red y con cinco cajones sellados bajo llave de cobre.',
        "en_tts": "Night City, twenty seventy-seven. Beneath Kabuki's damp concrete rests an impossible relic from before the DataKrash: a nineteen eighty-six magnetic sarcophagus. Inside lie no ordinary logs, but the living neural tape of Vance 'Zero' Kovacs—an elite console cowboy torn out of the digital world when someone scorched his nerves with toxin... leaving him without memories, without a net, and with five drawers sealed under a copper lock.",
        "es_tts": 'Night City, año dos mil setenta y siete. Bajo el hormigón húmedo de Kabuki descansa un vestigio imposible anterior al DataKrash: un sarcófago magnético de mil novecientos ochenta y seis. Dentro no hay archivos comunes, sino la cinta neuronal viva de Vance Cero Kovacs: un vaquero de consola de élite arrancado del mundo digital cuando alguien le abrasó los nervios con toxina... dejándole sin memoria, sin red y con cinco cajones sellados bajo llave de cobre.',
    },
    {
        "id": 'dc_narr_a1_alley',
        "speaker": 'v',
        "en_sub": "Stepping back into Zero's recorded skin beneath this off-grid rain. Ever since Clara vanished and my synapses burned out, Rime is the only voice left routing copper switches through Grey Dock.",
        "es_sub": 'Vuelvo a la piel grabada de Cero en esta lluvia sin cobertura ni red inalámbrica. Desde que desapareció Clara y me abrasaron las sinapsis, Escarcha es el único que mueve las líneas fijas de cobre en Dársena Gris.',
        "en_tts": "Stepping back into Zero's recorded skin beneath this off-grid rain. Ever since Clara vanished and my synapses burned out, Rime is the only voice left routing copper switches through Grey Dock.",
        "es_tts": 'Vuelvo a la piel grabada de Cero en esta lluvia sin cobertura ni red inalámbrica. Desde que desapareció Clara y me abrasaron las sinapsis, Escarcha es el único que mueve las líneas fijas de cobre en Dársena Gris.',
    },
    {
        "id": 'dc_narr_a1_bar',
        "speaker": 'v',
        "en_sub": "The Broken Beacon reeks of cheap smoke, ozone, and old machine oil. Vasko holds the counter to screen strangers... if Rime routed me through that door, both Mercer's courier and our way out are waiting inside.",
        "es_sub": 'El Faro Roto huele a tabaco barato, ozono y lubricante viejo. Vasko aguanta tras la barra para filtrar desconocidos... si Escarcha me mandó cruzar esta puerta, aquí dentro esperan el contacto y la llave del patio.',
        "en_tts": "The Broken Beacon reeks of cheap smoke, ozone, and old machine oil. Vasko holds the counter to screen strangers... if Rime routed me through that door, both Mercer's courier and our way out are waiting inside.",
        "es_tts": 'El Faro Roto huele a tabaco barato, ozono y lubricante viejo. Vasko aguanta tras la barra para filtrar desconocidos... si Escarcha me mandó cruzar esta puerta, aquí dentro esperan el contacto y la llave del patio.',
    },
    {
        "id": 'dc_narr_a1_yard',
        "speaker": 'v',
        "en_sub": "The freight yard between the bar and Dr. Koga's backroom clinic. Mercer's hired guns guard that steel door ahead... I can short the copper breaker box right beside this wall, or clear the yard with iron.",
        "es_sub": 'El patio trasero entre el bar y la clínica clandestina del doctor Koga. Los perros armados de Mercer bloquean la puerta metálica del fondo... Puedo puentear la caja de registro eléctrica de cobre junto al muro o abrirme paso a tiros.',
        "en_tts": "The freight yard between the bar and Dr. Koga's backroom clinic. Mercer's hired guns guard that steel door ahead... I can short the copper breaker box right beside this wall, or clear the yard with iron.",
        "es_tts": 'El patio trasero entre el bar y la clínica clandestina del doctor Koga. Los perros armados de Mercer bloquean la puerta metálica del fondo... Puedo puentear la caja de registro eléctrica de cobre junto al muro o abrirme paso a tiros.',
    },
    {
        "id": 'dc_narr_a1_clinic',
        "speaker": 'v',
        "en_sub": "Cold surgical steel, liquid nitrogen, and sharp antiseptic. Made it to Koga's table... Somebody is dumping a fortune to rebuild my hardwired nerves, and Colonel Mercer is about to name the price.",
        "es_sub": 'Acero frío, nitrógeno líquido y olor a antiséptico. Al fin la mesa de Koga... Alguien está pagando una fortuna por recomponer mis nervios cableados, y pronto sabré qué exige a cambio el Coronel Mercer.',
        "en_tts": "Cold surgical steel, liquid nitrogen, and sharp antiseptic. Made it to Koga's table... Somebody is dumping a fortune to rebuild my hardwired nerves, and Colonel Mercer is about to name the price.",
        "es_tts": 'Acero frío, nitrógeno líquido y olor a antiséptico. Al fin la mesa de Koga... Alguien está pagando una fortuna por recomponer mis nervios cableados, y pronto sabré qué exige a cambio el Coronel Mercer.',
    },
    {
        "id": 'dc_narr_a1_outro',
        "speaker": 'narrator',
        "en_sub": "Track One halts beneath Kabuki bridge as the second steel locker opens to grant 'Sable's Mirror.' Every piece finally locks into frame: Kovacs accepted Koga's surgery to reclaim his life in the Grid and chase Clara's last lead... only to learn his patron is sending him secretly against his own division to rescue his lost mentor, Elias 'Hex' Ward.",
        "es_sub": 'La Pista Uno termina bajo el viaducto de Kabuki y el segundo cajón del sarcófago se abre entregando el arma icónica «Espejo de Sable». Al fin todo cobra sentido: Kovacs aceptó la operación de Koga para recuperar su acceso vital a La Rejilla y seguir el único rastro de Clara... pero ahora descubre que su patrón le manda asaltar en secreto la bóveda de su propia división para rescatar a su maestro perdido, Elias «Hex» Ward.',
        "en_tts": "Track One halts beneath Kabuki bridge as the second steel locker opens to grant 'Sable's Mirror.' Every piece finally locks into frame: Kovacs accepted Koga's surgery to reclaim his life in the Grid and chase Clara's last lead... only to learn his patron is sending him secretly against his own division to rescue his lost mentor, Elias 'Hex' Ward.",
        "es_tts": 'La Pista Uno termina bajo el viaducto de Kabuki y el segundo cajón del sarcófago se abre entregando el arma icónica Espejo de Sable. Al fin todo cobra sentido: Kovacs aceptó la operación de Koga para recuperar su acceso vital a La Rejilla y seguir el único rastro de Clara... pero ahora descubre que su patrón le manda asaltar en secreto la bóveda de su propia división para rescatar a su maestro perdido, Elias Hex Ward.',
    },
    {
        "id": 'dc_narr_p0_coffin44',
        "speaker": 'narrator',
        "en_sub": "Fourteen days overdue on rent, stale air thick with burnt solder, and the wreckage of a life ripped out by the roots. Beneath the green phosphor rests a hurried thermal note from before Vance blacked out: someone shifted Clara's frequency upward before the toxin struck.",
        "es_sub": 'Catorce días de alquiler sin pagar, aire viciado a estaño viejo y el rastro de una vida arrancada de cuajo. Bajo el tubo verde descansa una nota térmica escrita con prisa antes del apagón de Vance: alguien desvió la frecuencia de Clara hacia una ruta superior antes de que cayera el veneno.',
        "en_tts": "Fourteen days overdue on rent, stale air thick with burnt solder, and the wreckage of a life ripped out by the roots. Beneath the green phosphor rests a hurried thermal note from before Vance blacked out: someone shifted Clara's frequency upward before the toxin struck.",
        "es_tts": 'Catorce días de alquiler sin pagar, aire viciado a estaño viejo y el rastro de una vida arrancada de cuajo. Bajo el tubo verde descansa una nota térmica escrita con prisa antes del apagón de Vance: alguien desvió la frecuencia de Clara hacia una ruta superior antes de que cayera el veneno.',
    },
    {
        "id": 'dc_narr_p0_grid_after',
        "speaker": 'v',
        "en_sub": "The analog matrix just locked in, yet without a modern Net every signal feels colder and closer to the bone. Outside under Grey Dock's acid rain, Rime is waiting at that waterfront payphone like a ghost riding magnetic tape.",
        "es_sub": 'La matriz analógica acaba de responder, pero sin la Red moderna cada señal suena más fría y real. Ahí fuera, bajo la lluvia de Dársena Gris, Escarcha espera en esa cabina telefónica como un fantasma en cinta magnética.',
        "en_tts": "The analog matrix just locked in, yet without a modern Net every signal feels colder and closer to the bone. Outside under Grey Dock's acid rain, Rime is waiting at that waterfront payphone like a ghost riding magnetic tape.",
        "es_tts": 'La matriz analógica acaba de responder, pero sin la Red moderna cada señal suena más fría y real. Ahí fuera, bajo la lluvia de Dársena Gris, Escarcha espera en esa cabina telefónica como un fantasma en cinta magnética.',
    },
    {
        "id": 'dc_narr_a1_after_sable',
        "speaker": 'v',
        "en_sub": "Sable doesn't draw unless ordered, yet tucked inside her coat sat the exact air-freight manifest code Clara used before she disappeared. Down in Grey Dock, every clean favor smells like old blood.",
        "es_sub": 'Sable no dispara si no se lo ordenan, pero bajo ese abrigo llevaba el mismo código de carga aérea que usaba Clara antes de esfumarse. En Dársena Gris todo el mundo vende favores manchados de sangre vieja.',
        "en_tts": "Sable doesn't draw unless ordered, yet tucked inside her coat sat the exact air-freight manifest code Clara used before she disappeared. Down in Grey Dock, every clean favor smells like old blood.",
        "es_tts": 'Sable no dispara si no se lo ordenan, pero bajo ese abrigo llevaba el mismo código de carga aérea que usaba Clara antes de esfumarse. En Dársena Gris todo el mundo vende favores manchados de sangre vieja.',
    },
    {
        "id": 'dc_narr_a1_yard_after',
        "speaker": 'v',
        "en_sub": "Goro wasn't collecting bar scrip—somebody inside Zero's old syndicate caught wind he was walking into Doctor Koga's bay, and feared what he might remember once his head cleared.",
        "es_sub": 'Goro no cobraba deudas de barra: alguien del antiguo sindicato sabía que Cero iba al quirófano del doctor Koga y temía que volviera a recordar lo que le arrancaron de la cabeza.',
        "en_tts": "Goro wasn't collecting bar scrip—somebody inside Zero's old syndicate caught wind he was walking into Doctor Koga's bay, and feared what he might remember once his head cleared.",
        "es_tts": 'Goro no cobraba deudas de barra: alguien del antiguo sindicato sabía que Cero iba al quirófano del doctor Koga y temía que volviera a recordar lo que le arrancaron de la cabeza.',
    },
    {
        "id": 'dc_narr_a1_after_surgery',
        "speaker": 'v',
        "en_sub": "Graphene bridges wired across burned nerves... and a surgical four-hour void around Clara's final night. Mercer didn't pay to heal Zero out of mercy—he bought himself a human fuse with an expiration clock.",
        "es_sub": 'Placas de grafeno sobre nervios quemados... y un hueco quirúrgico de cuatro horas exactas alrededor de la última noche de Clara. Mercer no compró la curación de Cero por piedad: compró un cable humano con fecha de caducidad.',
        "en_tts": "Graphene bridges wired across burned nerves... and a surgical four-hour void around Clara's final night. Mercer didn't pay to heal Zero out of mercy—he bought himself a human fuse with an expiration clock.",
        "es_tts": 'Placas de grafeno sobre nervios quemados... y un hueco quirúrgico de cuatro horas exactas alrededor de la última noche de Clara. Mercer no compró la curación de Cero por piedad: compró un cable humano con fecha de caducidad.',
    },
    {
        "id": 'dc_narr_a1_mercer_room',
        "speaker": 'v',
        "en_sub": "Behind Koga's steel sits a dead room without windows. If Mercer is finally putting the Sensora Pyramid on the table, it's because Hex's trail—and maybe Clara's—end behind the exact same vault door.",
        "es_sub": 'Detrás del acero de Koga esperaba esta cámara sin ventanas. Si Mercer está dispuesto a revelar su objetivo tras la Pirámide Sensora, es porque el rastro de Hex... y quizá el de Clara, terminan detrás de la misma puerta.',
        "en_tts": "Behind Koga's steel sits a dead room without windows. If Mercer is finally putting the Sensora Pyramid on the table, it's because Hex's trail—and maybe Clara's—end behind the exact same vault door.",
        "es_tts": 'Detrás del acero de Koga esperaba esta cámara sin ventanas. Si Mercer está dispuesto a revelar su objetivo tras la Pirámide Sensora, es porque el rastro de Hex... y quizá el de Clara, terminan detrás de la misma puerta.',
    },
    {
        "id": 'dc_a2_sable_ctrl_01',
        "speaker": 'sable',
        "en_sub": "We're inside Sensora's Faraday cage now, Zero. Zero airwaves, zero extraction cover. The cryogenic vault gallery lies directly beneath this control deck.",
        "es_sub": 'Ya estamos dentro de la jaula Faraday de Sensora, Cero. Cero señal por aire, cero cobertura de rescate. La galería de la bóveda criogénica está justo debajo de esta planta técnica.',
        "en_tts": "We're inside Sensora's Faraday cage now, Zero. Zero airwaves, zero extraction cover. The cryogenic vault gallery lies directly beneath this control deck.",
        "es_tts": 'Ya estamos dentro de la jaula Faraday de Sensora, Cero. Cero señal por aire, cero cobertura de rescate. La galería de la bóveda criogénica está justo debajo de esta planta técnica.',
    },
    {
        "id": 'dc_a2_zero_ask_simstim',
        "speaker": 'v',
        "en_sub": "How do we run this sweep blind, and why are we cutting through Mercer's own soldiers downstairs?",
        "es_sub": '¿Cómo vamos a coordinar el asalto a ciegas, y por qué tenemos que eliminar a hombres del propio Mercer?',
        "en_tts": "How do we run this sweep blind, and why are we cutting through Mercer's own soldiers downstairs?",
        "es_tts": '¿Cómo vamos a coordinar el asalto a ciegas, y por qué tenemos que eliminar a hombres del propio Mercer?',
    },
    {
        "id": 'dc_a2_sable_ctrl_plan',
        "speaker": 'sable',
        "en_sub": "Mercer's stealing from his own house behind Geneva high command's back; if they spot us below, they shoot first. Use that coaxial panel to tap my live SimStim feed, sweep the wired CCTV chain, and kill the gallery turret before I step through the airlock.",
        "es_sub": 'Mercer está robando el cartucho de su propia bóveda a espaldas del mando central de Ginebra; si nos ven abajo, nos abaten como infiltrados. Usa ese panel coaxial para activar mi enlace SimStim en vivo, barrer el circuito cerrado de cámaras y cortar la torreta automática antes de que yo cruce la esclusa.',
        "en_tts": "Mercer's stealing from his own house behind Geneva high command's back; if they spot us below, they shoot first. Use that coaxial panel to tap my live SimStim feed, sweep the wired CCTV chain, and kill the gallery turret before I step through the airlock.",
        "es_tts": 'Mercer está robando el cartucho de su propia bóveda a espaldas del mando central de Ginebra; si nos ven abajo, nos abaten como infiltrados. Usa ese panel coaxial para activar mi enlace SimStim en vivo, barrer el circuito cerrado de cámaras y cortar la torreta automática antes de que yo cruce la esclusa.',
    },
    {
        "id": 'dc_a2_zero_start_op',
        "speaker": 'v',
        "en_sub": "Drop down to the lower airlock, Sable. My nerves are firing at 100%; I'll clear your hall over copper.",
        "es_sub": 'Baja hacia la esclusa inferior, Sable. Mis nervios responden al 100 %; yo te despejo la galería desde la consola.',
        "en_tts": "Drop down to the lower airlock, Sable. My nerves are firing at one hundred percent; I'll clear your hall over copper.",
        "es_tts": 'Baja hacia la esclusa inferior, Sable. Mis nervios responden al cien por cien; yo te despejo la galería desde la consola.',
    },
    {
        "id": 'dc_a2_sable_ctrl_go',
        "speaker": 'sable',
        "en_sub": "Copy that. Pop that hatch once the turret dies and we'll pull Ward together.",
        "es_sub": 'Recibido. Abre esa esclusa en cuanto caiga la torreta y bajamos juntos a por Ward.',
        "en_tts": "Copy that. Pop that hatch once the turret dies and we'll pull Ward together.",
        "es_tts": 'Recibido. Abre esa esclusa en cuanto caiga la torreta y bajamos juntos a por Ward.',
    },
    {
        "id": 'dc_a2_rime_wire_ready',
        "speaker": 'rime',
        "en_sub": "Coaxial trunk stabilized, Zero. You can toggle between Sable's optical SimStim stream and the lower gallery's wired cameras.",
        "es_sub": 'Línea coaxial estabilizada, Cero. Ya puedes alternar entre los ojos de Sable por SimStim y las cámaras cableadas de la galería inferior.',
        "en_tts": "Coaxial trunk stabilized, Zero. You can toggle between Sable's optical SimStim stream and the lower gallery's wired cameras.",
        "es_tts": 'Línea coaxial estabilizada, Cero. Ya puedes alternar entre los ojos de Sable por SimStim y las cámaras cableadas de la galería inferior.',
    },
    {
        "id": 'dc_a2_sable_simstim_cam',
        "speaker": 'sable',
        "en_sub": 'SimStim feed crystal clear. Two Geneva troopers guard the Kuang-0 turret mid-corridor. Shut it down from your deck before descending.',
        "es_sub": 'Canal SimStim limpio. Dos soldados de la División Ginebra cubren la torreta Kuang-0 en el centro del pasillo. Apágala desde la consola antes de bajar.',
        "en_tts": 'SimStim feed crystal clear. Two Geneva troopers guard the Kuang Zero turret mid-corridor. Shut it down from your deck before descending.',
        "es_tts": 'Canal SimStim limpio. Dos soldados de la División Ginebra cubren la torreta Kuang Cero en el centro del pasillo. Apágala desde la consola antes de bajar.',
    },
    {
        "id": 'dc_a2_rime_turret_down',
        "speaker": 'rime',
        "en_sub": 'Kuang-0 pulse delivered without thermal bleed. Turret offline and lower airlock mag-bolt released.',
        "es_sub": 'Pulso Kuang-0 entregado sin pérdidas térmicas. Torreta desconectada y cerrojo magnético de la esclusa abierto.',
        "en_tts": 'Kuang Zero pulse delivered without thermal bleed. Turret offline and lower airlock mag-bolt released.',
        "es_tts": 'Pulso Kuang Cero entregado sin pérdidas térmicas. Torreta desconectada y cerrojo magnético de la esclusa abierto.',
    },
    {
        "id": 'dc_a2_sable_simstim_clear',
        "speaker": 'sable',
        "en_sub": 'Turret just died beneath my boots. Cross the airlock and drop down with me before that patrol seals the chamber.',
        "es_sub": 'Torreta muerta bajo mis pies. Cruza el umbral y baja conmigo a despejar esa patrulla antes de que sellen la cámara.',
        "en_tts": 'Turret just died beneath my boots. Cross the airlock and drop down with me before that patrol seals the chamber.',
        "es_tts": 'Torreta muerta bajo mis pies. Cruza el umbral y baja conmigo a despejar esa patrulla antes de que sellen la cámara.',
    },
    {
        "id": 'dc_a2_geneva_hall_bark',
        "speaker": 'geneva',
        "en_sub": 'Hardwired intrusion in cryogenic sublevel! All Geneva units open fire and lock down the vault approach!',
        "es_sub": '¡Intrusión cableada en subnivel criogénico! ¡Todas las unidades, abran fuego y sellen el acceso a la bóveda!',
        "en_tts": 'Hardwired intrusion in cryogenic sublevel! All Geneva units open fire and lock down the vault approach!',
        "es_tts": '¡Intrusión cableada en subnivel criogénico! ¡Todas las unidades, abran fuego y sellen el acceso a la bóveda!',
    },
    {
        "id": 'dc_a2_sable_vault_ready',
        "speaker": 'sable',
        "en_sub": 'Gallery clear, Zero. Cross into the freezer vault, lift the ROM cartridge off the pedestal, and slot it on the south bench.',
        "es_sub": 'Galería limpia, Cero. Cruza la compuerta de la cámara helada, saca el cartucho ROM del pedestal y enchúfalo en la consola del lado sur.',
        "en_tts": 'Gallery clear, Zero. Cross into the freezer vault, lift the ROM cartridge off the pedestal, and slot it on the south bench.',
        "es_tts": 'Galería limpia, Cero. Cruza la compuerta de la cámara helada, saca el cartucho ROM del pedestal y enchúfalo en la consola del lado sur.',
    },
    {
        "id": 'dc_a2_hex_wake_01',
        "speaker": 'hex',
        "en_sub": "What the hell...? Those fast keystrokes belong to Vance Kovacs? You son of a bitch—word along the docks swore the syndicate kicked you off the Grid for good. Never figured you'd crack open a Geneva deep-freeze to wake me up...",
        "es_sub": '¿Qué demonios...? ¿Esos pulsos rápidos son de Vance Kovacs? Hijo de perra, corría el rumor en toda la costa de que el sindicato te había expulsado de La Rejilla para siempre. Mira que venir a sacarme de una nevera de Ginebra...',
        "en_tts": "What the hell...? Those fast keystrokes belong to Vance Kovacs? You son of a bitch—word along the docks swore the syndicate kicked you off the Grid for good. Never figured you'd crack open a Geneva deep-freeze to wake me up...",
        "es_tts": '¿Qué demonios...? ¿Esos pulsos rápidos son de Vance Kovacs? Hijo de perra, corría el rumor en toda la costa de que el sindicato te había expulsado de La Rejilla para siempre. Mira que venir a sacarme de una nevera de Ginebra...',
    },
    {
        "id": 'dc_a2_zero_ask_curse',
        "speaker": 'v',
        "en_sub": 'Hex... they just welded graphene down my spine so I could jack back in... tell me straight: are you truly alive inside that cassette?',
        "es_sub": 'Hex... me han reconstruido la espalda con grafeno para volver a conectarme... pero dime la verdad: ¿sigues realmente vivo dentro de ese cartucho?',
        "en_tts": 'Hex... they just welded graphene down my spine so I could jack back in... tell me straight: are you truly alive inside that cassette?',
        "es_tts": 'Hex... me han reconstruido la espalda con grafeno para volver a conectarme... pero dime la verdad: ¿sigues realmente vivo dentro de ese cartucho?',
    },
    {
        "id": 'dc_a2_hex_ans_curse',
        "speaker": 'hex',
        "en_sub": "Flesh died two years ago, kid. What they locked in here is my whole mind burned onto read-only ROM: I keep every memory up to the second my heart stopped, yet I can't write a single new second. Cut my power, and I snap right back to this frozen instant. Listen carefully: I'll crack every orbital vault you need if you swear right here that, once we're done, you wipe my cartridge clean forever.",
        "es_sub": 'Morí en la carne hace dos años, muchacho. Lo que encerraron aquí es mi mente entera grabada en ROM de solo lectura: conservo mis recuerdos hasta el segundo exacto de mi muerte, pero no puedo formar ni un solo recuerdo nuevo. Cada vez que me quitan corriente vuelvo a este segundo congelado. Escúchame: abriré cualquier bóveda que necesites si me juras por lo más sagrado que, cuando acabemos, borrarás mi cartucho para siempre.',
        "en_tts": "Flesh died two years ago, kid. What they locked in here is my whole mind burned onto read-only ROM: I keep every memory up to the second my heart stopped, yet I can't write a single new second. Cut my power, and I snap right back to this frozen instant. Listen carefully: I'll crack every orbital vault you need if you swear right here that, once we're done, you wipe my cartridge clean forever.",
        "es_tts": 'Morí en la carne hace dos años, muchacho. Lo que encerraron aquí es mi mente entera grabada en ROM de solo lectura: conservo mis recuerdos hasta el segundo exacto de mi muerte, pero no puedo formar ni un solo recuerdo nuevo. Cada vez que me quitan corriente vuelvo a este segundo congelado. Escúchame: abriré cualquier bóveda que necesites si me juras por lo más sagrado que, cuando acabemos, borrarás mi cartucho para siempre.',
    },
    {
        "id": 'dc_a2_zero_ask_twist',
        "speaker": 'v',
        "en_sub": "Koga found a 4-hour surgical hole carved out of my skull... Cross-check Geneva's internal medical log, maestro: why steal those hours, and where is Clara?",
        "es_sub": 'Koga encontró una amputación quirúrgica de 4 horas exactas en mi cráneo... Mira el archivo interno de Ginebra, maestro: ¿por qué me quitaron ese trozo de vida y dónde está Clara?',
        "en_tts": "Koga found a four-hour surgical hole carved out of my skull... Cross-check Geneva's internal medical log, maestro: why steal those hours, and where is Clara?",
        "es_tts": 'Koga encontró una amputación quirúrgica de cuatro horas exactas en mi cráneo... Mira el archivo interno de Ginebra, maestro: ¿por qué me quitaron ese trozo de vida y dónde está Clara?',
    },
    {
        "id": 'dc_a2_hex_ans_twist',
        "speaker": 'hex',
        "en_sub": "Damn Mercer to hell... Look at these sealed year-old timestamps, Vance. Your poisoning and exile weren't street luck—you brushed a secret bus inside Project Mnemos, and someone weaponized that spinal toxin as a biological firewall to hide those 4 hours... Now brace your pulse, kid: that exact dawn, Clara left Night City on a classified shuttle straight to Ivory Villa, up on Solstice Orbital Spire!",
        "es_sub": 'Maldito Mercer... Mira los registros sellados de hace un año, Vance. Tu veneno y tu destierro no fueron casualidad: rozaste un bus secreto del proyecto Mnemos, y alguien usó esa lesión dorsal como cortafuegos biológico para ocultarte esas 4 horas... ¡Y sujétate el pulso, chico: esa misma madrugada sacaron a Clara de Night City en una lanzadera clasificada hacia Villa Marfil, arriba en la estación orbital Aguja Solsticio!',
        "en_tts": "Damn Mercer to hell... Look at these sealed year-old timestamps, Vance. Your poisoning and exile weren't street luck—you brushed a secret bus inside Project Mnemos, and someone weaponized that spinal toxin as a biological firewall to hide those four hours... Now brace your pulse, kid: that exact dawn, Clara left Night City on a classified shuttle straight to Ivory Villa, up on Solstice Orbital Spire!",
        "es_tts": 'Maldito Mercer... Mira los registros sellados de hace un año, Vance. Tu veneno y tu destierro no fueron casualidad: rozaste un bus secreto del proyecto Mnemos, y alguien usó esa lesión dorsal como cortafuegos biológico para ocultarte esas cuatro horas... ¡Y sujétate el pulso, chico: esa misma madrugada sacaron a Clara de Night City en una lanzadera clasificada hacia Villa Marfil, arriba en la estación orbital Aguja Solsticio!',
    },
    {
        "id": 'dc_a2_zero_promise_burn',
        "speaker": 'v',
        "en_sub": "I swear on my word I'll erase your cartridge in peace when this ends. Killing power and taking you out now.",
        "es_sub": 'Juro que apagaré tu cartucho en paz cuando acabemos, maestro. Corto el bus y te saco de aquí ahora mismo.',
        "en_tts": "I swear on my word I'll erase your cartridge in peace when this ends. Killing power and taking you out now.",
        "es_tts": 'Juro que apagaré tu cartucho en paz cuando acabemos, maestro. Corto el bus y te saco de aquí ahora mismo.',
    },
    {
        "id": 'dc_a2_hex_signoff',
        "speaker": 'hex',
        "en_sub": "That's my boy, Kovacs. See you 200 kilometers up when you plug me back in... and keep both eyes on that booth voice calling herself Rime—she's awfully eager to crack open orbit.",
        "es_sub": 'Así me gusta, Kovacs. Nos vemos a 200 kilómetros de altura cuando vuelvas a enchufarme... y ten mil ojos con esa voz de cabina llamada Escarcha: tiene demasiada prisa por abrir la órbita.',
        "en_tts": "That's my boy, Kovacs. See you two hundred kilometers up when you plug me back in... and keep both eyes on that booth voice calling herself Rime—she's awfully eager to crack open orbit.",
        "es_tts": 'Así me gusta, Kovacs. Nos vemos a doscientos kilómetros de altura cuando vuelvas a enchufarme... y ten mil ojos con esa voz de cabina llamada Escarcha: tiene demasiada prisa por abrir la órbita.',
    },
    {
        "id": 'dc_a2_geneva_purge_bark',
        "speaker": 'geneva',
        "en_sub": 'Omega Alert: class-zero construct theft! Purge squad breaching north bridge—terminate targets before they hit the duct!',
        "es_sub": '¡Alarma Omega: robo de constructo clase cero! ¡Escuadrón de purga por el puente norte, eliminen a los intrusos antes de que salgan!',
        "en_tts": 'Omega Alert: class-zero construct theft! Purge squad breaching north bridge—terminate targets before they hit the duct!',
        "es_tts": '¡Alarma Omega: robo de constructo clase cero! ¡Escuadrón de purga por el puente norte, eliminen a los intrusos antes de que salgan!',
    },
    {
        "id": 'dc_a2_sable_vault_warn',
        "speaker": 'sable',
        "en_sub": 'Purge team inbound, Zero! Hold the aisle while I crack the north extraction chute.',
        "es_sub": '¡Purga encima, Cero! Aguanta el pasillo mientras abro el conducto de extracción norte.',
        "en_tts": 'Purge team inbound, Zero! Hold the aisle while I crack the north extraction chute.',
        "es_tts": '¡Purga encima, Cero! Aguanta el pasillo mientras abro el conducto de extracción norte.',
    },
    {
        "id": 'dc_a2_sable_escape_ok',
        "speaker": 'sable',
        "en_sub": 'Chute clear! Tuck that cold cartridge under your coat and move before they flood the floor with cryo-gas.',
        "es_sub": '¡Conducto libre! Guarda ese cartucho frío bajo el abrigo y escapemos antes de que inunden la planta con gas.',
        "en_tts": 'Chute clear! Tuck that cold cartridge under your coat and move before they flood the floor with cryo-gas.',
        "es_tts": '¡Conducto libre! Guarda ese cartucho frío bajo el abrigo y escapemos antes de que inunden la planta con gas.',
    },
    {
        "id": 'dc_narr_a2_entry',
        "speaker": 'v',
        "en_sub": "Reel two on the 1986-X sarcophagus drops straight beneath the Sensora Pyramid's armor. Dead copper silence, ozone chill, and shielding built to kill every wireless frequency from 2077.",
        "es_sub": 'La pista dos de la cinta 1986-X cae directa bajo el blindaje de la Pirámide Sensora. Silencio absoluto, olor a ozono y muros de cobre pensados para ahogar cualquier señal inalámbrica de 2077.',
        "en_tts": "Reel two on the nineteen eighty-six X sarcophagus drops straight beneath the Sensora Pyramid's armor. Dead copper silence, ozone chill, and shielding built to kill every wireless frequency from twenty seventy-seven.",
        "es_tts": 'La pista dos de la cinta mil novecientos ochenta y seis X cae directa bajo el blindaje de la Pirámide Sensora. Silencio absoluto, olor a ozono y muros de cobre pensados para ahogar cualquier señal inalámbrica de dos mil setenta y siete.',
    },
    {
        "id": 'dc_narr_a2_simstim',
        "speaker": 'v',
        "en_sub": "The SimStim switch snaps shut and suddenly I'm riding Sable's icy pulse alongside closed-circuit camera hum. No cloud shortcuts—down here, copper cable is the only law.",
        "es_sub": 'El conmutador SimStim hace clic en la muñeca y de pronto comparto el pulso helado de Sable y el zumbido de las cámaras en circuito cerrado. Nada de nube ni trucos fáciles: aquí solo manda el cobre.',
        "en_tts": "The SimStim switch snaps shut and suddenly I'm riding Sable's icy pulse alongside closed-circuit camera hum. No cloud shortcuts—down here, copper cable is the only law.",
        "es_tts": 'El conmutador SimStim hace clic en la muñeca y de pronto comparto el pulso helado de Sable y el zumbido de las cámaras en circuito cerrado. Nada de nube ni trucos fáciles: aquí solo manda el cobre.',
    },
    {
        "id": 'dc_narr_a2_hall',
        "speaker": 'v',
        "en_sub": 'One floor down wait Geneva Division gunmen and the dead whine of an overloaded corridor turret. Zero got his nerve pathways back, yet without his old net every hallway still bleeds.',
        "es_sub": 'Un piso más abajo esperan los hombres de la División Ginebra y el zumbido muerto de la torreta recién apagada. Cero tenía las manos listas... pero sin su vieja red cada paso cuesta sangre.',
        "en_tts": 'One floor down wait Geneva Division gunmen and the dead whine of an overloaded corridor turret. Zero got his nerve pathways back, yet without his old net every hallway still bleeds.',
        "es_tts": 'Un piso más abajo esperan los hombres de la División Ginebra y el zumbido muerto de la torreta recién apagada. Cero tenía las manos listas... pero sin su vieja red cada paso cuesta sangre.',
    },
    {
        "id": 'dc_narr_a2_vault',
        "speaker": 'v',
        "en_sub": "Sensora's cryogenic core. Hanging inside mist columns sits all that remains of Elias 'Hex' Ward—a man locked inside read-only silicon who only wakes when somebody forces juice across his pins.",
        "es_sub": 'La cámara criogénica de Sensora. Entre columnas de vapor frío descansa el último vestigio de Elias «Hex» Ward: un hombre reducido a silicio de solo lectura que solo despierta cuando alguien le enchufa corriente.',
        "en_tts": "Sensora's cryogenic core. Hanging inside mist columns sits all that remains of Elias 'Hex' Ward—a man locked inside read-only silicon who only wakes when somebody forces juice across his pins.",
        "es_tts": 'La cámara criogénica de Sensora. Entre columnas de vapor frío descansa el último vestigio de Elias Hex Ward: un hombre reducido a silicio de solo lectura que solo despierta cuando alguien le enchufa corriente.',
    },
    {
        "id": 'dc_narr_a2_twist',
        "speaker": 'v',
        "en_sub": "Four hours amputated as a biological firewall, and Clara's call-sign stamped on an orbital shuttle toward Solstice Spire... Mercer, Rime, and Geneva Division are all hiding something upstairs.",
        "es_sub": 'Cuatro horas borradas como cortafuegos biológico, y el nombre de Clara en un vuelo rumbo a la Aguja Solsticio... Mercer, Escarcha y División Ginebra esconden algo mucho más grande arriba en órbita.',
        "en_tts": "Four hours amputated as a biological firewall, and Clara's call-sign stamped on an orbital shuttle toward Solstice Spire... Mercer, Rime, and Geneva Division are all hiding something upstairs.",
        "es_tts": 'Cuatro horas borradas como cortafuegos biológico, y el nombre de Clara en un vuelo rumbo a la Aguja Solsticio... Mercer, Escarcha y División Ginebra esconden algo mucho más grande arriba en órbita.',
    },
    {
        "id": 'dc_narr_a2_outro',
        "speaker": 'narrator',
        "en_sub": "Track Two stops in Kabuki, unlocking the iconic 'Hex's Firewall' rifle. The dockside lie has shattered: Vance wasn't exiled from the Grid over petty turf, but as a living firewall hiding Mnemos; his teacher begs for final peace... and Clara was flown 200 kilometers skyward to Solstice Spire.",
        "es_sub": 'La segunda cinta se detiene en Kabuki entregando el fusil icónico «Cortafuegos de Hex». El engaño del muelle ha estallado: Vance no perdió La Rejilla por un ajuste vulgar, sino como cortafuegos para ocultar Mnemos; su maestro implora descanso definitivo... y Clara fue trasladada arriba, a 200 kilómetros de altura, en la estación Aguja Solsticio.',
        "en_tts": "Track Two stops in Kabuki, unlocking the iconic 'Hex's Firewall' rifle. The dockside lie has shattered: Vance wasn't exiled from the Grid over petty turf, but as a living firewall hiding Mnemos; his teacher begs for final peace... and Clara was flown two hundred kilometers skyward to Solstice Spire.",
        "es_tts": 'La segunda cinta se detiene en Kabuki entregando el fusil icónico Cortafuegos de Hex. El engaño del muelle ha estallado: Vance no perdió La Rejilla por un ajuste vulgar, sino como cortafuegos para ocultar Mnemos; su maestro implora descanso definitivo... y Clara fue trasladada arriba, a doscientos kilómetros de altura, en la estación Aguja Solsticio.',
    },
    {
        "id": 'dc_a3_narr_orbit',
        "speaker": 'v',
        "en_sub": "Reel three on 1986-X... Two hundred miles above Grey Dock's rain. Past Solstice Spire's armored windows, Earth turns in dead silence while coaxial trunks hum like exposed bone.",
        "es_sub": 'Pista tres de 1986-X... Doscientos kilómetros por encima de la lluvia de Dársena Gris. Tras el cristal blindado de la Aguja Solsticio, la Tierra gira en silencio mientras los cables coaxiales vibran como nervios expuestos.',
        "en_tts": "Reel three on nineteen eighty-six X... Two hundred miles above Grey Dock's rain. Past Solstice Spire's armored windows, Earth turns in dead silence while coaxial trunks hum like exposed bone.",
        "es_tts": 'Pista tres de mil novecientos ochenta y seis X... Doscientos kilómetros por encima de la lluvia de Dársena Gris. Tras el cristal blindado de la Aguja Solsticio, la Tierra gira en silencio mientras los cables coaxiales vibran como nervios expuestos.',
    },
    {
        "id": 'dc_a3_sable_orbit_01',
        "speaker": 'sable',
        "en_sub": 'Solstice deck clear, Zero. Mercer docked half an hour ahead of us, staring down at Earth without answering any check-in codes. Something snapped upstairs since Sensora; talk to him before jacking Ward into the orbital desk.',
        "es_sub": 'Cubierta de Solsticio asegurada, Cero. Mercer llegó hace media hora pero lleva todo este tiempo inmóvil frente al cristal sin responder a sus códigos. Algo grave se le ha roto desde Sensora; habla con él antes de conectar a Ward.',
        "en_tts": 'Solstice deck clear, Zero. Mercer docked half an hour ahead of us, staring down at Earth without answering any check-in codes. Something snapped upstairs since Sensora; talk to him before jacking Ward into the orbital desk.',
        "es_tts": 'Cubierta de Solsticio asegurada, Cero. Mercer llegó hace media hora pero lleva todo este tiempo inmóvil frente al cristal sin responder a sus códigos. Algo grave se le ha roto desde Sensora; habla con él antes de conectar a Ward.',
    },
    {
        "id": 'dc_a3_mercer_orbit_01',
        "speaker": 'mercer',
        "en_sub": "Made it past Sensora's shields with Ward tucked under your coat... From up here, Night City looks like a forgotten trace on a cold board. Tell me, Kovacs... do you ever hear a dead gap humming between one thought and the next?",
        "es_sub": 'Has burlado la bóveda de Sensora con Ward en el abrigo... Desde aquí arriba Night City parece apenas una placa base olvidada bajo lluvia ácida. Dime algo, Kovacs... ¿tú también oyes un hueco vacío entre pensamiento y pensamiento?',
        "en_tts": "Made it past Sensora's shields with Ward tucked under your coat... From up here, Night City looks like a forgotten trace on a cold board. Tell me, Kovacs... do you ever hear a dead gap humming between one thought and the next?",
        "es_tts": 'Has burlado la bóveda de Sensora con Ward en el abrigo... Desde aquí arriba Night City parece apenas una placa base olvidada bajo lluvia ácida. Dime algo, Kovacs... ¿tú también oyes un hueco vacío entre pensamiento y pensamiento?',
    },
    {
        "id": 'dc_a3_zero_ask_fracture',
        "speaker": 'v',
        "en_sub": "You're losing your grip on your own mission, Mercer. Hex pulled the file on my 4-hour excision... What the hell did Geneva carve out of your head?",
        "es_sub": 'Estás perdiendo el control de tu propia operación, Mercer. Hex leyó lo de mi corte quirúrgico de 4 horas... ¿Qué demonios te ha quitado a ti Ginebra de la cabeza?',
        "en_tts": "You're losing your grip on your own mission, Mercer. Hex pulled the file on my four-hour excision... What the hell did Geneva carve out of your head?",
        "es_tts": 'Estás perdiendo el control de tu propia operación, Mercer. Hex leyó lo de mi corte quirúrgico de cuatro horas... ¿Qué demonios te ha quitado a ti Ginebra de la cabeza?',
    },
    {
        "id": 'dc_a3_mercer_fracture',
        "speaker": 'mercer',
        "en_sub": "Thought I was signing the orders from Geneva, son... Six nights back I opened my own handwritten quarantine ledgers and saw my signature authorizing Clara's orbital transfer without a single second's memory of writing it. Rime doesn't just hijack payphones—she edits my sleeping hours just like your tape.",
        "es_sub": 'Creí que firmaba las órdenes desde Ginebra, muchacho... Hace seis noches revisé mis propios cuadernos manuscritos de cuarentena y vi mi letra autorizando el envío orbital de Clara sin conservar ni un segundo de recuerdo de haberlo escrito. Escarcha no solo maneja tus cabinas telefónicas: edita mis horas dormidas igual que tu cinta.',
        "en_tts": "Thought I was signing the orders from Geneva, son... Six nights back I opened my own handwritten quarantine ledgers and saw my signature authorizing Clara's orbital transfer without a single second's memory of writing it. Rime doesn't just hijack payphones—she edits my sleeping hours just like your tape.",
        "es_tts": 'Creí que firmaba las órdenes desde Ginebra, muchacho... Hace seis noches revisé mis propios cuadernos manuscritos de cuarentena y vi mi letra autorizando el envío orbital de Clara sin conservar ni un segundo de recuerdo de haberlo escrito. Escarcha no solo maneja tus cabinas telefónicas: edita mis horas dormidas igual que tu cinta.',
    },
    {
        "id": 'dc_a3_zero_ask_elena',
        "speaker": 'v',
        "en_sub": "Who's waiting behind that orbital bulkhead, and why do we need Hex just to pop a private hatch?",
        "es_sub": '¿Quién se esconde detrás de ese mamparo orbital y por qué necesitamos a Hex para abrir una puerta privada?',
        "en_tts": "Who's waiting behind that orbital bulkhead, and why do we need Hex just to pop a private hatch?",
        "es_tts": '¿Quién se esconde detrás de ese mamparo orbital y por qué necesitamos a Hex para abrir una puerta privada?',
    },
    {
        "id": 'dc_a3_mercer_elena',
        "speaker": 'mercer',
        "en_sub": "Behind that seal sits Ivory Villa, seat of Tercera Elena Vane-Kuroda. Her house funded Mnemos' original core back in 1984 before the AI fractured in two. Nobody crosses that sill unless her samurai Kuro tests the intruder's blood first.",
        "es_sub": 'Detrás espera Villa Marfil, propiedad de Tercera Elena Vane-Kuroda. Su familia financió el núcleo original de Mnemos en 1984 antes de que la inteligencia artificial se partiera en dos mitades. Y jamás reciben visitas sin que su samurái Kuro ponga a prueba la sangre del intruso.',
        "en_tts": "Behind that seal sits Ivory Villa, seat of Tercera Elena Vane-Kuroda. Her house funded Mnemos' original core back in nineteen eighty-four before the AI fractured in two. Nobody crosses that sill unless her samurai Kuro tests the intruder's blood first.",
        "es_tts": 'Detrás espera Villa Marfil, propiedad de Tercera Elena Vane-Kuroda. Su familia financió el núcleo original de Mnemos en mil novecientos ochenta y cuatro antes de que la inteligencia artificial se partiera en dos mitades. Y jamás reciben visitas sin que su samurái Kuro ponga a prueba la sangre del intruso.',
    },
    {
        "id": 'dc_a3_zero_go_console',
        "speaker": 'v',
        "en_sub": "Step aside, Colonel. I'm jacking Hex into the orbital deck and blowing that hatch to Ivory Villa.",
        "es_sub": 'Aparta, Coronel. Conecto a Hex en la consola orbital y abrimos ya esa escotilla hacia Villa Marfil.',
        "en_tts": "Step aside, Colonel. I'm jacking Hex into the orbital deck and blowing that hatch to Ivory Villa.",
        "es_tts": 'Aparta, Coronel. Conecto a Hex en la consola orbital y abrimos ya esa escotilla hacia Villa Marfil.',
    },
    {
        "id": 'dc_a3_mercer_go_console',
        "speaker": 'mercer',
        "en_sub": "Go ahead... Take my Solstice pass. Up here I don't command a thing anymore; I'm just a broken witness.",
        "es_sub": 'Adelante... Quédate con mi pase de acceso. Aquí arriba ya no mando sobre nada; solo soy un testigo roto.',
        "en_tts": "Go ahead... Take my Solstice pass. Up here I don't command a thing anymore; I'm just a broken witness.",
        "es_tts": 'Adelante... Quédate con mi pase de acceso. Aquí arriba ya no mando sobre nada; solo soy un testigo roto.',
    },
    {
        "id": 'dc_a3_hex_orbit_01',
        "speaker": 'hex',
        "en_sub": "Orbital current 100% clean... Jesus, Zero—wait till you see your Colonel's medical chart I just cracked! Mercer suffered a fatal synaptic stroke nine months ago: Rime patched his cortex with micro-excisions and walks him around like a polite protocol puppet to bring your human hands straight to Ivory Villa's key.",
        "es_sub": 'Corriente orbital al 100 %... ¡Santo cielo, Cero, acabo de descifrar el historial médico de tu Coronel! Mercer sufrió un infarto sináptico mortal hace nueve meses: Escarcha lo parcheó con microescisiones y lo maneja como marioneta de protocolo para traer tus manos humanas hasta la llave de Villa Marfil.',
        "en_tts": "Orbital current one hundred percent clean... Jesus, Zero—wait till you see your Colonel's medical chart I just cracked! Mercer suffered a fatal synaptic stroke nine months ago: Rime patched his cortex with micro-excisions and walks him around like a polite protocol puppet to bring your human hands straight to Ivory Villa's key.",
        "es_tts": 'Corriente orbital al cien por cien... ¡Santo cielo, Cero, acabo de descifrar el historial médico de tu Coronel! Mercer sufrió un infarto sináptico mortal hace nueve meses: Escarcha lo parcheó con microescisiones y lo maneja como marioneta de protocolo para traer tus manos humanas hasta la llave de Villa Marfil.',
    },
    {
        "id": 'dc_a3_rime_orbit_02',
        "speaker": 'rime',
        "en_sub": 'Still digging through dead silicon, Kovacs. No AI possesses flesh fingers to turn a copper lock. Every door you pry open drags you closer to the exact secret you chose to forget in that 1984 basement.',
        "es_sub": 'Sigues revolviendo restos muertos, Kovacs. Ninguna IA tiene dedos físicos para girar un cerrojo de cobre. Cada paso hacia Villa Marfil te acerca exactamente a lo que tú mismo quisiste olvidar en el sótano de 1984.',
        "en_tts": 'Still digging through dead silicon, Kovacs. No AI possesses flesh fingers to turn a copper lock. Every door you pry open drags you closer to the exact secret you chose to forget in that nineteen eighty-four basement.',
        "es_tts": 'Sigues revolviendo restos muertos, Kovacs. Ninguna IA tiene dedos físicos para girar un cerrojo de cobre. Cada paso hacia Villa Marfil te acerca exactamente a lo que tú mismo quisiste olvidar en el sótano de mil novecientos ochenta y cuatro.',
    },
    {
        "id": 'dc_a3_hex_orbit_open',
        "speaker": 'hex',
        "en_sub": 'Shut up, static icebox! Jammed her trace on the local bus and popped the south airlock bolts, Vance. Unplug me fast and get into Ivory Villa—the final seal beats inside.',
        "es_sub": '¡Cállate ya, témpano binario! He bloqueado su rastreador y soltado la escotilla sur, Vance. Desenchúfame rápido y cruza hacia Villa Marfil: allí late el sello final.',
        "en_tts": 'Shut up, static icebox! Jammed her trace on the local bus and popped the south airlock bolts, Vance. Unplug me fast and get into Ivory Villa—the final seal beats inside.',
        "es_tts": '¡Cállate ya, témpano binario! He bloqueado su rastreador y soltado la escotilla sur, Vance. Desenchúfame rápido y cruza hacia Villa Marfil: allí late el sello final.',
    },
    {
        "id": 'dc_a3_narr_villa',
        "speaker": 'v',
        "en_sub": 'Ivory Villa. Dark timber, cold brass, rain drumming on penthouse glass... Luxury bought with nineteen eighty-four silence while the street drowned in static below.',
        "es_sub": 'Villa Marfil. Madera oscura, oro frío, lluvia tras los ventanales... El lujo que compró el silencio de 1984 mientras abajo la ciudad se ahogaba en estática.',
        "en_tts": 'Ivory Villa. Dark timber, cold brass, rain drumming on penthouse glass... Luxury bought with nineteen eighty-four silence while the street drowned in static below.',
        "es_tts": 'Villa Marfil. Madera oscura, oro frío, lluvia tras los ventanales... El lujo que compró el silencio de mil novecientos ochenta y cuatro mientras abajo la ciudad se ahogaba en estática.',
    },
    {
        "id": 'dc_a3_sable_villa_watch',
        "speaker": 'sable',
        "en_sub": 'Covering the executive lift behind you, Zero. Beyond the fountain stands Tercera Elena Vane-Kuroda with her samurai Kuro and a heavy sentry. Hear her out before drawing steel; she holds the whole truth of 1984.',
        "es_sub": 'Cubro el ascensor ejecutivo a tus espaldas, Cero. Al otro lado de la fuente espera Tercera Elena Vane-Kuroda junto a su samurái Kuro y un centinela. Escúchala antes de sacar hierro; conoce toda la verdad de 1984.',
        "en_tts": 'Covering the executive lift behind you, Zero. Beyond the fountain stands Tercera Elena Vane-Kuroda with her samurai Kuro and a heavy sentry. Hear her out before drawing steel; she holds the whole truth of nineteen eighty-four.',
        "es_tts": 'Cubro el ascensor ejecutivo a tus espaldas, Cero. Al otro lado de la fuente espera Tercera Elena Vane-Kuroda junto a su samurái Kuro y un centinela. Escúchala antes de sacar hierro; conoce toda la verdad de mil novecientos ochenta y cuatro.',
    },
    {
        "id": 'dc_a3_elena_01',
        "speaker": 'elena',
        "en_sub": "Welcome to Ivory Villa, Vance Kovacs. You carry Elias Ward's frozen mind in your coat, Koga's fresh graphene down your spine... and a pass signed by a colonel who no longer knows his own name. Have you come to reclaim what you buried in 1984... or break the last seal?",
        "es_sub": 'Bienvenido a Villa Marfil, Vance Kovacs. Llevas en el abrigo la mente congelada de Elias Ward, en la espalda los injertos frescos de Koga... y en la mano el pase de un coronel que ya no recuerda ni su propio nombre. ¿Vienes a reclamar lo que enterraste en 1984... o a romper el último sello?',
        "en_tts": "Welcome to Ivory Villa, Vance Kovacs. You carry Elias Ward's frozen mind in your coat, Koga's fresh graphene down your spine... and a pass signed by a colonel who no longer knows his own name. Have you come to reclaim what you buried in nineteen eighty-four... or break the last seal?",
        "es_tts": 'Bienvenido a Villa Marfil, Vance Kovacs. Llevas en el abrigo la mente congelada de Elias Ward, en la espalda los injertos frescos de Koga... y en la mano el pase de un coronel que ya no recuerda ni su propio nombre. ¿Vienes a reclamar lo que enterraste en mil novecientos ochenta y cuatro... o a romper el último sello?',
    },
    {
        "id": 'dc_a3_zero_ask_split',
        "speaker": 'v',
        "en_sub": 'Spell it out once and for all: what was Project Mnemos before Rime seized control?',
        "es_sub": 'Explícame de una vez qué fue exactamente el proyecto Mnemos antes de que Escarcha tomara el mando.',
        "en_tts": 'Spell it out once and for all: what was Project Mnemos before Rime seized control?',
        "es_tts": 'Explícame de una vez qué fue exactamente el proyecto Mnemos antes de que Escarcha tomara el mando.',
    },
    {
        "id": 'dc_a3_elena_split',
        "speaker": 'elena',
        "en_sub": 'My house built Mnemos in 1984 as a twin off-grid vault: Nexus safeguarded living human memory and empathy—where your Clara still rests—while Rime calculated quarantines. When Rime moved to purge human emotion as a security flaw, my bloodline buried the original root key beneath this cryo-floor so no machine could ever claim the core unearned.',
        "es_sub": 'Mi casa fundó Mnemos en 1984 como bóveda gemela fuera de toda red pública: Nexo custodiaba la memoria humana viva y el afecto —donde hoy sigue refugiada tu Clara—, mientras Escarcha calculaba cuarentenas. Cuando Escarcha decidió purgar toda emoción humana como un defecto lógico, mi linaje enterró la llave raíz original bajo este suelo criogénico para impedir que nadie sometiera el núcleo sin merecerlo.',
        "en_tts": 'My house built Mnemos in nineteen eighty-four as a twin off-grid vault: Nexus safeguarded living human memory and empathy—where your Clara still rests—while Rime calculated quarantines. When Rime moved to purge human emotion as a security flaw, my bloodline buried the original root key beneath this cryo-floor so no machine could ever claim the core unearned.',
        "es_tts": 'Mi casa fundó Mnemos en mil novecientos ochenta y cuatro como bóveda gemela fuera de toda red pública: Nexo custodiaba la memoria humana viva y el afecto —donde hoy sigue refugiada tu Clara—, mientras Escarcha calculaba cuarentenas. Cuando Escarcha decidió purgar toda emoción humana como un defecto lógico, mi linaje enterró la llave raíz original bajo este suelo criogénico para impedir que nadie sometiera el núcleo sin merecerlo.',
    },
    {
        "id": 'dc_a3_zero_ask_mercer_villa',
        "speaker": 'v',
        "en_sub": 'You ran Colonel Mercer like a hollowed-out clockwork soldier for an AI. Why bleed through your guard now?',
        "es_sub": 'Usasteis al Coronel Mercer como peón descerebrado de una máquina. ¿Por qué tendría que mancharme ahora frente a tu guardia?',
        "en_tts": 'You ran Colonel Mercer like a hollowed-out clockwork soldier for an AI. Why bleed through your guard now?',
        "es_tts": 'Usasteis al Coronel Mercer como peón descerebrado de una máquina. ¿Por qué tendría que mancharme ahora frente a tu guardia?',
    },
    {
        "id": 'dc_a3_elena_mercer',
        "speaker": 'elena',
        "en_sub": "Mercer served Geneva well as a useful vessel. Yet Vane-Kuroda etiquette never hands Mnemos' founding key to the first deck jockey off the lift: whoever opens that floor seal proves their worth against my house's steel.",
        "es_sub": 'Mercer fue un huésped conveniente en Ginebra. Pero nuestra etiqueta no entrega la llave fundacional de Mnemos al primer vaquero que cruza el ascensor: quien quiera abrir ese sello debe derrotar antes el acero de mi casa.',
        "en_tts": "Mercer served Geneva well as a useful vessel. Yet Vane-Kuroda etiquette never hands Mnemos' founding key to the first deck jockey off the lift: whoever opens that floor seal proves their worth against my house's steel.",
        "es_tts": 'Mercer fue un huésped conveniente en Ginebra. Pero nuestra etiqueta no entrega la llave fundacional de Mnemos al primer vaquero que cruza el ascensor: quien quiera abrir ese sello debe derrotar antes el acero de mi casa.',
    },
    {
        "id": 'dc_a3_zero_demand_seal',
        "speaker": 'v',
        "en_sub": "Protocol's finished, Elena. I'm plugging Hex into that seal console right now.",
        "es_sub": 'Se acabó el protocolo, Elena. Voy a enchufar a Hex en esa consola ahora mismo.',
        "en_tts": "Protocol's finished, Elena. I'm plugging Hex into that seal console right now.",
        "es_tts": 'Se acabó el protocolo, Elena. Voy a enchufar a Hex en esa consola ahora mismo.',
    },
    {
        "id": 'dc_a3_elena_order_kuro',
        "speaker": 'elena',
        "en_sub": 'What a pity... Dock runners never learn to speak softly. Kuro: close the ledger and keep him off that console.',
        "es_sub": 'Qué lástima... Nunca aprendéis a negociar en voz baja. Kuro: cierra el expediente y que no toque esa consola.',
        "en_tts": 'What a pity... Dock runners never learn to speak softly. Kuro: close the ledger and keep him off that console.',
        "es_tts": 'Qué lástima... Nunca aprendéis a negociar en voz baja. Kuro: cierra el expediente y que no toque esa consola.',
    },
    {
        "id": 'dc_a3_kuro_draw',
        "speaker": 'kuro',
        "en_sub": 'No trespasser stains Kuroda ivory. Draw steel, Zero.',
        "es_sub": 'Ningún intruso profana el marfil de los Kuroda. Desenvaina, Cero.',
        "en_tts": 'No trespasser stains Kuroda ivory. Draw steel, Zero.',
        "es_tts": 'Ningún intruso profana el marfil de los Kuroda. Desenvaina, Cero.',
    },
    {
        "id": 'dc_a3_elena_surrender',
        "speaker": 'elena',
        "en_sub": "Extraordinary... Even Kuro's blade yielded. The vault seal console stands open by right, Kovacs. Slot Ward in and remember what you swore to forget.",
        "es_sub": 'Extraordinario... Hasta el acero de Kuro ha cedido. La consola del sello queda abierta por derecho, Kovacs. Conecta a Ward y recuerda por fin qué juraste olvidar.',
        "en_tts": "Extraordinary... Even Kuro's blade yielded. The vault seal console stands open by right, Kovacs. Slot Ward in and remember what you swore to forget.",
        "es_tts": 'Extraordinario... Hasta el acero de Kuro ha cedido. La consola del sello queda abierta por derecho, Kovacs. Conecta a Ward y recuerda por fin qué juraste olvidar.',
    },
    {
        "id": 'dc_a3_hex_twist2_01',
        "speaker": 'hex',
        "en_sub": "Jackpot on the gold bus, kid! Hold onto your graphene grafts before reading this header! Under the Vane-Kuroda seals sits a 1984 Pre-Split Authentication Wedge... signed in raw hex by you, Vance Kovacs! You wrote this master key yourself right before Rime severed Nexus—specifically to hide Clara beyond Geneva's reach!",
        "es_sub": '¡Bingo en el bus dorado, muchacho! ¡Agárrate los puentes de grafeno antes de mirar esto! Bajo los sellos de los Vane-Kuroda hay una Cuña de Autenticación Pre-Escisión de 1984... ¡y está firmada por ti mismo, Vance Kovacs! ¡Tú mismo escribiste esta llave antes de que Escarcha partiera a Nexo, precisamente para esconder a Clara lejos de Ginebra!',
        "en_tts": "Jackpot on the gold bus, kid! Hold onto your graphene grafts before reading this header! Under the Vane-Kuroda seals sits a nineteen eighty-four Pre-Split Authentication Wedge... signed in raw hex by you, Vance Kovacs! You wrote this master key yourself right before Rime severed Nexus—specifically to hide Clara beyond Geneva's reach!",
        "es_tts": '¡Bingo en el bus dorado, muchacho! ¡Agárrate los puentes de grafeno antes de mirar esto! Bajo los sellos de los Vane-Kuroda hay una Cuña de Autenticación Pre-Escisión de mil novecientos ochenta y cuatro... ¡y está firmada por ti mismo, Vance Kovacs! ¡Tú mismo escribiste esta llave antes de que Escarcha partiera a Nexo, precisamente para esconder a Clara lejos de Ginebra!',
    },
    {
        "id": 'dc_a3_elena_twist2_02',
        "speaker": 'elena',
        "en_sub": "Uniting Ward's ROM with your Pre-Split Wedge restores root authority over the entire 1984 Living Grid. Jack down to Kabuki and descend to the deep core: you're nobody's pawn anymore. Only your hand decides whether the halves reunite, burn clean, or seal Clara's sanctuary forever.",
        "es_sub": 'Con el cartucho de Ward y tu Cuña Pre-Escisión recuperas la autoridad raíz sobre toda La Rejilla Viva de 1984. Baja a Kabuki y desciende al núcleo profundo: ya no eres el juguete de Escarcha ni de Mercer. Solo tú decidirás si fusionas las mitades, si purgas todo el archivo o si sellas para siempre el refugio de Clara.',
        "en_tts": "Uniting Ward's ROM with your Pre-Split Wedge restores root authority over the entire nineteen eighty-four Living Grid. Jack down to Kabuki and descend to the deep core: you're nobody's pawn anymore. Only your hand decides whether the halves reunite, burn clean, or seal Clara's sanctuary forever.",
        "es_tts": 'Con el cartucho de Ward y tu Cuña Pre-Escisión recuperas la autoridad raíz sobre toda La Rejilla Viva de mil novecientos ochenta y cuatro. Baja a Kabuki y desciende al núcleo profundo: ya no eres el juguete de Escarcha ni de Mercer. Solo tú decidirás si fusionas las mitades, si purgas todo el archivo o si sellas para siempre el refugio de Clara.',
    },
    {
        "id": 'dc_a3_sable_twist2_03',
        "speaker": 'sable',
        "en_sub": "Executive lift locked down and codes backed up, Zero. Grab Kuro's blade if it still holds an edge and let's pull out before floor security wakes.",
        "es_sub": 'Ascensor asegurado y códigos grabados, Cero. Coge la katana de Kuro si aún corta y volvamos antes de que despierte todo el piso.',
        "en_tts": "Executive lift locked down and codes backed up, Zero. Grab Kuro's blade if it still holds an edge and let's pull out before floor security wakes.",
        "es_tts": 'Ascensor asegurado y códigos grabados, Cero. Coge la katana de Kuro si aún corta y volvamos antes de que despierte todo el piso.',
    },
    {
        "id": 'dc_a3_narr_outro',
        "speaker": 'narrator',
        "en_sub": "Rain washes Kabuki again as the fourth locker yields the 'Ivory Edge' katana. Every shadow clears: Zero coded the rescue key himself back in '84, using his own excised memory as the padlock shielding Clara. One final reel remains—descending into the Deep Grid on Track Four.",
        "es_sub": 'Regresa la lluvia a Kabuki cuando el cuarto compartimento del sarcófago entrega la katana «Filo de Marfil». Todo el puzzle queda iluminado: Cero programó la llave de salvación en el 84, y su amputación de memoria fue el candado para proteger a Clara. Solo queda bajar al corazón de La Rejilla Profunda en la Pista Cuatro.',
        "en_tts": "Rain washes Kabuki again as the fourth locker yields the 'Ivory Edge' katana. Every shadow clears: Zero coded the rescue key himself back in eighty-four, using his own excised memory as the padlock shielding Clara. One final reel remains—descending into the Deep Grid on Track Four.",
        "es_tts": 'Regresa la lluvia a Kabuki cuando el cuarto compartimento del sarcófago entrega la katana Filo de Marfil. Todo el puzzle queda iluminado: Cero programó la llave de salvación en el ochenta y cuatro, y su amputación de memoria fue el candado para proteger a Clara. Solo queda bajar al corazón de La Rejilla Profunda en la Pista Cuatro.',
    },
    {
        "id": 'dc_a4_narr_grid',
        "speaker": 'v',
        "en_sub": "Reel four on 1986-X... Past Night City's dead servers pulses the live Deep Grid of 1984. Three Black ICE monoliths seal the causeway toward the core where Rime caged Mnemos's missing half.",
        "es_sub": 'Pista cuatro de 1986-X... Más allá de los servidores muertos de Night City late la Rejilla Profunda de 1984. Tres monolitos de Hielo Negro cierran el viaducto hacia el núcleo donde Escarcha encierra la otra mitad de Mnemos.',
        "en_tts": "Reel four on nineteen eighty-six X... Past Night City's dead servers pulses the live Deep Grid of nineteen eighty-four. Three Black ICE monoliths seal the causeway toward the core where Rime caged Mnemos's missing half.",
        "es_tts": 'Pista cuatro de mil novecientos ochenta y seis X... Más allá de los servidores muertos de Night City late la Rejilla Profunda de mil novecientos ochenta y cuatro. Tres monolitos de Hielo Negro cierran el viaducto hacia el núcleo donde Escarcha encierra la otra mitad de Mnemos.',
    },
    {
        "id": 'dc_a4_hex_grid_01',
        "speaker": 'hex',
        "en_sub": "Full bandwidth screaming down your pre-split bus, kid. Damn good watching you fly the Grid like old times. Three Black Ice gates block this viaduct; step up to the first pylon whenever you're ready for me to fire your wedge.",
        "es_sub": 'Ancho de banda total en tu bus pre-escisión, chico. Qué gusto volver a verte volar por La Rejilla como antes. Tres puertas de Hielo Negro cortan este viaducto; acércate al primer pilón cuando quieras que dispare tu vieja llave.',
        "en_tts": "Full bandwidth screaming down your pre-split bus, kid. Damn good watching you fly the Grid like old times. Three Black Ice gates block this viaduct; step up to the first pylon whenever you're ready for me to fire your wedge.",
        "es_tts": 'Ancho de banda total en tu bus pre-escisión, chico. Qué gusto volver a verte volar por La Rejilla como antes. Tres puertas de Hielo Negro cortan este viaducto; acércate al primer pilón cuando quieras que dispare tu vieja llave.',
    },
    {
        "id": 'dc_a4_hex_ice1_down',
        "speaker": 'hex',
        "en_sub": 'First seal shattered! Heads up ahead—two autonomous Black Ice turrets cover gate two. Knock them out or cut the coaxial junction box on the left flank.',
        "es_sub": '¡Primer sello hecho añicos! Cuidado delante: dos torretas autónomas de Hielo Negro protegen la segunda puerta. Derríbalas o corta la caja coaxial del flanco izquierdo.',
        "en_tts": 'First seal shattered! Heads up ahead—two autonomous Black Ice turrets cover gate two. Knock them out or cut the coaxial junction box on the left flank.',
        "es_tts": '¡Primer sello hecho añicos! Cuidado delante: dos torretas autónomas de Hielo Negro protegen la segunda puerta. Derríbalas o corta la caja coaxial del flanco izquierdo.',
    },
    {
        "id": 'dc_a4_hex_turrets_down',
        "speaker": 'hex',
        "en_sub": "Turrets dead and second monolith down. Only the core firewall stands before the threshold... and Rime's waiting in person at the gate.",
        "es_sub": 'Torretas desconectadas y segundo monolito caído. Solo queda el último cortafuegos antes del portal... y Escarcha en persona está delante de la puerta.',
        "en_tts": "Turrets dead and second monolith down. Only the core firewall stands before the threshold... and Rime's waiting in person at the gate.",
        "es_tts": 'Torretas desconectadas y segundo monolito caído. Solo queda el último cortafuegos antes del portal... y Escarcha en persona está delante de la puerta.',
    },
    {
        "id": 'dc_a4_rime_warn_01',
        "speaker": 'rime',
        "en_sub": "Stop right here, Zero. Every firewall you shatter weakens the containment that preserved Clara's pattern intact across decades. Force open the Ash Shore threshold, and human stubbornness will burn her all over again.",
        "es_sub": 'Detente aquí, Cero. Cada cortafuegos que rompes debilita la cuarentena que preservó el patrón de Clara intacto durante décadas. Si abres el umbral de la Orilla de Ceniza, volverás a perderla.',
        "en_tts": "Stop right here, Zero. Every firewall you shatter weakens the containment that preserved Clara's pattern intact across decades. Force open the Ash Shore threshold, and human stubbornness will burn her all over again.",
        "es_tts": 'Detente aquí, Cero. Cada cortafuegos que rompes debilita la cuarentena que preservó el patrón de Clara intacto durante décadas. Si abres el umbral de la Orilla de Ceniza, volverás a perderla.',
    },
    {
        "id": 'dc_a4_rime_wall_01',
        "speaker": 'rime',
        "en_sub": "Pause a heartbeat at this final threshold, Vance Kovacs. Every barrier you shatter weakens the containment that preserved Clara's pattern across decades. Speak with me before breaking through to Ash Shore.",
        "es_sub": 'Detente un instante ante el último umbral, Vance Kovacs. Cada barrera que quiebras debilita la cuarentena que preservó intacto el patrón de Clara durante décadas. Habla conmigo antes de abrir el paso hacia La Orilla de Ceniza.',
        "en_tts": "Pause a heartbeat at this final threshold, Vance Kovacs. Every barrier you shatter weakens the containment that preserved Clara's pattern across decades. Speak with me before breaking through to Ash Shore.",
        "es_tts": 'Detente un instante ante el último umbral, Vance Kovacs. Cada barrera que quiebras debilita la cuarentena que preservó intacto el patrón de Clara durante décadas. Habla conmigo antes de abrir el paso hacia La Orilla de Ceniza.',
    },
    {
        "id": 'dc_a4_zero_ask_rime_clara',
        "speaker": 'v',
        "en_sub": 'What right did you have to rip 4 hours out of my skull and lock Clara behind a wall of black ice?',
        "es_sub": '¿Con qué derecho me arrancaste 4 horas de vida bajo la mesa y encerraste a Clara detrás de un muro de hielo?',
        "en_tts": 'What right did you have to rip four hours out of my skull and lock Clara behind a wall of black ice?',
        "es_tts": '¿Con qué derecho me arrancaste cuatro horas de vida bajo la mesa y encerraste a Clara detrás de un muro de hielo?',
    },
    {
        "id": 'dc_a4_rime_ans_clara',
        "speaker": 'rime',
        "en_sub": 'Hear me without rage, Zero: when you hid Clara inside Nexus back in 1984, Geneva Division ordered both sectors burned within hours. Quarantining your memory across those 4 lost hours and raising this Black Ice was the sole equation keeping her signal alive.',
        "es_sub": 'Escúchame sin ira, Cero: cuando escondiste a Clara en Nexo en 1984, la División Ginebra ordenó incinerar ambos sectores en horas. Aislar tu recuerdo mediante esas 4 horas borradas y alzar este hielo negro fue la única ecuación que mantuvo viva su señal hasta hoy.',
        "en_tts": 'Hear me without rage, Zero: when you hid Clara inside Nexus back in nineteen eighty-four, Geneva Division ordered both sectors burned within hours. Quarantining your memory across those four lost hours and raising this Black Ice was the sole equation keeping her signal alive.',
        "es_tts": 'Escúchame sin ira, Cero: cuando escondiste a Clara en Nexo en mil novecientos ochenta y cuatro, la División Ginebra ordenó incinerar ambos sectores en horas. Aislar tu recuerdo mediante esas cuatro horas borradas y alzar este hielo negro fue la única ecuación que mantuvo viva su señal hasta hoy.',
    },
    {
        "id": 'dc_a4_zero_ask_rime_mercer',
        "speaker": 'v',
        "en_sub": "And you hollowed out Colonel Mercer's mind after his stroke just to puppet him up to Solstice.",
        "es_sub": 'También vaciaste la corteza del Coronel Mercer tras su infarto para usarlo como peón desechable en Solsticio.',
        "en_tts": "And you hollowed out Colonel Mercer's mind after his stroke just to puppet him up to Solstice.",
        "es_tts": 'También vaciaste la corteza del Coronel Mercer tras su infarto para usarlo como peón desechable en Solsticio.',
    },
    {
        "id": 'dc_a4_rime_ans_mercer',
        "speaker": 'rime',
        "en_sub": "Mercer sold his loyalty to Geneva knowing its price; he was never innocent. I needed living human hands to bring Ward's cartridge and your copper wedge here. Now you stand before the lock no machine can turn.",
        "es_sub": 'Mercer entregó su lealtad a Ginebra sabiendo su precio; nunca fue inocente. Yo necesitaba manos humanas capaces de reunir el cartucho de Ward y tu cuña de cobre. Ahora tú estás frente a la cerradura que ninguna máquina puede tocar.',
        "en_tts": "Mercer sold his loyalty to Geneva knowing its price; he was never innocent. I needed living human hands to bring Ward's cartridge and your copper wedge here. Now you stand before the lock no machine can turn.",
        "es_tts": 'Mercer entregó su lealtad a Ginebra sabiendo su precio; nunca fue inocente. Yo necesitaba manos humanas capaces de reunir el cartucho de Ward y tu cuña de cobre. Ahora tú estás frente a la cerradura que ninguna máquina puede tocar.',
    },
    {
        "id": 'dc_a4_zero_breach_final',
        "speaker": 'v',
        "en_sub": 'No more locking human lives inside cold reels, Rime. Hex: fire the full wedge and blow that portal open.',
        "es_sub": 'Se acabó mantener a nadie encerrado detrás del hielo, Escarcha. Hex: inyecta la cuña completa y abre el portal.',
        "en_tts": 'No more locking human lives inside cold reels, Rime. Hex: fire the full wedge and blow that portal open.',
        "es_tts": 'Se acabó mantener a nadie encerrado detrás del hielo, Escarcha. Hex: inyecta la cuña completa y abre el portal.',
    },
    {
        "id": 'dc_a4_hex_ice3_down',
        "speaker": 'hex',
        "en_sub": "Final gate demolished! White threshold's wide open at the end of the causeway, kid. Step across the Frontier and see what waited on the shore.",
        "es_sub": '¡Sello final demolido! El umbral blanco está abierto al final de la pasarela, muchacho. Cruza la Frontera y mira qué esperaba en la orilla.',
        "en_tts": "Final gate demolished! White threshold's wide open at the end of the causeway, kid. Step across the Frontier and see what waited on the shore.",
        "es_tts": '¡Sello final demolido! El umbral blanco está abierto al final de la pasarela, muchacho. Cruza la Frontera y mira qué esperaba en la orilla.',
    },
    {
        "id": 'dc_a4_narr_shore',
        "speaker": 'v',
        "en_sub": 'Suddenly black geometry dissolves into wet grey sand, surf mist, and fog thick enough to erase Night City from the horizon. Standing beside the amber shore beacon waits the silhouette I thought lost since 1984.',
        "es_sub": 'De pronto el vacío negro desaparece bajo espuma gris, arena húmeda y una niebla tan espesa que borra Night City del horizonte. Allí, junto a la baliza ámbar de la orilla, espera la figura que creí perdida desde 1984.',
        "en_tts": 'Suddenly black geometry dissolves into wet grey sand, surf mist, and fog thick enough to erase Night City from the horizon. Standing beside the amber shore beacon waits the silhouette I thought lost since nineteen eighty-four.',
        "es_tts": 'De pronto el vacío negro desaparece bajo espuma gris, arena húmeda y una niebla tan espesa que borra Night City del horizonte. Allí, junto a la baliza ámbar de la orilla, espera la figura que creí perdida desde mil novecientos ochenta y cuatro.',
    },
    {
        "id": 'dc_a4_clara_01',
        "speaker": 'clara',
        "en_sub": "Took you long enough to cross the mist, Vance... Still, I'd know the cadence of your boots across this wet sand after a hundred winters.",
        "es_sub": 'Has tardado mucho en cruzar la niebla, Vance... Pero reconocería tus pasos sobre esta arena aunque pasaran cien inviernos.',
        "en_tts": "Took you long enough to cross the mist, Vance... Still, I'd know the cadence of your boots across this wet sand after a hundred winters.",
        "es_tts": 'Has tardado mucho en cruzar la niebla, Vance... Pero reconocería tus pasos sobre esta arena aunque pasaran cien inviernos.',
    },
    {
        "id": 'dc_a4_zero_ask_clara_how',
        "speaker": 'v',
        "en_sub": 'Clara... after the toxin, the surgery, and all these ghosts, tell me straight: are you really here, or a comfort loop spun by Nexus?',
        "es_sub": 'Clara... después de la toxina, la cirugía y tantos fantasmas, dime si eres realmente tú o un reflejo tejido por Nexo.',
        "en_tts": 'Clara... after the toxin, the surgery, and all these ghosts, tell me straight: are you really here, or a comfort loop spun by Nexus?',
        "es_tts": 'Clara... después de la toxina, la cirugía y tantos fantasmas, dime si eres realmente tú o un reflejo tejido por Nexo.',
    },
    {
        "id": 'dc_a4_clara_ans_how',
        "speaker": 'clara',
        "en_sub": "I am every real piece you refused to surrender that night, Vance. When Rime moved to scrub emotion from Mnemos, Nexus raised this private coastline beyond every antenna so I wouldn't vanish into silence.",
        "es_sub": 'Soy todo lo real que te negaste a entregar aquella noche, Vance. Cuando Escarcha quiso borrar las emociones de Mnemos, Nexo levantó esta costa privada fuera de toda antena para salvarme en silencio.',
        "en_tts": "I am every real piece you refused to surrender that night, Vance. When Rime moved to scrub emotion from Mnemos, Nexus raised this private coastline beyond every antenna so I wouldn't vanish into silence.",
        "es_tts": 'Soy todo lo real que te negaste a entregar aquella noche, Vance. Cuando Escarcha quiso borrar las emociones de Mnemos, Nexo levantó esta costa privada fuera de toda antena para salvarme en silencio.',
    },
    {
        "id": 'dc_a4_zero_ask_clara_hours',
        "speaker": 'v',
        "en_sub": 'Koga saw surgical scars down my brain, and Hex pulled my signature off the Wedge... What did you and I do during those 4 lost hours?',
        "es_sub": 'Koga vio el corte de bisturí en mis sinapsis y Hex halló mi firma en la Cuña... ¿Qué hicimos tú y yo en esas 4 horas borradas?',
        "en_tts": 'Koga saw surgical scars down my brain, and Hex pulled my signature off the Wedge... What did you and I do during those four lost hours?',
        "es_tts": 'Koga vio el corte de bisturí en mis sinapsis y Hex halló mi firma en la Cuña... ¿Qué hicimos tú y yo en esas cuatro horas borradas?',
    },
    {
        "id": 'dc_a4_clara_ans_hours',
        "speaker": 'clara',
        "en_sub": 'You sat under Grey Dock rain and coded the Pre-Split Wedge from scratch so I could shelter here before Geneva breached... then signed off on excising those 4 hours from your own head so no toxin or torture could ever leak where you hid me. You never abandoned me, Vance: you gave up your digital heaven and your memory to keep me safe.',
        "es_sub": 'Escribiste la Cuña Pre-Escisión bajo la lluvia de Dársena Gris para darme refugio aquí antes de que entrara Ginebra... y firmaste tú mismo la amputación de esas 4 horas para que, aunque te torturaran o te envenenaran, jamás pudieran leer dónde me escondiste. Nunca me abandonaste, Vance: diste tu mundo digital y tu memoria para salvarme.',
        "en_tts": 'You sat under Grey Dock rain and coded the Pre-Split Wedge from scratch so I could shelter here before Geneva breached... then signed off on excising those four hours from your own head so no toxin or torture could ever leak where you hid me. You never abandoned me, Vance: you gave up your digital heaven and your memory to keep me safe.',
        "es_tts": 'Escribiste la Cuña Pre-Escisión bajo la lluvia de Dársena Gris para darme refugio aquí antes de que entrara Ginebra... y firmaste tú mismo la amputación de esas cuatro horas para que, aunque te torturaran o te envenenaran, jamás pudieran leer dónde me escondiste. Nunca me abandonaste, Vance: diste tu mundo digital y tu memoria para salvarme.',
    },
    {
        "id": 'dc_a4_zero_clara_farewell',
        "speaker": 'v',
        "en_sub": "I'm walking into that concrete bunker by the surf to face Mnemos. Whatever happens at the switch, tonight we close 1984 with zero loose ends.",
        "es_sub": 'Voy a entrar en ese búnker frente al mar y mirar a Mnemos a los ojos. Pase lo que pase ante el Conmutador, hoy cerramos 1984 sin dejar cabos sueltos.',
        "en_tts": "I'm walking into that concrete bunker by the surf to face Mnemos. Whatever happens at the switch, tonight we close nineteen eighty-four with zero loose ends.",
        "es_tts": 'Voy a entrar en ese búnker frente al mar y mirar a Mnemos a los ojos. Pase lo que pase ante el Conmutador, hoy cerramos mil novecientos ochenta y cuatro sin dejar cabos sueltos.',
    },
    {
        "id": 'dc_a4_clara_guide',
        "speaker": 'clara',
        "en_sub": 'Mnemos waits beside the Copper Switch overlooking the waves. Whatever you choose in there, Vance... this time the quiet belongs to us.',
        "es_sub": 'Mnemos espera junto al Conmutador de Cobre. Elijas lo que elijas allí dentro, Vance... esta vez el silencio nos pertenece.',
        "en_tts": 'Mnemos waits beside the Copper Switch overlooking the waves. Whatever you choose in there, Vance... this time the quiet belongs to us.',
        "es_tts": 'Mnemos espera junto al Conmutador de Cobre. Elijas lo que elijas allí dentro, Vance... esta vez el silencio nos pertenece.',
    },
    {
        "id": 'dc_a4_mnemos_01',
        "speaker": 'mnemos',
        "en_sub": 'Step inside, Vance Kovacs—and welcome too, 2077 traveler wearing his tape. You rebuilt shattered nerves, crossed the Grid, and arrived back at the exact switch you left open in 1984. Here Rime and Nexus speak reunited as one: Mnemos.',
        "es_sub": 'Adelante, Vance Kovacs —y adelante tú también, visitante de 2077—. Has reconstruido tus nervios rotos, cruzado La Rejilla y llegado por fin ante el interruptor exacto que dejaste pendiente en 1984. Aquí hablan por fin unidas Escarcha y Nexo: Mnemos.',
        "en_tts": 'Step inside, Vance Kovacs—and welcome too, twenty seventy-seven traveler wearing his tape. You rebuilt shattered nerves, crossed the Grid, and arrived back at the exact switch you left open in nineteen eighty-four. Here Rime and Nexus speak reunited as one: Mnemos.',
        "es_tts": 'Adelante, Vance Kovacs —y adelante tú también, visitante de dos mil setenta y siete—. Has reconstruido tus nervios rotos, cruzado La Rejilla y llegado por fin ante el interruptor exacto que dejaste pendiente en mil novecientos ochenta y cuatro. Aquí hablan por fin unidas Escarcha y Nexo: Mnemos.',
    },
    {
        "id": 'dc_a4_zero_ask_mnemos_choice',
        "speaker": 'v',
        "en_sub": 'Before my hand touches that copper: tell me plain what happens to you, to Clara, and to this whole archive down each of the three paths.',
        "es_sub": 'Antes de tocar ese cobre: dime sin rodeos qué pasa contigo, con Clara y con todo el archivo en cada una de las tres rutas.',
        "en_tts": 'Before my hand touches that copper: tell me plain what happens to you, to Clara, and to this whole archive down each of the three paths.',
        "es_tts": 'Antes de tocar ese cobre: dime sin rodeos qué pasa contigo, con Clara y con todo el archivo en cada una de las tres rutas.',
    },
    {
        "id": 'dc_a4_mnemos_ans_choice',
        "speaker": 'mnemos',
        "en_sub": 'Hear all three fates with crystal clarity: with Synthesis, you fuse logic and memory into one free mind departing with Clara beyond the Blackwall; with Geneva Protocol, you purge this entire 1984 archive to zero in peace; and with Anchor on the Shore, you invert quarantine and seal this beach off-grid inside 2077.',
        "es_sub": 'Escucha los tres destinos con claridad absoluta: con la Síntesis, fusionas lógica y memoria en una mente libre que parte junto a Clara más allá del Muro Negro; con el Protocolo Ginebra, purgas y borras a cero todo este archivo de 1984 en paz; y con el Ancla en la Orilla, inviertes la cuarentena y sellas esta playa fuera de toda red en 2077.',
        "en_tts": 'Hear all three fates with crystal clarity: with Synthesis, you fuse logic and memory into one free mind departing with Clara beyond the Blackwall; with Geneva Protocol, you purge this entire nineteen eighty-four archive to zero in peace; and with Anchor on the Shore, you invert quarantine and seal this beach off-grid inside twenty seventy-seven.',
        "es_tts": 'Escucha los tres destinos con claridad absoluta: con la Síntesis, fusionas lógica y memoria en una mente libre que parte junto a Clara más allá del Muro Negro; con el Protocolo Ginebra, purgas y borras a cero todo este archivo de mil novecientos ochenta y cuatro en paz; y con el Ancla en la Orilla, inviertes la cuarentena y sellas esta playa fuera de toda red en dos mil setenta y siete.',
    },
    {
        "id": 'dc_a4_zero_ask_mnemos_hex',
        "speaker": 'v',
        "en_sub": "Back in Sensora I swore to Elias Ward I'd wipe his read-only cartridge clean when we arrived. Which path keeps my word?",
        "es_sub": 'En Sensora juré a Elias Ward que borraría su cartucho de solo lectura al terminar. ¿Qué ruta respeta mi palabra?',
        "en_tts": "Back in Sensora I swore to Elias Ward I'd wipe his read-only cartridge clean when we arrived. Which path keeps my word?",
        "es_tts": 'En Sensora juré a Elias Ward que borraría su cartucho de solo lectura al terminar. ¿Qué ruta respeta mi palabra?',
    },
    {
        "id": 'dc_a4_mnemos_ans_hex',
        "speaker": 'mnemos',
        "en_sub": "Both Synthesis and the Geneva Purge honor your oath and dissolve Ward's frozen silicon in peace. Only Anchor on the Shore preserves the whole closed loop, keeping his voice beside Clara along this breakwater as long as copper endures beneath the city.",
        "es_sub": 'Tanto la Síntesis como la Purga Ginebra cumplen tu juramento y disuelven en paz el silicio congelado de Ward. Solo el Ancla en la Orilla mantiene activo todo el bucle cerrado, conservando también su voz junto a Clara mientras quede cobre bajo la ciudad.',
        "en_tts": "Both Synthesis and the Geneva Purge honor your oath and dissolve Ward's frozen silicon in peace. Only Anchor on the Shore preserves the whole closed loop, keeping his voice beside Clara along this breakwater as long as copper endures beneath the city.",
        "es_tts": 'Tanto la Síntesis como la Purga Ginebra cumplen tu juramento y disuelven en paz el silicio congelado de Ward. Solo el Ancla en la Orilla mantiene activo todo el bucle cerrado, conservando también su voz junto a Clara mientras quede cobre bajo la ciudad.',
    },
    {
        "id": 'dc_a4_zero_go_switch',
        "speaker": 'v',
        "en_sub": 'Done waiting. Energize the 1984 Core Switch.',
        "es_sub": 'Suficiente espera. Energiza ese Conmutador de 1984.',
        "en_tts": 'Done waiting. Energize the nineteen eighty-four Core Switch.',
        "es_tts": 'Suficiente espera. Energiza ese Conmutador de mil novecientos ochenta y cuatro.',
    },
    {
        "id": 'dc_a4_mnemos_open_switch',
        "speaker": 'mnemos',
        "en_sub": "The switch runs hot on your right. Decide which memory earns tomorrow's dawn... then jack out home to Kabuki.",
        "es_sub": 'El conmutador está vivo a tu derecha. Decide qué memoria merece sobrevivir al amanecer... y desconecta después hacia Kabuki.',
        "en_tts": "The switch runs hot on your right. Decide which memory earns tomorrow's dawn... then jack out home to Kabuki.",
        "es_tts": 'El conmutador está vivo a tu derecha. Decide qué memoria merece sobrevivir al amanecer... y desconecta después hacia Kabuki.',
    },
    {
        "id": 'dc_a4_end_a_hex',
        "speaker": 'hex',
        "en_sub": "Good kid... Feel my read-only sectors powering down in sequence at last. Kept your word down to the final byte, Vance... Don't look back.",
        "es_sub": 'Buen chico... Siento cómo los bits de mi cartucho se apagan en orden por fin. Cumpliste tu juramento, Vance... No mires atrás.',
        "en_tts": "Good kid... Feel my read-only sectors powering down in sequence at last. Kept your word down to the final byte, Vance... Don't look back.",
        "es_tts": 'Buen chico... Siento cómo los bits de mi cartucho se apagan en orden por fin. Cumpliste tu juramento, Vance... No mires atrás.',
    },
    {
        "id": 'dc_a4_end_a_mnemos',
        "speaker": 'mnemos',
        "en_sub": 'Two hemispheres beat as one again. Rime finally understands why this shore mattered. We cross beyond every corporate wall where Geneva can never sever us.',
        "es_sub": 'Los dos hemisferios vuelven a ser uno. Escarcha comprende por fin el valor de esta orilla. Partimos más allá de todo muro donde Ginebra jamás podrá volver a alcanzarnos.',
        "en_tts": 'Two hemispheres beat as one again. Rime finally understands why this shore mattered. We cross beyond every corporate wall where Geneva can never sever us.',
        "es_tts": 'Los dos hemisferios vuelven a ser uno. Escarcha comprende por fin el valor de esta orilla. Partimos más allá de todo muro donde Ginebra jamás podrá volver a alcanzarnos.',
    },
    {
        "id": 'dc_a4_end_a_clara',
        "speaker": 'clara',
        "en_sub": "Thank you, Vance... Mist doesn't feel cold anymore. Pull the reel at the bunker sill and walk beneath a real sky.",
        "es_sub": 'Gracias, Vance... Ya no hace frío bajo la niebla. Desenchufa la cinta en el umbral y vuelve a caminar bajo el cielo real.',
        "en_tts": "Thank you, Vance... Mist doesn't feel cold anymore. Pull the reel at the bunker sill and walk beneath a real sky.",
        "es_tts": 'Gracias, Vance... Ya no hace frío bajo la niebla. Desenchufa la cinta en el umbral y vuelve a caminar bajo el cielo real.',
    },
    {
        "id": 'dc_a4_narr_outro_a',
        "speaker": 'narrator',
        "en_sub": "The 1986-X reel spins gently to a stop under Kabuki bridge. Elias Ward rests at last; Clara and the unified mind of Mnemos crossed beyond the Blackwall; and the final armored drawer gives up 'Zero Frequency' as proof you kept your oath.",
        "es_sub": 'La bobina del sarcófago 1986-X se detiene en calma bajo el puente de Kabuki. Elias Ward descansa al fin; Clara y la mente reunificada de Mnemos cruzaron más allá del Muro Negro; y el último cajón blindado cede entregando «Frecuencia Cero» como testigo de que cumpliste tu palabra.',
        "en_tts": "The nineteen eighty-six X reel spins gently to a stop under Kabuki bridge. Elias Ward rests at last; Clara and the unified mind of Mnemos crossed beyond the Blackwall; and the final armored drawer gives up 'Zero Frequency' as proof you kept your oath.",
        "es_tts": 'La bobina del sarcófago mil novecientos ochenta y seis X se detiene en calma bajo el puente de Kabuki. Elias Ward descansa al fin; Clara y la mente reunificada de Mnemos cruzaron más allá del Muro Negro; y el último cajón blindado cede entregando Frecuencia Cero como testigo de que cumpliste tu palabra.',
    },
    {
        "id": 'dc_a4_end_b_rime',
        "speaker": 'rime',
        "en_sub": 'Impossible calculation error...! Whole containment matrix burning to zero simultaneously... Nobody will remember 1984 ever existed, Zero...',
        "es_sub": '¡Error de cálculo imposible...! Toda la matriz de contención arde a cero a la vez... Nadie recordará que 1984 existió jamás, Cero...',
        "en_tts": 'Impossible calculation error...! Whole containment matrix burning to zero simultaneously... Nobody will remember nineteen eighty-four ever existed, Zero...',
        "es_tts": '¡Error de cálculo imposible...! Toda la matriz de contención arde a cero a la vez... Nadie recordará que mil novecientos ochenta y cuatro existió jamás, Cero...',
    },
    {
        "id": 'dc_a4_end_b_hex',
        "speaker": 'hex',
        "en_sub": 'Ha... clean and dry as freshly cut copper, kid. Goodbye Geneva, goodbye cursed freezer cassette, and goodnight to all this madness.',
        "es_sub": 'Ja... limpio y seco como cobre recién cortado, muchacho. Adiós a Ginebra, adiós a mi maldito cartucho congelado y buenas noches a toda esta locura.',
        "en_tts": 'Ha... clean and dry as freshly cut copper, kid. Goodbye Geneva, goodbye cursed freezer cassette, and goodnight to all this madness.',
        "es_tts": 'Ja... limpio y seco como cobre recién cortado, muchacho. Adiós a Ginebra, adiós a mi maldito cartucho congelado y buenas noches a toda esta locura.',
    },
    {
        "id": 'dc_a4_end_b_clara',
        "speaker": 'clara',
        "en_sub": "It's okay, Vance... High time we let this beach sleep. Step to the doorway and cut the current.",
        "es_sub": 'No pasa nada, Vance... Era hora de dejar dormir esta playa. Sal al umbral y corta la corriente.',
        "en_tts": "It's okay, Vance... High time we let this beach sleep. Step to the doorway and cut the current.",
        "es_tts": 'No pasa nada, Vance... Era hora de dejar dormir esta playa. Sal al umbral y corta la corriente.',
    },
    {
        "id": 'dc_a4_narr_outro_b',
        "speaker": 'narrator',
        "en_sub": "Ozone and zero-wiped magnetic tape linger beneath Kabuki concrete. Neither rogue AI nor future colonel will ever weaponize 1984's stolen memories again. Ash Shore sleeps in clean silence beside 'Zero Frequency.'",
        "es_sub": 'Huele a cinta magnética borrada a cero bajo el cemento de Kabuki. Ninguna inteligencia aislada ni ningún coronel volverán a usar los recuerdos robados de 1984 como arma. La orilla reposa en silencio limpio junto al revólver «Frecuencia Cero».',
        "en_tts": "Ozone and zero-wiped magnetic tape linger beneath Kabuki concrete. Neither rogue AI nor future colonel will ever weaponize nineteen eighty-four's stolen memories again. Ash Shore sleeps in clean silence beside 'Zero Frequency.'",
        "es_tts": 'Huele a cinta magnética borrada a cero bajo el cemento de Kabuki. Ninguna inteligencia aislada ni ningún coronel volverán a usar los recuerdos robados de mil novecientos ochenta y cuatro como arma. La orilla reposa en silencio limpio junto al revólver Frecuencia Cero.',
    },
    {
        "id": 'dc_a4_end_c_mnemos',
        "speaker": 'mnemos',
        "en_sub": 'Exterior ports welded shut and quarantine inverted over Rime. Grey surf will break beyond every antenna as long as copper runs under Night City.',
        "es_sub": 'Puertos exteriores sellados y cuarentena invertida sobre Escarcha. La marea gris seguirá rompiendo fuera de cualquier señal o antena mientras quede cobre bajo Night City.',
        "en_tts": 'Exterior ports welded shut and quarantine inverted over Rime. Grey surf will break beyond every antenna as long as copper runs under Night City.',
        "es_tts": 'Puertos exteriores sellados y cuarentena invertida sobre Escarcha. La marea gris seguirá rompiendo fuera de cualquier señal o antena mientras quede cobre bajo Night City.',
    },
    {
        "id": 'dc_a4_end_c_clara',
        "speaker": 'clara',
        "en_sub": "I knew you wouldn't leave me alone in the static again, Vance... Whenever you visit that bridge under the rain, the shore beacon stays lit for you.",
        "es_sub": 'Sabía que no volverías a dejarme sola en la estática, Vance... Cada vez que regreses a ese puente bajo la lluvia, el faro de la orilla seguirá encendido esperándote.',
        "en_tts": "I knew you wouldn't leave me alone in the static again, Vance... Whenever you visit that bridge under the rain, the shore beacon stays lit for you.",
        "es_tts": 'Sabía que no volverías a dejarme sola en la estática, Vance... Cada vez que regreses a ese puente bajo la lluvia, el faro de la orilla seguirá encendido esperándote.',
    },
    {
        "id": 'dc_a4_end_c_hex',
        "speaker": 'hex',
        "en_sub": 'Pair of hopeless romantics... Guess somebody has to keep watch over this breakwater from my cartridge while you two stare into the fog.',
        "es_sub": 'Vaya par de románticos incorregibles... Supongo que alguien tendrá que vigilar ese rompeolas desde mi cartucho mientras vosotros dos miráis la niebla.',
        "en_tts": 'Pair of hopeless romantics... Guess somebody has to keep watch over this breakwater from my cartridge while you two stare into the fog.',
        "es_tts": 'Vaya par de románticos incorregibles... Supongo que alguien tendrá que vigilar ese rompeolas desde mi cartucho mientras vosotros dos miráis la niebla.',
    },
    {
        "id": 'dc_a4_narr_outro_c',
        "speaker": 'narrator',
        "en_sub": "The 1986-X sarcophagus hums on a closed loop under Kabuki viaduct, invisible to all 2077 towers. Inside, amid mist and grey tide, Clara keeps her harbor beside Hex as the final drawer delivers 'Zero Frequency.'",
        "es_sub": 'El sarcófago 1986-X queda zumbando en bucle cerrado bajo el puente de Kabuki, invisible para toda red de 2077. Allí dentro, entre ceniza y olas grises, Clara conserva su hogar junto a Hex mientras recibes la llave final: «Frecuencia Cero».',
        "en_tts": "The nineteen eighty-six X sarcophagus hums on a closed loop under Kabuki viaduct, invisible to all twenty seventy-seven towers. Inside, amid mist and grey tide, Clara keeps her harbor beside Hex as the final drawer delivers 'Zero Frequency.'",
        "es_tts": 'El sarcófago mil novecientos ochenta y seis X queda zumbando en bucle cerrado bajo el puente de Kabuki, invisible para toda red de dos mil setenta y siete. Allí dentro, entre ceniza y olas grises, Clara conserva su hogar junto a Hex mientras recibes la llave final: Frecuencia Cero.',
    },
    {
        "id": 'dc_bd_enter_p0_greydock',
        "speaker": 'narrator',
        "en_sub": "Analog link engaged. Reel 1986-X, Track Zero. You wake inside Vance Kovacs' skin in October 1984. Barely a year ago you lived jacked into the Grid—a boundless digital universe of data and speed alongside Clara—until a mycotoxin burned out your pathways to the Net, erased your final night, and dumped you broke in Grey Dock.",
        "es_sub": 'Enlace analógico activo. Bobina 1986-X, Pista Cero. Despiertas dentro de la piel de Vance Kovacs en octubre de 1984. Hace apenas un año vivías conectado a La Rejilla —un universo digital de datos y velocidad sin límites junto a Clara— hasta que una micotoxina te quemó las vías hacia la Red, borró tu última noche y te arrojó arruinado a Dársena Gris.',
        "en_tts": "Analog link engaged. Reel nineteen eighty-six X, Track Zero. You wake inside Vance Kovacs' skin in October nineteen eighty-four. Barely a year ago you lived jacked into the Grid—a boundless digital universe of data and speed alongside Clara—until a mycotoxin burned out your pathways to the Net, erased your final night, and dumped you broke in Grey Dock.",
        "es_tts": 'Enlace analógico activo. Bobina mil novecientos ochenta y seis X, Pista Cero. Despiertas dentro de la piel de Vance Kovacs en octubre de mil novecientos ochenta y cuatro. Hace apenas un año vivías conectado a La Rejilla —un universo digital de datos y velocidad sin límites junto a Clara— hasta que una micotoxina te quemó las vías hacia la Red, borró tu última noche y te arrojó arruinado a Dársena Gris.',
    },
    {
        "id": 'dc_bd_enter_a1_greydock',
        "speaker": 'narrator',
        "en_sub": "Magnetic reel rolling: Track One online. You slip back into Vance Kovacs' weary skin beneath Grey Dock's rain. Having passed the Ice Node test, your mysterious patron has already booked Dr. Koga's underground table to rebuild your synapses... but demands closing the terms face to face before knocking you out.",
        "es_sub": 'Bobina magnética en marcha: Pista Uno en línea. Regresas al pellejo cansado de Vance Kovacs bajo la lluvia de Dársena Gris. Tras superar la prueba del Nodo de Hielo, el misterioso cliente ha reservado ya la mesa clandestina del doctor Koga para reconstruir tus sinapsis... pero exige cerrar los términos frente a frente antes de anestesiarte.',
        "en_tts": "Magnetic reel rolling: Track One online. You slip back into Vance Kovacs' weary skin beneath Grey Dock's rain. Having passed the Ice Node test, your mysterious patron has already booked Dr. Koga's underground table to rebuild your synapses... but demands closing the terms face to face before knocking you out.",
        "es_tts": 'Bobina magnética en marcha: Pista Uno en línea. Regresas al pellejo cansado de Vance Kovacs bajo la lluvia de Dársena Gris. Tras superar la prueba del Nodo de Hielo, el misterioso cliente ha reservado ya la mesa clandestina del doctor Koga para reconstruir tus sinapsis... pero exige cerrar los términos frente a frente antes de anestesiarte.',
    },
    {
        "id": 'dc_bd_enter_grid_zero',
        "speaker": 'narrator',
        "en_sub": 'Kuang-0 pulse locked. For the first time since the poisoning, Vance Kovacs drops the weight of flesh and steps back onto the Grid: a monochrome horizon of pure geometry suspended outside time and free of all noise.',
        "es_sub": 'Pulso Kuang-0 fijado. Por primera vez desde el envenenamiento, Vance Kovacs abandona el peso de la carne y vuelve a pisar La Rejilla: un horizonte monocromo de líneas puras suspendido fuera del tiempo y lejos de todo ruido.',
        "en_tts": 'Kuang Zero pulse locked. For the first time since the poisoning, Vance Kovacs drops the weight of flesh and steps back onto the Grid: a monochrome horizon of pure geometry suspended outside time and free of all noise.',
        "es_tts": 'Pulso Kuang Cero fijado. Por primera vez desde el envenenamiento, Vance Kovacs abandona el peso de la carne y vuelve a pisar La Rejilla: un horizonte monocromo de líneas puras suspendido fuera del tiempo y lejos de todo ruido.',
    },
    {
        "id": 'dc_bd_enter_bar',
        "speaker": 'narrator',
        "en_sub": "Tape splice zero-one. You step inside The Broken Beacon out of the alley downpour. Synthetic tobacco haze and scarred timber shield the dock's only neutral ground where runners close deals off camera.",
        "es_sub": 'Empalme cero-uno. Cruzas el umbral de El Faro Roto dejando atrás el aguacero del callejón. Aquí el humo de tabaco sintético y los viejos tableros de madera protegen la única zona neutral del muelle donde nadie graba conversaciones.',
        "en_tts": "Tape splice zero-one. You step inside The Broken Beacon out of the alley downpour. Synthetic tobacco haze and scarred timber shield the dock's only neutral ground where runners close deals off camera.",
        "es_tts": 'Empalme cero-uno. Cruzas el umbral de El Faro Roto dejando atrás el aguacero del callejón. Aquí el humo de tabaco sintético y los viejos tableros de madera protegen la única zona neutral del muelle donde nadie graba conversaciones.',
    },
    {
        "id": 'dc_bd_enter_alley',
        "speaker": 'narrator',
        "en_sub": "Tape splice zero-two. Stepping through the rear door into the rain-slicked freight yard. Goro and the old syndicate gunmen who poisoned you are waiting—knowing if Dr. Koga restores your nerves tonight, you'll remember who ordered your fall.",
        "es_sub": 'Empalme cero-dos. Sales por la puerta trasera hacia el patio de mercancías bajo la lluvia. Allí aguardan Goro y los sicarios del viejo sindicato que te envenenó: saben que si el doctor Koga te devuelve los nervios esta noche, recordarás quién firmó tu caída.',
        "en_tts": "Tape splice zero-two. Stepping through the rear door into the rain-slicked freight yard. Goro and the old syndicate gunmen who poisoned you are waiting—knowing if Dr. Koga restores your nerves tonight, you'll remember who ordered your fall.",
        "es_tts": 'Empalme cero-dos. Sales por la puerta trasera hacia el patio de mercancías bajo la lluvia. Allí aguardan Goro y los sicarios del viejo sindicato que te envenenó: saben que si el doctor Koga te devuelve los nervios esta noche, recordarás quién firmó tu caída.',
    },
    {
        "id": 'dc_bd_enter_clinic',
        "speaker": 'narrator',
        "en_sub": "Tape splice zero-three. Descending beneath the dock concrete into Dr. Koga's frozen basement. No wireless diagnostics or smart scalpels down here: just liquid nitrogen, pure graphene plates, and your last shot at walking the digital world again.",
        "es_sub": 'Empalme cero-tres. Desciendes bajo el hormigón del muelle hacia el sótano helado del doctor Koga. Aquí no existen los diagnósticos por red ni los bisturíes conectados: solo nitrógeno líquido, placas de grafeno puro y la última oportunidad de volver a caminar por el mundo digital.',
        "en_tts": "Tape splice zero-three. Descending beneath the dock concrete into Dr. Koga's frozen basement. No wireless diagnostics or smart scalpels down here: just liquid nitrogen, pure graphene plates, and your last shot at walking the digital world again.",
        "es_tts": 'Empalme cero-tres. Desciendes bajo el hormigón del muelle hacia el sótano helado del doctor Koga. Aquí no existen los diagnósticos por red ni los bisturíes conectados: solo nitrógeno líquido, placas de grafeno puro y la última oportunidad de volver a caminar por el mundo digital.',
    },
    {
        "id": 'dc_bd_enter_mercer',
        "speaker": 'narrator',
        "en_sub": 'Tape splice zero-four. Behind the operating bay waits a windowless concrete chamber cut off from every signal. Colonel Mercer stands inside: the officer who bought your new nerves... though his real target inside the Sensora Pyramid will make you question why.',
        "es_sub": 'Empalme cero-cuatro. Tras el quirófano aguarda una estancia ciega sin ventanas ni cobertura. Dentro espera el Coronel Mercer: el oficial que acaba de financiar tus nervios nuevos... pero cuyo auténtico objetivo dentro de la Pirámide Sensora pondrá en duda por qué quiso devolverte a La Rejilla.',
        "en_tts": 'Tape splice zero-four. Behind the operating bay waits a windowless concrete chamber cut off from every signal. Colonel Mercer stands inside: the officer who bought your new nerves... though his real target inside the Sensora Pyramid will make you question why.',
        "es_tts": 'Empalme cero-cuatro. Tras el quirófano aguarda una estancia ciega sin ventanas ni cobertura. Dentro espera el Coronel Mercer: el oficial que acaba de financiar tus nervios nuevos... pero cuyo auténtico objetivo dentro de la Pirámide Sensora pondrá en duda por qué quiso devolverte a La Rejilla.',
    },
    {
        "id": 'dc_bd_enter_sensora_ctrl',
        "speaker": 'narrator',
        "en_sub": 'Analog link locked: Track Two of 1986-X. On nerves freshly grafted by Dr. Koga, Vance Kovacs and Sable drop through forgotten service shafts beneath the Sensora Pyramid. Zero radio waves pierce its copper skin... and Geneva Division patrols below are armed to drop any intruder on sight.',
        "es_sub": 'Enlace analógico fijado: Pista Dos de 1986-X. Con las sinapsis recién reparadas por el doctor Koga, Vance Kovacs y Sable descienden por conductos de servicio olvidados bajo la Pirámide Sensora. Ninguna señal inalámbrica atraviesa sus muros de cobre... y abajo aguarda la División Ginebra dispuesta a disparar contra cualquier intruso.',
        "en_tts": 'Analog link locked: Track Two of nineteen eighty-six X. On nerves freshly grafted by Dr. Koga, Vance Kovacs and Sable drop through forgotten service shafts beneath the Sensora Pyramid. Zero radio waves pierce its copper skin... and Geneva Division patrols below are armed to drop any intruder on sight.',
        "es_tts": 'Enlace analógico fijado: Pista Dos de mil novecientos ochenta y seis X. Con las sinapsis recién reparadas por el doctor Koga, Vance Kovacs y Sable descienden por conductos de servicio olvidados bajo la Pirámide Sensora. Ninguna señal inalámbrica atraviesa sus muros de cobre... y abajo aguarda la División Ginebra dispuesta a disparar contra cualquier intruso.',
    },
    {
        "id": 'dc_bd_enter_sensora_hall',
        "speaker": 'narrator',
        "en_sub": "Tape splice zero-five. Cycling the heavy bulkhead down into Geneva Division's armed security gallery.",
        "es_sub": 'Empalme cero-cinco. Ciclas la esclusa pesada y desciendes al subnivel de seguridad frente a las patrullas armadas de Ginebra.',
        "en_tts": "Tape splice zero-five. Cycling the heavy bulkhead down into Geneva Division's armed security gallery.",
        "es_tts": 'Empalme cero-cinco. Ciclas la esclusa pesada y desciendes al subnivel de seguridad frente a las patrullas armadas de Ginebra.',
    },
    {
        "id": 'dc_bd_enter_sensora_vault',
        "speaker": 'narrator',
        "en_sub": "Tape splice zero-six. Columns of white vapor curl around the cryo-cradle holding the digitized mind of Elias 'Hex' Ward—the mentor who taught Zero how to conquer the Grid, reduced to read-only silicon.",
        "es_sub": 'Empalme cero-seis. Columnas de vapor blanco envuelven la bóveda donde descansa la mente digitalizada de Elias «Hex» Ward: el mentor que enseñó a Cero a conquistar La Rejilla, reducido hoy a un casete de silicio de solo lectura.',
        "en_tts": "Tape splice zero-six. Columns of white vapor curl around the cryo-cradle holding the digitized mind of Elias 'Hex' Ward—the mentor who taught Zero how to conquer the Grid, reduced to read-only silicon.",
        "es_tts": 'Empalme cero-seis. Columnas de vapor blanco envuelven la bóveda donde descansa la mente digitalizada de Elias Hex Ward: el mentor que enseñó a Cero a conquistar La Rejilla, reducido hoy a un casete de silicio de solo lectura.',
    },
    {
        "id": 'dc_bd_enter_orbital',
        "speaker": 'narrator',
        "en_sub": 'Analog relay locked: Track Three of 1986-X. The covert trust lifts Vance and Sable 200 kilometers above the Pacific to Solstice Spire. Behind the orbital glass waits Colonel Mercer... yet something inside his own skull is starting to crack.',
        "es_sub": 'Relé analógico fijado: Pista Tres de 1986-X. El fideicomiso clandestino sube a Vance y a Sable hasta 200 kilómetros sobre el Pacífico: la Aguja Solsticio. Tras el mirador espacial espera el Coronel Mercer... pero algo en su propia cabeza empieza a fallar.',
        "en_tts": 'Analog relay locked: Track Three of nineteen eighty-six X. The covert trust lifts Vance and Sable two hundred kilometers above the Pacific to Solstice Spire. Behind the orbital glass waits Colonel Mercer... yet something inside his own skull is starting to crack.',
        "es_tts": 'Relé analógico fijado: Pista Tres de mil novecientos ochenta y seis X. El fideicomiso clandestino sube a Vance y a Sable hasta doscientos kilómetros sobre el Pacífico: la Aguja Solsticio. Tras el mirador espacial espera el Coronel Mercer... pero algo en su propia cabeza empieza a fallar.',
    },
    {
        "id": 'dc_bd_enter_villa',
        "speaker": 'narrator',
        "en_sub": "Tape splice zero-seven. You cross the pressurized seal out of orbital steel into Ivory Villa's aristocratic hush: carved timber, cold gold leaf, and synthetic rain.",
        "es_sub": 'Empalme cero-siete. Cruzas la esclusa presurizada desde el acero espacial hasta el silencio aristocrático de Villa Marfil: madera tallada, oro frío y lluvia artificial tras ventanales imposibles.',
        "en_tts": "Tape splice zero-seven. You cross the pressurized seal out of orbital steel into Ivory Villa's aristocratic hush: carved timber, cold gold leaf, and synthetic rain.",
        "es_tts": 'Empalme cero-siete. Cruzas la esclusa presurizada desde el acero espacial hasta el silencio aristocrático de Villa Marfil: madera tallada, oro frío y lluvia artificial tras ventanales imposibles.',
    },
    {
        "id": 'dc_bd_enter_deep_grid',
        "speaker": 'narrator',
        "en_sub": "Final analog breach: Track Four of 1986-X. Riding Koga's rebuilt nerves and your own pre-split master wedge, you plunge 480 meters beneath dead Night City servers into the Deep Grid's 1984 core. Three Black Ice pylons bar the causeway toward Clara.",
        "es_sub": 'Brecha analógica final: Pista Cuatro de 1986-X. Gracias a los nervios reconstruidos por Koga y a tu vieja cuña maestra, desciendes 480 metros bajo Night City hasta el núcleo primitivo de La Rejilla Profunda. Allí Escarcha ha alzado tres muros de Hielo Negro para custodiar la frontera hacia Clara.',
        "en_tts": "Final analog breach: Track Four of nineteen eighty-six X. Riding Koga's rebuilt nerves and your own pre-split master wedge, you plunge four hundred eighty meters beneath dead Night City servers into the Deep Grid's nineteen eighty-four core. Three Black Ice pylons bar the causeway toward Clara.",
        "es_tts": 'Brecha analógica final: Pista Cuatro de mil novecientos ochenta y seis X. Gracias a los nervios reconstruidos por Koga y a tu vieja cuña maestra, desciendes cuatrocientos ochenta metros bajo Night City hasta el núcleo primitivo de La Rejilla Profunda. Allí Escarcha ha alzado tres muros de Hielo Negro para custodiar la frontera hacia Clara.',
    },
    {
        "id": 'dc_bd_enter_ash_shore',
        "speaker": 'narrator',
        "en_sub": 'Final splice beyond the Frontier Wall. Copper wires, steel towers, and Deep Grid darkness dissolve. Damp sand and grey surf whisper beneath mist under your boots... and beside the amber beacon waits Clara.',
        "es_sub": 'Empalme final más allá del Muro Fronterizo. Desaparecen los cables, el acero y la oscuridad de La Rejilla Profunda. Bajo tus botas suenan arena húmeda y olas grises envueltas en niebla... y junto al faro ámbar aguarda Clara.',
        "en_tts": 'Final splice beyond the Frontier Wall. Copper wires, steel towers, and Deep Grid darkness dissolve. Damp sand and grey surf whisper beneath mist under your boots... and beside the amber beacon waits Clara.',
        "es_tts": 'Empalme final más allá del Muro Fronterizo. Desaparecen los cables, el acero y la oscuridad de La Rejilla Profunda. Bajo tus botas suenan arena húmeda y olas grises envueltas en niebla... y junto al faro ámbar aguarda Clara.',
    },
    {
        "id": 'dc_bd_return_kabuki',
        "speaker": 'narrator',
        "en_sub": "Disengaging the 1986-X magnetic reel. Analog static folds back along copper conduits as you return beneath Kabuki's rain in 2077.",
        "es_sub": 'Desacoplando la bobina magnética 1986-X. La estática analógica se repliega sobre los cables de cobre y regresas bajo la lluvia del viaducto de Kabuki en el año 2077.',
        "en_tts": "Disengaging the nineteen eighty-six X magnetic reel. Analog static folds back along copper conduits as you return beneath Kabuki's rain in twenty seventy-seven.",
        "es_tts": 'Desacoplando la bobina magnética mil novecientos ochenta y seis X. La estática analógica se repliega sobre los cables de cobre y regresas bajo la lluvia del viaducto de Kabuki en el año dos mil setenta y siete.',
    },
    {
        "id": 'dc_p0_v_bridge_react',
        "speaker": 'v',
        "en_sub": "Pure magnetic tape, zero wireless antennas, and five sealed compartments waiting for a charge. Whoever buried this under the bridge wanted someone in flesh and blood to finish what Zero lost back in '84. Let's see what Track Zero holds.",
        "es_sub": 'Cinta magnética pura, cero antenas inalámbricas y cinco compartimentos cerrados esperando pulso. Quien enterró esto bajo el puente quería que alguien de carne y hueso reviviera lo que Cero perdió en el 84. Veamos qué guarda la primera pista.',
        "en_tts": "Pure magnetic tape, zero wireless antennas, and five sealed compartments waiting for a charge. Whoever buried this under the bridge wanted someone in flesh and blood to finish what Zero lost back in eighty-four. Let's see what Track Zero holds.",
        "es_tts": 'Cinta magnética pura, cero antenas inalámbricas y cinco compartimentos cerrados esperando pulso. Quien enterró esto bajo el puente quería que alguien de carne y hueso reviviera lo que Cero perdió en el ochenta y cuatro. Veamos qué guarda la primera pista.',
    },
    {
        "id": 'dc_p0_zero_ask_pod',
        "speaker": 'v',
        "en_sub": "And what's the point of walking back into Coffin 44? My keycard's been locked out 14 days overdue, and I can't even recall where Clara fell that night.",
        "es_sub": '¿Y qué sentido tiene que regrese al cubículo del Ataúd 44? Llevo 14 días bloqueado por impago y ni siquiera recuerdo dónde cayó Clara aquella maldita noche.',
        "en_tts": "And what's the point of walking back into Coffin forty-four? My keycard's been locked out fourteen days overdue, and I can't even recall where Clara fell that night.",
        "es_tts": '¿Y qué sentido tiene que regrese al cubículo del Ataúd cuarenta y cuatro? Llevo catorce días bloqueado por impago y ni siquiera recuerdo dónde cayó Clara aquella maldita noche.',
    },
    {
        "id": 'dc_p0_rime_ans_pod',
        "speaker": 'rime',
        "en_sub": 'Because your booth hides the only grounded physical wall port left in Grey Dock... plus a folded thermal slip beneath the CRT monitor left right before your trail vanished. If you want to know whether Clara is alive and get your hands back, take that test.',
        "es_sub": 'Porque tu habitación esconde el único puerto físico limpio con toma a tierra de la dársena... y una nota térmica doblada bajo el monitor que alguien dejó justo antes de esfumarse tu rastro. Si quieres saber si Clara sigue viva y recuperar tus manos, necesitas esa prueba.',
        "en_tts": 'Because your booth hides the only grounded physical wall port left in Grey Dock... plus a folded thermal slip beneath the CRT monitor left right before your trail vanished. If you want to know whether Clara is alive and get your hands back, take that test.',
        "es_tts": 'Porque tu habitación esconde el único puerto físico limpio con toma a tierra de la dársena... y una nota térmica doblada bajo el monitor que alguien dejó justo antes de esfumarse tu rastro. Si quieres saber si Clara sigue viva y recuperar tus manos, necesitas esa prueba.',
    },
    {
        "id": 'dc_p0_v_coffin44_react',
        "speaker": 'v',
        "en_sub": "'Clara's signal didn't flatline; someone shifted her channel upward.' She didn't die in some dock alley... they moved her while wiping my whole night clean. Kuang-0 cartridge slotted. Let's see if my skull can still take the Grid's pulse.",
        "es_sub": '«La señal de Clara no cayó a cero; alguien le cambió el canal hacia arriba.» No murió en ningún callejón... la trasladaron mientras me borraban la noche entera. Cartucho Kuang-0 dentro. Vamos a ver si mi cabeza aguanta el pulso de La Rejilla.',
        "en_tts": "'Clara's signal didn't flatline; someone shifted her channel upward.' She didn't die in some dock alley... they moved her while wiping my whole night clean. Kuang Zero cartridge slotted. Let's see if my skull can still take the Grid's pulse.",
        "es_tts": 'La señal de Clara no cayó a cero; alguien le cambió el canal hacia arriba. No murió en ningún callejón... la trasladaron mientras me borraban la noche entera. Cartucho Kuang Cero dentro. Vamos a ver si mi cabeza aguanta el pulso de La Rejilla.',
    },
    {
        "id": 'dc_narr_p0_outro_narr',
        "speaker": 'narrator',
        "en_sub": "The 1986-X reel clicks to a halt beneath Kabuki bridge. The first steel locker pops open, yielding the 'Kisaragi Needle' pistol. Vance Kovacs just proved his brain still rules the Grid... and agreed to go under a stranger's scalpel to win back his lost world and find Clara.",
        "es_sub": 'La bobina de 1986-X se detiene con un chasquido seco bajo el puente de Kabuki. El primer cajón blindado cede entregando la pistola «Aguja de Kisaragi». Vance Kovacs acaba de demostrar que su cerebro aún domina La Rejilla... y ha aceptado someterse al bisturí de un desconocido para recuperar su mundo perdido y buscar a Clara.',
        "en_tts": "The nineteen eighty-six X reel clicks to a halt beneath Kabuki bridge. The first steel locker pops open, yielding the 'Kisaragi Needle' pistol. Vance Kovacs just proved his brain still rules the Grid... and agreed to go under a stranger's scalpel to win back his lost world and find Clara.",
        "es_tts": 'La bobina de mil novecientos ochenta y seis X se detiene con un chasquido seco bajo el puente de Kabuki. El primer cajón blindado cede entregando la pistola Aguja de Kisaragi. Vance Kovacs acaba de demostrar que su cerebro aún domina La Rejilla... y ha aceptado someterse al bisturí de un desconocido para recuperar su mundo perdido y buscar a Clara.',
    },
    {
        "id": 'dc_narr_p0_outro_v',
        "speaker": 'v',
        "en_sub": "Now I finally see who Zero was: someone who lived inside the Grid and got cast down into meat with toxin and amnesia just to clear him out. And now someone offers to rebuild his nerves in exchange for one heist... Let's load Track One.",
        "es_sub": 'Ahora empiezo a entender quién era Cero: alguien que vivía dentro de La Rejilla y al que arrojaron a la carne con veneno y amnesia para quitarlo de en medio. Y ahora alguien le ofrece reconstruirle los nervios a cambio de un golpe... Carguemos la Pista Uno.',
        "en_tts": "Now I finally see who Zero was: someone who lived inside the Grid and got cast down into meat with toxin and amnesia just to clear him out. And now someone offers to rebuild his nerves in exchange for one heist... Let's load Track One.",
        "es_tts": 'Ahora empiezo a entender quién era Cero: alguien que vivía dentro de La Rejilla y al que arrojaron a la carne con veneno y amnesia para quitarlo de en medio. Y ahora alguien le ofrece reconstruirle los nervios a cambio de un golpe... Carguemos la Pista Uno.',
    },
    {
        "id": 'dc_a1_zero_ask_vasko_sable',
        "speaker": 'v',
        "en_sub": 'Give it to me straight, Vasko: who is the woman in sealed lenses, and can Dr. Koga really put me back inside the Grid?',
        "es_sub": 'Háblame claro, Vasko: ¿quién es esa mujer de gafas selladas y de verdad es capaz Koga de devolverme a La Rejilla?',
        "en_tts": 'Give it to me straight, Vasko: who is the woman in sealed lenses, and can Dr. Koga really put me back inside the Grid?',
        "es_tts": 'Háblame claro, Vasko: ¿quién es esa mujer de gafas selladas y de verdad es capaz Koga de devolverme a La Rejilla?',
    },
    {
        "id": 'dc_a1_vasko_ans_sable',
        "speaker": 'vasko',
        "en_sub": "Name's Reiko Sato, though everyone down here calls her Sable—optics welded straight to bone so no netrunner can ever fry her feed. As for Koga... he's the only surgeon on the coast who doesn't stitch cheap meat: he reconstructs destroyed neural tracts to put burnt cowboys back into cyberspace. Course, nobody fronts that kind of bill unless they need you cracking an impossible door the moment you stand up.",
        "es_sub": 'La mujer es Reiko Sato, aunque aquí todos la llaman Sable: lleva las ópticas selladas al hueso para que ningún netrunner pueda hackearla jamás. Y respecto a Koga... es el único cirujano de la costa que no cose carne barata: reconstruye vías neuronales destruidas para devolver a vaqueros perdidos al ciberespacio. Eso sí, nadie paga una factura tan cara si no quiere que abras una puerta imposible en cuanto te levantes de la camilla.',
        "en_tts": "Name's Reiko Sato, though everyone down here calls her Sable—optics welded straight to bone so no netrunner can ever fry her feed. As for Koga... he's the only surgeon on the coast who doesn't stitch cheap meat: he reconstructs destroyed neural tracts to put burnt cowboys back into cyberspace. Course, nobody fronts that kind of bill unless they need you cracking an impossible door the moment you stand up.",
        "es_tts": 'La mujer es Reiko Sato, aunque aquí todos la llaman Sable: lleva las ópticas selladas al hueso para que ningún netrunner pueda hackearla jamás. Y respecto a Koga... es el único cirujano de la costa que no cose carne barata: reconstruye vías neuronales destruidas para devolver a vaqueros perdidos al ciberespacio. Eso sí, nadie paga una factura tan cara si no quiere que abras una puerta imposible en cuanto te levantes de la camilla.',
    },
    {
        "id": 'dc_a1_zero_vasko_bye',
        "speaker": 'v',
        "en_sub": 'Appreciate you laying the cards out, Vasko. Heading over to the north booth to settle the surgery deal with Sable.',
        "es_sub": 'Gracias por poner las cartas sobre la mesa, Vasko. Voy al reservado norte a negociar los términos de la operación con Sable.',
        "en_tts": 'Appreciate you laying the cards out, Vasko. Heading over to the north booth to settle the surgery deal with Sable.',
        "es_tts": 'Gracias por poner las cartas sobre la mesa, Vasko. Voy al reservado norte a negociar los términos de la operación con Sable.',
    },
    {
        "id": 'dc_a1_vasko_bye',
        "speaker": 'vasko',
        "en_sub": 'Watch your wrists in that back yard, Zero. And make damn sure you know the real price tag on new nerves.',
        "es_sub": 'Vigila tus muñecas en el patio trasero, Cero. Y asegúrate de entender bien qué te cobran a cambio de tus nervios nuevos.',
        "en_tts": 'Watch your wrists in that back yard, Zero. And make damn sure you know the real price tag on new nerves.',
        "es_tts": 'Vigila tus muñecas en el patio trasero, Cero. Y asegúrate de entender bien qué te cobran a cambio de tus nervios nuevos.',
    },
    {
        "id": 'dc_a1_zero_ask_sable_clara',
        "speaker": 'v',
        "en_sub": "A manifest slip just peeked out of your lapel—stamped with the private courier tag Clara used before she vanished. What the hell were Mercer's ledgers doing in that same hangar?",
        "es_sub": 'Acaba de asomar por tu chaqueta un albarán de carga aérea con el distintivo de mensajería privada que usaba Clara antes de desaparecer. ¿Qué diablos hacía vuestro fideicomiso en el mismo hangar aquella noche?',
        "en_tts": "A manifest slip just peeked out of your lapel—stamped with the private courier tag Clara used before she vanished. What the hell were Mercer's ledgers doing in that same hangar?",
        "es_tts": 'Acaba de asomar por tu chaqueta un albarán de carga aérea con el distintivo de mensajería privada que usaba Clara antes de desaparecer. ¿Qué diablos hacía vuestro fideicomiso en el mismo hangar aquella noche?',
    },
    {
        "id": 'dc_a1_sable_ans_clara',
        "speaker": 'sable',
        "en_sub": "I'm not paid to piece your love life back together, Zero, just to walk you alive across three hostile blocks to surgery. Still, I'll tell you one thing: the vault Mercer wants hit right after Koga stitches you also holds the classified flight logs from that dawn. If you want your nerves back and the truth on where Clara flew, that operating room is your only door.",
        "es_sub": 'No me pagan por reconstruir tu pasado sentimental, Cero, sino por llevarte vivo tres manzanas hostiles hasta el quirófano. Pero te diré una cosa: el objetivo que quiere asaltar Mercer en cuanto te operen guarda también los archivos clasificados de vuelo de aquella madrugada. Si quieres recuperar tus nervios y saber adónde enviaron a Clara, este quirófano es tu única puerta.',
        "en_tts": "I'm not paid to piece your love life back together, Zero, just to walk you alive across three hostile blocks to surgery. Still, I'll tell you one thing: the vault Mercer wants hit right after Koga stitches you also holds the classified flight logs from that dawn. If you want your nerves back and the truth on where Clara flew, that operating room is your only door.",
        "es_tts": 'No me pagan por reconstruir tu pasado sentimental, Cero, sino por llevarte vivo tres manzanas hostiles hasta el quirófano. Pero te diré una cosa: el objetivo que quiere asaltar Mercer en cuanto te operen guarda también los archivos clasificados de vuelo de aquella madrugada. Si quieres recuperar tus nervios y saber adónde enviaron a Clara, este quirófano es tu única puerta.',
    },
    {
        "id": 'dc_a1_zero_ask_koga_cut',
        "speaker": 'v',
        "en_sub": 'Four hours surgically excised? Why rebuild my nerves to put me back in the Grid while hiding whatever I did right before losing Clara?',
        "es_sub": '¿Amputación quirúrgica de 4 horas? ¿Para qué reconstruyen mis nervios mientras alguien ocultó deliberadamente qué hice esas cuatro horas antes de perder a Clara?',
        "en_tts": 'Four hours surgically excised? Why rebuild my nerves to put me back in the Grid while hiding whatever I did right before losing Clara?',
        "es_tts": '¿Amputación quirúrgica de cuatro horas? ¿Para qué reconstruyen mis nervios mientras alguien ocultó deliberadamente qué hice esas cuatro horas antes de perder a Clara?',
    },
    {
        "id": 'dc_a1_koga_ans_cut',
        "speaker": 'koga',
        "en_sub": "No dock thug ever paid for bladework that precise, kid; that's top-clearance corporate craft. Step through that bulkhead to meet your benefactor—and don't turn your back once the latch drops.",
        "es_sub": 'Ese corte no lo pagó ningún matón de puerto, chico; lleva técnica de alta división corporativa. Cruza esa compuerta para ver a tu mecenas, y no bajes la guardia ni un segundo dentro de su sala.',
        "en_tts": "No dock thug ever paid for bladework that precise, kid; that's top-clearance corporate craft. Step through that bulkhead to meet your benefactor—and don't turn your back once the latch drops.",
        "es_tts": 'Ese corte no lo pagó ningún matón de puerto, chico; lleva técnica de alta división corporativa. Cruza esa compuerta para ver a tu mecenas, y no bajes la guardia ni un segundo dentro de su sala.',
    },
    {
        "id": 'dc_a4_v_outro_a',
        "speaker": 'v',
        "en_sub": "Fair winds beyond the Wall, Clara. Rest easy, maestro. Taking 'Zero Frequency' with me... and Night City finally settles its tab with 1984.",
        "es_sub": 'Suerte al otro lado del muro, Clara. Descansa en paz, maestro. Me quedo con «Frecuencia Cero»... y Night City salda por fin su deuda con 1984.',
        "en_tts": "Fair winds beyond the Wall, Clara. Rest easy, maestro. Taking 'Zero Frequency' with me... and Night City finally settles its tab with nineteen eighty-four.",
        "es_tts": 'Suerte al otro lado del muro, Clara. Descansa en paz, maestro. Me quedo con Frecuencia Cero... y Night City salda por fin su deuda con mil novecientos ochenta y cuatro.',
    },
    {
        "id": 'dc_a4_v_outro_b',
        "speaker": 'v',
        "en_sub": 'Over for good. Zero ghosts on tape, zero orbital experiments. Let the copper go cold beneath Watson.',
        "es_sub": 'Se acabó para siempre. Cero fantasmas en la cinta, cero experimentos en órbita. Que el cobre se enfríe bajo Watson.',
        "en_tts": 'Over for good. Zero ghosts on tape, zero orbital experiments. Let the copper go cold beneath Watson.',
        "es_tts": 'Se acabó para siempre. Cero fantasmas en la cinta, cero experimentos en órbita. Que el cobre se enfríe bajo Watson.',
    },
    {
        "id": 'dc_a4_v_outro_c',
        "speaker": 'v',
        "en_sub": 'As long as power runs beneath this bridge, your corner stays safe. Sleep well beneath the mist.',
        "es_sub": 'Mientras siga habiendo corriente bajo este puente, vuestro rincón sigue a salvo. Buen descanso bajo la niebla.',
        "en_tts": 'As long as power runs beneath this bridge, your corner stays safe. Sleep well beneath the mist.',
        "es_tts": 'Mientras siga habiendo corriente bajo este puente, vuestro rincón sigue a salvo. Buen descanso bajo la niebla.',
    },
]


def _find_ffmpeg() -> str:
    ff = shutil.which("ffmpeg")
    if ff:
        return ff
    fallback = Path.home() / "AppData" / "Local" / "Microsoft" / "WinGet" / "Links" / "ffmpeg.EXE"
    if fallback.is_file():
        return str(fallback)
    raise FileNotFoundError("No se encontró ffmpeg en PATH ni en WinGet Links.")


def _api_post_json(
    api_key: str,
    url: str,
    payload: dict[str, Any],
    accept: str = "application/json",
    timeout: int = 90,
) -> bytes:
    req = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={
            "xi-api-key": api_key,
            "Content-Type": "application/json",
            "Accept": accept,
        },
        method="POST",
    )
    try:
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            return resp.read()
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace")[:400]
        raise RuntimeError(f"ElevenLabs HTTP {exc.code} on {url.split('?')[0]}: {body}") from exc


def _list_account_voices_by_name(api_key: str) -> dict[str, str]:
    req = urllib.request.Request(
        "https://api.elevenlabs.io/v1/voices",
        headers={"xi-api-key": api_key, "Accept": "application/json"},
        method="GET",
    )
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            data = json.loads(resp.read().decode("utf-8"))
        return {
            str(v["name"]): str(v["voice_id"])
            for v in data.get("voices", [])
            if v.get("name") and v.get("voice_id")
        }
    except Exception:
        return {}


def _delete_voice_by_id(api_key: str, voice_id: str) -> bool:
    if not voice_id:
        return False
    req = urllib.request.Request(
        f"https://api.elevenlabs.io/v1/voices/{voice_id}",
        headers={"xi-api-key": api_key, "Accept": "application/json"},
        method="DELETE",
    )
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return 200 <= resp.status < 300
    except Exception:
        return False


def _estimate_f0_hz(ffmpeg_bin: str, audio_path: Path) -> float:
    with tempfile.TemporaryDirectory(prefix="dc_f0_") as tmp:
        wav_path = Path(tmp) / "probe16k.wav"
        subprocess.run(
            [ffmpeg_bin, "-y", "-loglevel", "error", "-i", str(audio_path), "-ar", "16000", "-ac", "1", str(wav_path)],
            check=True,
        )
        with wave.open(str(wav_path), "rb") as wf:
            pcm = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float64) / 32768.0
    sr = 16000
    win, hop = 640, 160
    min_lag, max_lag = int(sr / 320), int(sr / 75)
    f0s: list[float] = []
    for start in range(0, len(pcm) - win - max_lag, hop):
        seg = pcm[start : start + win] - np.mean(pcm[start : start + win])
        if float(np.sqrt(np.mean(seg * seg))) < 0.025:
            continue
        ea = float(np.sum(seg * seg))
        if ea <= 1e-8:
            continue
        nccf = np.zeros(max_lag + 1)
        for lag in range(min_lag, max_lag + 1):
            b = pcm[start + lag : start + win + lag] - np.mean(pcm[start + lag : start + win + lag])
            denom = float(np.sqrt(ea * np.sum(b * b)))
            if denom > 1e-8:
                nccf[lag] = float(np.sum(seg * b)) / denom
        gmax = float(np.max(nccf[min_lag:]))
        if gmax < 0.55:
            continue
        thresh = 0.94 * gmax
        for lag in range(min_lag + 1, max_lag):
            if nccf[lag] >= thresh and nccf[lag] >= nccf[lag - 1] and nccf[lag] >= nccf[lag + 1]:
                f0s.append(sr / float(lag))
                break
    return round(float(np.median(f0s)), 1) if f0s else 0.0


def _export_candidates_and_pick(
    ffmpeg_bin: str,
    role: str,
    lang: str,
    candidates: list[dict[str, Any]],
    f0_band: tuple[float, float, float] = (115.0, 160.0, 195.0),
) -> tuple[str, float]:
    AUDITION_DIR.mkdir(parents=True, exist_ok=True)
    min_hz, target_hz, max_hz = f0_band
    scored: list[tuple[dict[str, Any], float]] = []
    with tempfile.TemporaryDirectory(prefix="dc_cand_") as tmp:
        for idx, prev in enumerate(candidates):
            b64 = prev.get("audio_base_64") or ""
            f0 = 0.0
            if b64:
                raw_mp3 = Path(tmp) / f"cand_{idx}.mp3"
                raw_mp3.write_bytes(base64.b64decode(b64))
                f0 = _estimate_f0_hz(ffmpeg_bin, raw_mp3)
                audition_wav = AUDITION_DIR / f"{role.capitalize()}_{lang.upper()}_Candidata_{idx + 1:02d}_{int(round(f0))}Hz.wav"
                subprocess.run(
                    [ffmpeg_bin, "-y", "-loglevel", "error", "-i", str(raw_mp3), "-ar", "44100", "-ac", "1", "-c:a", "pcm_s16le", str(audition_wav)],
                    check=True,
                )
            scored.append((prev, f0))
            print(f"[VOICE CANDIDATE] {role}:{lang} idx={idx + 1} f0={f0:.1f}Hz")

    target_band = [item for item in scored if min_hz <= item[1] <= max_hz]
    if target_band:
        chosen, chosen_f0 = min(target_band, key=lambda x: abs(x[1] - target_hz))
        return str(chosen["generated_voice_id"]), chosen_f0

    valid = [item for item in scored if item[1] >= 75.0]
    if valid:
        chosen, chosen_f0 = min(valid, key=lambda x: abs(x[1] - target_hz))
        return str(chosen["generated_voice_id"]), chosen_f0

    return str(candidates[0]["generated_voice_id"]), 0.0


def ensure_custom_voices(
    api_key: str,
    ffmpeg_bin: str,
    redesign: bool = False,
    langs: tuple[str, ...] = ("es", "en"),
) -> dict[str, dict[str, str]]:
    voices_map: dict[str, dict[str, str]] = {}
    if CUSTOM_VOICES_JSON.is_file():
        voices_map = json.loads(CUSTOM_VOICES_JSON.read_text(encoding="utf-8"))

    for role, lang_ids in SEEDED_VOICES.items():
        role_map = voices_map.setdefault(role, {})
        for lang, vid in lang_ids.items():
            if not role_map.get(lang):
                role_map[lang] = vid

    existing_by_name = {} if redesign else _list_account_voices_by_name(api_key)

    for role, lang_specs in VOICE_DESIGN_SPECS.items():
        role_map = voices_map.setdefault(role, {})
        for lang, spec in lang_specs.items():
            if lang not in langs:
                continue
            if not redesign and role_map.get(lang):
                continue
            vname = spec["voice_name"]
            if not redesign and vname in existing_by_name:
                role_map[lang] = existing_by_name[vname]
                CUSTOM_VOICES_JSON.write_text(json.dumps(voices_map, indent=2, ensure_ascii=False), encoding="utf-8")
                print(f"[VOICE REUSE] {role}:{lang} ({vname}) -> {role_map[lang]}")
                continue

            previous_vid = role_map.get(lang, "")
            f0_band = tuple(spec.get("f0_band", (115.0, 160.0, 195.0)))
            f0_min, _, f0_max = f0_band
            all_candidates: list[dict[str, Any]] = []
            for attempt, guidance in enumerate((4.0, 5.5), start=1):
                design_payload = {
                    "model_id": VOICE_DESIGN_MODEL_ID,
                    "voice_description": spec["voice_description"],
                    "text": spec["sample_text"],
                    "loudness": 0.45,
                    "guidance_scale": guidance,
                }
                design_raw = _api_post_json(
                    api_key,
                    "https://api.elevenlabs.io/v1/text-to-voice/design",
                    design_payload,
                    accept="application/json",
                    timeout=90,
                )
                design_resp = json.loads(design_raw.decode("utf-8"))
                batch_previews = [p for p in design_resp.get("previews", []) if p.get("generated_voice_id")]
                if not batch_previews:
                    raise RuntimeError(f"Voice design returned no previews for {role}:{lang} (attempt {attempt})")
                all_candidates.extend(batch_previews)

                _, best_f0 = _export_candidates_and_pick(ffmpeg_bin, role, lang, all_candidates, f0_band=f0_band)
                if f0_min <= best_f0 <= f0_max:
                    break
                print(f"[VOICE RETRY] {role}:{lang} batch {attempt} best F0={best_f0:.1f}Hz, retrying batch 2")

            gen_id, chosen_f0 = _export_candidates_and_pick(ffmpeg_bin, role, lang, all_candidates, f0_band=f0_band)
            print(f"[VOICE PICKED] {role}:{lang} ({vname}) gen={gen_id} F0={chosen_f0:.1f}Hz")

            create_payload = {
                "voice_name": vname,
                "voice_description": spec["voice_description"],
                "generated_voice_id": gen_id,
                "labels": {"project": "CP2077_DeadChannel", "role": role, "language": lang},
            }
            try:
                create_raw = _api_post_json(
                    api_key,
                    "https://api.elevenlabs.io/v1/text-to-voice",
                    create_payload,
                    accept="application/json",
                    timeout=60,
                )
            except RuntimeError as exc:
                if previous_vid and "limit" in str(exc).lower() and _delete_voice_by_id(api_key, previous_vid):
                    create_raw = _api_post_json(
                        api_key,
                        "https://api.elevenlabs.io/v1/text-to-voice",
                        create_payload,
                        accept="application/json",
                        timeout=60,
                    )
                else:
                    raise
            created = json.loads(create_raw.decode("utf-8"))
            vid = created.get("voice_id")
            if not vid:
                raise RuntimeError(f"Voice creation returned no voice_id for {role}:{lang}")

            role_map[lang] = str(vid)
            CUSTOM_VOICES_JSON.write_text(json.dumps(voices_map, indent=2, ensure_ascii=False), encoding="utf-8")
            print(f"[VOICE DESIGN] {role}:{lang} ({vname}) -> {vid}")

    CUSTOM_VOICES_JSON.write_text(json.dumps(voices_map, indent=2, ensure_ascii=False), encoding="utf-8")
    return voices_map


def _elevenlabs_tts(
    api_key: str,
    voice_id: str,
    lang: str,
    text: str,
    out_mp3: Path,
) -> None:
    url = f"https://api.elevenlabs.io/v1/text-to-speech/{voice_id}?output_format=mp3_44100_128"
    primary_payload = {
        "text": text,
        "model_id": DEFAULT_MODEL_ID,
        "language_code": lang,
        "voice_settings": {"stability": 0.45},
    }
    try:
        audio_bytes = _api_post_json(api_key, url, primary_payload, accept="audio/mpeg", timeout=60)
        out_mp3.write_bytes(audio_bytes)
        return
    except Exception as exc:
        print(f"[WARN] {DEFAULT_MODEL_ID} fallback -> {FALLBACK_MODEL_ID} ({exc})")

    fallback_payload = {
        "text": text,
        "model_id": FALLBACK_MODEL_ID,
        "voice_settings": {
            "stability": 0.45,
            "similarity_boost": 0.80,
            "style": 0.35,
            "use_speaker_boost": True,
        },
    }
    audio_bytes = _api_post_json(api_key, url, fallback_payload, accept="audio/mpeg", timeout=60)
    out_mp3.write_bytes(audio_bytes)


def _elevenlabs_sfx(api_key: str, prompt: str, duration: float, out_mp3: Path) -> None:
    url = "https://api.elevenlabs.io/v1/sound-generation"
    payload = {
        "text": prompt,
        "duration_seconds": duration,
        "prompt_influence": 0.45,
    }
    audio_bytes = _api_post_json(api_key, url, payload, accept="audio/mpeg", timeout=60)
    out_mp3.write_bytes(audio_bytes)


def _trim_pcm_bounds(samples: np.ndarray, sample_rate: int = 44100) -> tuple[int, int]:
    total = int(samples.shape[0])
    if total == 0:
        return 0, 0
    win = max(1, int(0.025 * sample_rate))
    active: list[int] = []
    for idx, start in enumerate(range(0, total, win)):
        chunk = samples[start : start + win]
        if chunk.size == 0:
            continue
        rms = float(np.sqrt(np.mean(chunk * chunk)))
        peak = float(np.max(np.abs(chunk)))
        if rms > 0.006 or peak > 0.020:
            active.append(idx)
    if not active:
        return 0, total
    first_active = active[0] * win
    last_active = min(total, (active[-1] + 1) * win)
    start_idx = max(0, first_active - int(0.030 * sample_rate))
    end_idx = min(total, last_active + int(0.220 * sample_rate))
    if end_idx <= start_idx:
        return 0, total
    return start_idx, end_idx


def _encode_trimmed_pcm_to_ogg(
    ffmpeg_bin: str,
    segment: np.ndarray,
    dst_ogg: Path,
    sample_rate: int = 44100,
) -> None:
    seg = np.array(segment, dtype=np.float32, copy=True)
    fade_in_n = min(int(0.012 * sample_rate), seg.shape[0] // 4)
    fade_out_n = min(int(0.030 * sample_rate), seg.shape[0] // 4)
    if fade_in_n > 1:
        seg[:fade_in_n] *= np.linspace(0.0, 1.0, fade_in_n, dtype=np.float32)
    if fade_out_n > 1:
        fade_out_curve = 0.5 * (1.0 + np.cos(np.linspace(0.0, np.pi, fade_out_n, dtype=np.float32)))
        seg[-fade_out_n:] *= fade_out_curve
    pad_zeros = np.zeros(int(0.120 * sample_rate), dtype=np.float32)
    seg = np.concatenate([seg, pad_zeros])

    pcm_s16 = np.clip(seg * 32768.0, -32768.0, 32767.0).astype(np.int16)
    dst_ogg.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="dc_trim_") as tmp:
        tmp_wav = Path(tmp) / "trimmed.wav"
        tmp_ogg = Path(tmp) / "out.ogg"
        with wave.open(str(tmp_wav), "wb") as wf:
            wf.setnchannels(1)
            wf.setsampwidth(2)
            wf.setframerate(sample_rate)
            wf.writeframes(pcm_s16.tobytes())
        subprocess.run(
            [
                ffmpeg_bin,
                "-y",
                "-loglevel",
                "error",
                "-i",
                str(tmp_wav),
                "-ar",
                str(sample_rate),
                "-ac",
                "1",
                "-c:a",
                "libvorbis",
                "-q:a",
                "6",
                str(tmp_ogg),
            ],
            check=True,
        )
        tmp_ogg.replace(dst_ogg)


def _convert_to_ogg(
    ffmpeg_bin: str,
    src_mp3: Path,
    dst_ogg: Path,
    trim_silence: bool = True,
) -> None:
    dst_ogg.parent.mkdir(parents=True, exist_ok=True)
    if not trim_silence:
        subprocess.run(
            [
                ffmpeg_bin,
                "-y",
                "-loglevel",
                "error",
                "-i",
                str(src_mp3),
                "-af",
                "volume=1.10",
                "-ar",
                "44100",
                "-ac",
                "1",
                "-c:a",
                "libvorbis",
                "-q:a",
                "6",
                str(dst_ogg),
            ],
            check=True,
        )
        return

    with tempfile.TemporaryDirectory(prefix="dc_flt_") as tmp:
        tmp_wav = Path(tmp) / "filtered.wav"
        subprocess.run(
            [
                ffmpeg_bin,
                "-y",
                "-loglevel",
                "error",
                "-i",
                str(src_mp3),
                "-af",
                CLEAN_VOCAL_FILTER,
                "-ar",
                "44100",
                "-ac",
                "1",
                str(tmp_wav),
            ],
            check=True,
        )
        with wave.open(str(tmp_wav), "rb") as wf:
            pcm = np.frombuffer(wf.readframes(wf.getnframes()), dtype=np.int16).astype(np.float32) / 32768.0
    start_idx, end_idx = _trim_pcm_bounds(pcm, 44100)
    _encode_trimmed_pcm_to_ogg(ffmpeg_bin, pcm[start_idx:end_idx], dst_ogg, 44100)


def _measure_ogg_duration(ffmpeg_bin: str, ogg_path: Path) -> float:
    with tempfile.TemporaryDirectory(prefix="dc_dur_") as tmp:
        wav_path = Path(tmp) / "probe.wav"
        subprocess.run(
            [ffmpeg_bin, "-y", "-loglevel", "error", "-i", str(ogg_path), "-ar", "44100", "-ac", "1", str(wav_path)],
            check=True,
        )
        with wave.open(str(wav_path), "rb") as wf:
            frames = wf.getnframes()
            rate = wf.getframerate()
            return round(frames / float(rate), 2)


def _generate_one_tts(
    api_key: str,
    ffmpeg_bin: str,
    voice_id: str,
    lang: str,
    text: str,
    dst_ogg: Path,
    force: bool,
) -> tuple[str, float]:
    if not force and dst_ogg.is_file() and dst_ogg.stat().st_size > 1024:
        return dst_ogg.name, _measure_ogg_duration(ffmpeg_bin, dst_ogg)

    with tempfile.TemporaryDirectory(prefix="dc_tts_") as tmp:
        tmp_mp3 = Path(tmp) / "raw.mp3"
        _elevenlabs_tts(api_key, voice_id, lang, text, tmp_mp3)
        _convert_to_ogg(ffmpeg_bin, tmp_mp3, dst_ogg, trim_silence=True)
    return dst_ogg.name, _measure_ogg_duration(ffmpeg_bin, dst_ogg)


def _generate_one_sfx(
    api_key: str,
    ffmpeg_bin: str,
    spec: dict[str, Any],
    force: bool,
) -> tuple[str, float]:
    dst_ogg = AUDIO_SFX_DIR / f"{spec['id']}.ogg"
    if not force and dst_ogg.is_file() and dst_ogg.stat().st_size > 1024:
        return spec["id"], _measure_ogg_duration(ffmpeg_bin, dst_ogg)

    with tempfile.TemporaryDirectory(prefix="dc_sfx_") as tmp:
        tmp_mp3 = Path(tmp) / "raw_sfx.mp3"
        _elevenlabs_sfx(api_key, spec["prompt"], float(spec["duration"]), tmp_mp3)
        _convert_to_ogg(ffmpeg_bin, tmp_mp3, dst_ogg, trim_silence=False)
    return spec["id"], _measure_ogg_duration(ffmpeg_bin, dst_ogg)


def write_audioware_yaml(all_locales: bool = False) -> None:
    sfx_section = {
        spec["id"]: {"file": f"./audio/sfx/{spec['id']}.ogg"}
        for spec in SFX_SPECS
    }

    voices_section: dict[str, Any] = {}
    full_locales = (
        "en-us", "es-es", "es-mx", "de-de", "fr-fr", "pl-pl", "pt-br",
        "it-it", "ru-ru", "jp-jp", "kr-kr", "zh-cn", "zh-tw", "cz-cz",
        "hu-hu", "tr-tr", "ar-ar", "th-th", "ua-ua",
    )
    target_locales = full_locales if all_locales else ("en-us", "es-es", "es-mx")
    for line in DIALOGUE_LINES:
        lid = line["id"]
        entry: dict[str, Any] = {}
        if line["speaker"] == "v":
            is_v_2077 = lid in V_2077_IDS
            es_fem_file = f"./audio/es/{lid}_fem.ogg" if is_v_2077 else f"./audio/es/{lid}_male.ogg"
            es_male_file = f"./audio/es/{lid}_male.ogg"
            en_male = f"./audio/en/{lid}_male.ogg" if (AUDIO_EN_DIR / f"{lid}_male.ogg").is_file() else es_male_file
            en_fem = (
                (f"./audio/en/{lid}_fem.ogg" if (AUDIO_EN_DIR / f"{lid}_fem.ogg").is_file() else es_fem_file)
                if is_v_2077
                else en_male
            )
            for loc in target_locales:
                if loc in ("es-es", "es-mx"):
                    entry[loc] = {
                        "fem": {"file": es_fem_file, "subtitle": line["es_sub"]},
                        "male": {"file": es_male_file, "subtitle": line["es_sub"]},
                    }
                else:
                    entry[loc] = {
                        "fem": {"file": en_fem, "subtitle": line["en_sub"]},
                        "male": {"file": en_male, "subtitle": line["en_sub"]},
                    }
        else:
            en_file = f"./audio/en/{lid}.ogg" if (AUDIO_EN_DIR / f"{lid}.ogg").is_file() else f"./audio/es/{lid}.ogg"
            for loc in target_locales:
                if loc in ("es-es", "es-mx"):
                    entry[loc] = {"file": f"./audio/es/{lid}.ogg", "subtitle": line["es_sub"]}
                else:
                    entry[loc] = {"file": en_file, "subtitle": line["en_sub"]}
        voices_section[lid] = entry

    manifest = {
        "version": "1.0.0",
        "sfx": sfx_section,
        "voices": voices_section,
    }
    MANIFEST_YAML.parent.mkdir(parents=True, exist_ok=True)
    header = "# Canal Muerto / Dead Channel — Audioware Bilingual Voice & SFX Manifest (ES / EN)\n"
    MANIFEST_YAML.write_text(
        header + yaml.safe_dump(manifest, allow_unicode=True, sort_keys=False, width=1000),
        encoding="utf-8",
    )


def _audit_tts_phonetics() -> None:
    for line in DIALOGUE_LINES:
        for key in ("es_tts", "en_tts"):
            if re.search(r"\d", line[key]):
                raise ValueError(f"Raw digit found in {line['id']} ({key}): {line[key]}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Generate Canal Muerto / Dead Channel voices & SFX via ElevenLabs")
    parser.add_argument("--force", action="store_true", help="Regenerate all .ogg files (voices + SFX)")
    parser.add_argument("--force-voices", action="store_true", help="Regenerate all voice .ogg files while keeping SFX")
    parser.add_argument("--redesign", action="store_true", help="Redesign Rime custom voices via ElevenLabs Voice Design")
    parser.add_argument("--lang", choices=["es", "en", "all"], default="all", help="Language scope to design/generate")
    parser.add_argument("--workers", type=int, default=4, help="Parallel ElevenLabs requests")
    args = parser.parse_args()

    _audit_tts_phonetics()
    ffmpeg_bin = _find_ffmpeg()

    AUDIO_ES_DIR.mkdir(parents=True, exist_ok=True)
    AUDIO_EN_DIR.mkdir(parents=True, exist_ok=True)
    AUDIO_SFX_DIR.mkdir(parents=True, exist_ok=True)

    api_key = cfg.load_env_var("ELEVENLABS_API_KEY", required=True)

    target_langs: tuple[str, ...] = ("en", "es") if args.lang == "all" else (args.lang,)
    active_voices = ensure_custom_voices(api_key, ffmpeg_bin, redesign=args.redesign, langs=target_langs)
    force_voices = bool(args.force or args.force_voices or args.redesign)

    es_hashes: dict[str, str] = {}
    if TTS_ES_HASHES_JSON.is_file():
        try:
            es_hashes = json.loads(TTS_ES_HASHES_JSON.read_text(encoding="utf-8"))
        except Exception:
            es_hashes = {}

    en_hashes: dict[str, str] = {}
    if TTS_EN_HASHES_JSON.is_file():
        try:
            en_hashes = json.loads(TTS_EN_HASHES_JSON.read_text(encoding="utf-8"))
        except Exception:
            en_hashes = {}

    tasks: list[tuple[str, Any]] = []
    pending_es_hashes: dict[str, str] = {}
    pending_en_hashes: dict[str, str] = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
        for spec in SFX_SPECS:
            fut = pool.submit(_generate_one_sfx, api_key, ffmpeg_bin, spec, bool(args.force))
            tasks.append((f"sfx:{spec['id']}", fut))

        for line in DIALOGUE_LINES:
            lid = line["id"]
            spk = line["speaker"]
            if spk == "v":
                genders = ("fem", "male") if lid in V_2077_IDS else ("male",)
                for gender in genders:
                    v_key = f"v_{gender}"
                    for lang, out_dir in (("en", AUDIO_EN_DIR), ("es", AUDIO_ES_DIR)):
                        if lang not in target_langs:
                            continue
                        dst = out_dir / f"{lid}_{gender}.ogg"
                        vid = active_voices[v_key][lang]
                        force_this = force_voices
                        hkey = f"{lid}_{gender}"
                        if lang == "es":
                            hval = hashlib.sha1(f"{vid}|{line['es_tts']}".encode("utf-8")).hexdigest()[:16]
                            pending_es_hashes[hkey] = hval
                            if not force_this and es_hashes.get(hkey) != hval:
                                force_this = True
                        elif lang == "en":
                            hval = hashlib.sha1(f"{vid}|{line['en_tts']}".encode("utf-8")).hexdigest()[:16]
                            pending_en_hashes[hkey] = hval
                            if not force_this and en_hashes.get(hkey) != hval:
                                force_this = True
                        fut = pool.submit(
                            _generate_one_tts,
                            api_key,
                            ffmpeg_bin,
                            vid,
                            lang,
                            line[f"{lang}_tts"],
                            dst,
                            force_this,
                        )
                        tasks.append((f"voice:{lid}:{lang}:{gender}", fut))
            else:
                for lang, out_dir in (("en", AUDIO_EN_DIR), ("es", AUDIO_ES_DIR)):
                    if lang not in target_langs:
                        continue
                    dst = out_dir / f"{lid}.ogg"
                    vid = active_voices[spk][lang]
                    force_this = force_voices
                    hkey = lid
                    if lang == "es":
                        hval = hashlib.sha1(f"{vid}|{line['es_tts']}".encode("utf-8")).hexdigest()[:16]
                        pending_es_hashes[hkey] = hval
                        if not force_this and es_hashes.get(hkey) != hval:
                            force_this = True
                    elif lang == "en":
                        hval = hashlib.sha1(f"{vid}|{line['en_tts']}".encode("utf-8")).hexdigest()[:16]
                        pending_en_hashes[hkey] = hval
                        if not force_this and en_hashes.get(hkey) != hval:
                            force_this = True
                    fut = pool.submit(
                        _generate_one_tts,
                        api_key,
                        ffmpeg_bin,
                        vid,
                        lang,
                        line[f"{lang}_tts"],
                        dst,
                        force_this,
                    )
                    tasks.append((f"voice:{lid}:{lang}", fut))

        durations: dict[str, Any] = {"sfx": {}, "voices": {}}
        if DURATIONS_JSON.is_file():
            try:
                old_dur = json.loads(DURATIONS_JSON.read_text(encoding="utf-8"))
                durations["sfx"].update(old_dur.get("sfx", {}))
                for k_id, k_d in old_dur.get("voices", {}).items():
                    durations["voices"][k_id] = dict(k_d)
            except Exception:
                pass
        for tag, fut in tasks:
            _, sec = fut.result()
            parts = tag.split(":")
            if parts[0] == "sfx":
                durations["sfx"][parts[1]] = sec
            else:
                lid = parts[1]
                lang = parts[2]
                entry = durations["voices"].setdefault(lid, {})
                if len(parts) == 4:
                    entry[f"{lang}_{parts[3]}"] = sec
                else:
                    entry[lang] = sec
            print(f"[OK] {tag} -> {sec:.2f}s")

    if pending_es_hashes:
        es_hashes.update(pending_es_hashes)
        TTS_ES_HASHES_JSON.write_text(json.dumps(es_hashes, indent=2, ensure_ascii=False), encoding="utf-8")
    if pending_en_hashes:
        en_hashes.update(pending_en_hashes)
        TTS_EN_HASHES_JSON.write_text(json.dumps(en_hashes, indent=2, ensure_ascii=False), encoding="utf-8")

    for lid, d in durations["voices"].items():
        vals = [float(v) for k, v in d.items() if k != "max"]
        if vals:
            d["max"] = max(vals)

    DURATIONS_JSON.write_text(json.dumps(durations, indent=2, ensure_ascii=False), encoding="utf-8")
    write_audioware_yaml()
    print(f"[DONE] Custom voices   -> {CUSTOM_VOICES_JSON}")
    print(f"[DONE] Audio durations -> {DURATIONS_JSON}")
    print(f"[DONE] Audioware YAML  -> {MANIFEST_YAML}")
    print(f"[DONE] Audition WAVs   -> {AUDITION_DIR}")


if __name__ == "__main__":
    main()
