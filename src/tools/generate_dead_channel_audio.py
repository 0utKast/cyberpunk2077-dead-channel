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
]

DIALOGUE_LINES: list[dict[str, Any]] = [
    {
        "id": "dc_p0_zero_wake",
        "speaker": "v",
        "es_sub": "Cielo del color de un televisor en canal muerto... Ni holoteléfono, ni red por aire. Si alguien me busca en Dársena Gris, tendrá que usar cable.",
        "es_tts": "Cielo del color de un televisor en canal muerto. Ni holoteléfono, ni red por aire. Si alguien me busca en Dársena Gris, tendrá que usar cable.",
        "en_sub": "Sky the color of a television tuned to a dead channel... No holo, no wireless grid. If anyone wants me in Grey Dock, they'll need a wire.",
        "en_tts": "Sky the color of a television tuned to a dead channel. No holo, no wireless grid. If anyone wants me in Grey Dock, they will need a wire.",
    },
    {
        "id": "dc_p0_rime_phone_01",
        "speaker": "rime",
        "es_sub": "Por fin descuelgas, Cero. Deja de mirar tus ópticas: aquí no hay portadora inalámbrica. Camina hacia el neón del Hotel Cápsula Ataúd 44 al fondo del callejón.",
        "es_tts": "Por fin descuelgas, Cero. Deja de mirar tus ópticas: aquí no hay portadora inalámbrica. Camina hacia el neón del Hotel Cápsula Ataúd cuarenta y cuatro al fondo del callejón.",
        "en_sub": "You finally picked up, Zero. Stop checking your optics—there is no wireless carrier here. Walk toward the Coffin 44 neon sign at the end of the alley.",
        "en_tts": "You finally picked up, Zero. Stop checking your optics, there is no wireless carrier here. Walk toward the Coffin Forty-Four neon sign at the end of the alley.",
    },
    {
        "id": "dc_p0_zero_ask_who",
        "speaker": "v",
        "es_sub": "¿Cómo demonios haces sonar cabinas públicas de monedas una detrás de otra por todo el callejón?",
        "es_tts": "¿Cómo demonios haces sonar cabinas públicas de monedas una detrás de otra por todo el callejón?",
        "en_sub": "How the hell are you ringing public coin booths down the block one after another?",
        "en_tts": "How the hell are you ringing public coin booths down the block one after another?",
    },
    {
        "id": "dc_p0_rime_ans_who",
        "speaker": "rime",
        "es_sub": "Controlo las centralitas locales por línea fija, no el aire. Mientras sigas entre estos muros húmedos, siempre habrá un auricular sonando diez metros por delante de ti.",
        "es_tts": "Controlo las centralitas locales por línea fija, no el aire. Mientras sigas entre estos muros húmedos, siempre habrá un auricular sonando diez metros por delante de ti.",
        "en_sub": "I control local switches over copper wire, not airwaves. As long as you walk between these wet concrete walls, another handset will ring ten meters ahead.",
        "en_tts": "I control local switches over copper wire, not airwaves. As long as you walk between these wet concrete walls, another handset will ring ten meters ahead.",
    },
    {
        "id": "dc_p0_zero_ask_toxin",
        "speaker": "v",
        "es_sub": "Todavía siento las sinapsis quemadas... ¿Aguantará mi cabeza una proyección física por cable en la Rejilla?",
        "es_tts": "Todavía siento las sinapsis quemadas. ¿Aguantará mi cabeza una proyección física por cable en la Rejilla?",
        "en_sub": "My synapses still burn... Can my nerves even survive a hardwired jack-in to the Grid?",
        "en_tts": "My synapses still burn. Can my nerves even survive a hardwired jack-in to the Grid?",
    },
    {
        "id": "dc_p0_rime_ans_toxin",
        "speaker": "rime",
        "es_sub": "Por aire te freirías en tres segundos. Por cable de puerto mural y con el cartucho Kuang-0 regulando el pulso, la sala de prueba cero aguantará el enlace el tiempo justo.",
        "es_tts": "Por aire te freirías en tres segundos. Por cable de puerto mural y con el cartucho Kuang cero regulando el pulso, la sala de prueba cero aguantará el enlace el tiempo justo.",
        "en_sub": "Over wireless you would flatline in three seconds. Through a hardwired wall port with the Kuang-0 cartridge throttling the pulse, Test Room Zero will hold your link.",
        "en_tts": "Over wireless you would flatline in three seconds. Through a hardwired wall port with the Kuang zero cartridge throttling the pulse, Test Room Zero will hold your link.",
    },
    {
        "id": "dc_p0_zero_accept_pod",
        "speaker": "v",
        "es_sub": "Entendido. Entro al Ataúd 44, recojo el pase térmico y conecto esa consola por cable.",
        "es_tts": "Entendido. Entro al Ataúd cuarenta y cuatro, recojo el pase térmico y conecto esa consola por cable.",
        "en_sub": "Got it. Stepping inside Coffin 44 for the thermal strip and plugging into that wall console.",
        "en_tts": "Got it. Stepping inside Coffin Forty-Four for the thermal strip and plugging into that wall console.",
    },
    {
        "id": "dc_p0_rime_phone_outro",
        "speaker": "rime",
        "es_sub": "Recoge el recibo del monitor CRT e inserta el cartucho ROM en la toma física. Nos vemos dentro de la Rejilla... Cero.",
        "es_tts": "Recoge el recibo del monitor ce erre te e inserta el cartucho rom en la toma física. Nos vemos dentro de la Rejilla, Cero.",
        "en_sub": "Grab the printout beside the CRT monitor and slot the ROM cartridge into the wall port. See you inside the Grid... Zero.",
        "en_tts": "Grab the printout beside the CRT monitor and slot the ROM cartridge into the wall port. See you inside the Grid, Zero.",
    },
    {
        "id": "dc_p0_grid_intro",
        "speaker": "rime",
        "es_sub": "Enlace cableado estable. Bienvenido a la Rejilla, lejos del ruido de 2077. Recorre la pasarela monocroma y calibra el Nodo de Hielo del fondo.",
        "es_tts": "Enlace cableado estable. Bienvenido a la Rejilla, lejos del ruido de dos mil setenta y siete. Recorre la pasarela monocroma y calibra el Nodo de Hielo del fondo.",
        "en_sub": "Hardwire link stable. Welcome to the Grid, far away from twenty seventy-seven's noise. Cross the monochrome walkway and calibrate the Ice Node ahead.",
        "en_tts": "Hardwire link stable. Welcome to the Grid, far away from twenty seventy-seven noise. Cross the monochrome walkway and calibrate the Ice Node ahead.",
    },
    {
        "id": "dc_p0_grid_complete",
        "speaker": "rime",
        "es_sub": "Pulso Kuang-0 verificado sin pérdida sináptica. Corto el enlace ahora: regresa a la terminal de anclaje en Dársena Gris cuando quieras volver a Kabuki.",
        "es_tts": "Pulso Kuang cero verificado sin pérdida sináptica. Corto el enlace ahora: regresa a la terminal de anclaje en Dársena Gris cuando quieras volver a Kabuki.",
        "en_sub": "Kuang-0 pulse verified with zero synaptic bleed. Cutting the line now—use the Return Anchor in Grey Dock whenever you want back into Kabuki.",
        "en_tts": "Kuang zero pulse verified with zero synaptic bleed. Cutting the line now, use the Return Anchor in Grey Dock whenever you want back into Kabuki.",
    },
    # --- Acto I: Dársena Gris Completo ---
    {
        "id": "dc_a1_rime_phone_01",
        "speaker": "rime",
        "es_sub": "Las líneas de cobre vuelven a cantar, Cero. Alguien en Dársena Gris espera tu nombre. Cruza el arco oeste al Bar El Faro Roto y habla con Vasko tras la barra.",
        "es_tts": "Las líneas de cobre vuelven a cantar, Cero. Alguien en Dársena Gris espera tu nombre. Cruza el arco oeste al Bar El Faro Roto y habla con Vasko tras la barra.",
        "en_sub": "Copper lines are singing again, Zero. Someone in Grey Dock is waiting on your name. Step through the west arch into The Broken Beacon and speak with Vasko.",
        "en_tts": "Copper lines are singing again, Zero. Someone in Grey Dock is waiting on your name. Step through the west arch into The Broken Beacon and speak with Vasko.",
    },
    {
        "id": "dc_a1_zero_ask_bar",
        "speaker": "v",
        "es_sub": "¿Por qué me mandas a una taberna en lugar de explicármelo directamente por el auricular?",
        "es_tts": "¿Por qué me mandas a una taberna en lugar de explicármelo directamente por el auricular?",
        "en_sub": "Why send me into a tavern in Grey Dock instead of telling me straight over the wire?",
        "en_tts": "Why send me into a tavern in Grey Dock instead of telling me straight over the wire?",
    },
    {
        "id": "dc_a1_rime_ans_bar",
        "speaker": "rime",
        "es_sub": "El cobre lleva voz, no bisturíes ni llaves mecánicas. Quien puede pagar la reconstrucción de tus sinapsis no espera junto a las cabinas públicas.",
        "es_tts": "El cobre lleva voz, no bisturíes ni llaves mecánicas. Quien puede pagar la reconstrucción de tus sinapsis no espera junto a las cabinas públicas.",
        "en_sub": "Copper carries voice, not scalpels or brass keys. Whoever can buy your burned synapses back does not stand out by coin booths.",
        "en_tts": "Copper carries voice, not scalpels or brass keys. Whoever can buy your burned synapses back does not stand out by coin booths.",
    },
    {
        "id": "dc_a1_zero_accept_bar",
        "speaker": "v",
        "es_sub": "Entendido. Cruzo el arco oeste hacia «El Faro Roto».",
        "es_tts": "Entendido. Cruzo el arco oeste hacia El Faro Roto.",
        "en_sub": "Understood. Heading through the west arch into The Broken Beacon.",
        "en_tts": "Understood. Heading through the west arch into The Broken Beacon.",
    },
    {
        "id": "dc_a1_rime_bar_outro",
        "speaker": "rime",
        "es_sub": "Pregunta por la mujer de ópticas selladas en el reservado norte. Y no menciones a Ginebra junto a la puerta.",
        "es_tts": "Pregunta por la mujer de ópticas selladas en el reservado norte. Y no menciones a Ginebra junto a la puerta.",
        "en_sub": "Ask for the woman with sealed mirror lenses in the north corner booth. Keep Geneva's name off your tongue near the door.",
        "en_tts": "Ask for the woman with sealed mirror lenses in the north corner booth. Keep Geneva's name off your tongue near the door.",
    },
    {
        "id": "dc_a1_vasko_greet",
        "speaker": "vasko",
        "es_sub": "Ojos quemados y paso de callejón largo... Escarcha llamó a mi fijo de pared hace diez minutos. Tu contacto de lentes plateadas espera en el reservado norte.",
        "es_tts": "Ojos quemados y paso de callejón largo... Escarcha llamó a mi fijo de pared hace diez minutos. Tu contacto de lentes plateadas espera en el reservado norte.",
        "en_sub": "Burned-out eyes and a long alley walk... Rime rang my wall landline ten minutes ago. Your silver-lensed partner is sitting in the north corner booth.",
        "en_tts": "Burned-out eyes and a long alley walk... Rime rang my wall landline ten minutes ago. Your silver-lensed partner is sitting in the north corner booth.",
    },
    {
        "id": "dc_a1_zero_ask_vasko",
        "speaker": "v",
        "es_sub": "¿De quién es la escolta armada apostada en el callejón trasero, Vasko?",
        "es_tts": "¿De quién es la escolta armada apostada en el callejón trasero, Vasko?",
        "en_sub": "Whose muscle is camped out in the freight alley behind your bar, Vasko?",
        "en_tts": "Whose muscle is camped out in the freight alley behind your bar, Vasko?",
    },
    {
        "id": "dc_a1_vasko_warn",
        "speaker": "vasko",
        "es_sub": "Perros de carga con fierros viejos. Cortan el paso hacia la clínica del doctor Koga. Pídele a Sable la llave de la caja eléctrica antes de asomar la cabeza.",
        "es_tts": "Perros de carga con fierros viejos. Cortan el paso hacia la clínica del doctor Koga. Pídele a Sable la llave de la caja eléctrica antes de asomar la cabeza.",
        "en_sub": "Freight-yard dogs with old iron. They choke the shortcut to Koga's clinic. Get the breaker key from Sable before you step past the east arch.",
        "en_tts": "Freight-yard dogs with old iron. They choke the shortcut to Koga's clinic. Get the breaker key from Sable before you step past the east arch.",
    },
    {
        "id": "dc_a1_sable_bar_01",
        "speaker": "sable",
        "es_sub": "Siéntate despacio, Cero. Ópticas selladas al hueso, cero señal por aire y cero paciencia para fantasmas. Mercer dice que sabías perforar cerraduras antes de quedar frito.",
        "es_tts": "Siéntate despacio, Cero. Ópticas selladas al hueso, cero señal por aire y cero paciencia para fantasmas. Mercer dice que sabías perforar cerraduras antes de quedar frito.",
        "en_sub": "Sit down slow, Zero. Mirror optics sealed to bone, zero wireless carrier, zero patience for ghosts. Mercer swears you could crack hardwire before they burned your nerves.",
        "en_tts": "Sit down slow, Zero. Mirror optics sealed to bone, zero wireless carrier, zero patience for ghosts. Mercer swears you could crack hardwire before they burned your nerves.",
    },
    {
        "id": "dc_a1_zero_ask_sable",
        "speaker": "v",
        "es_sub": "Ópticas selladas, cero red inalámbrica... ¿Cuánto tiempo llevas trabajando con el Coronel Mercer?",
        "es_tts": "Ópticas selladas, cero red inalámbrica... ¿Cuánto tiempo llevas trabajando con el Coronel Mercer?",
        "en_sub": "Sealed mirror optics, zero wireless telemetry... How long have you worked with Colonel Mercer?",
        "en_tts": "Sealed mirror optics, zero wireless telemetry... How long have you worked with Colonel Mercer?",
    },
    {
        "id": "dc_a1_sable_ans_eyes",
        "speaker": "sable",
        "es_sub": "Lo justo para aprender a no hacer preguntas gratis sobre mis ojos ni sobre Ginebra. Haz tu parte en la toma mural y yo mantendré el plomo lejos de tu nuca.",
        "es_tts": "Lo justo para aprender a no hacer preguntas gratis sobre mis ojos ni sobre Ginebra. Haz tu parte en la toma mural y yo mantendré el plomo lejos de tu nuca.",
        "en_sub": "Long enough to stop asking free questions about my eyes or Geneva. Do your job at the wall port and I'll keep lead off your spine.",
        "en_tts": "Long enough to stop asking free questions about my eyes or Geneva. Do your job at the wall port and I will keep lead off your spine.",
    },
    {
        "id": "dc_a1_zero_accept_alley",
        "speaker": "v",
        "es_sub": "Dame esa llave de cobre. Despejaré el callejón trasero y nos vemos en la clínica de Koga.",
        "es_tts": "Dame esa llave de cobre. Despejaré el callejón trasero y nos vemos en la clínica de Koga.",
        "en_sub": "Give me the copper key. I'll clear the back alley and meet you at Koga's clinic.",
        "en_tts": "Give me the copper key. I will clear the back alley and meet you at Koga's clinic.",
    },
    {
        "id": "dc_a1_sable_bar_outro",
        "speaker": "sable",
        "es_sub": "Toma la llave del relé. Nada más cruzar el arco este al patio verás la caja de cobre antes de que disparen Goro y Mako: sobrecárgala o acaba con ellos desde cobertura.",
        "es_tts": "Toma la llave del relé. Nada más cruzar el arco este al patio verás la caja de cobre antes de que disparen Goro y Mako: sobrecárgala o acaba con ellos desde cobertura.",
        "en_sub": "Catch the breaker key. Right through the east arch sits a copper junction box ahead of Goro and Mako—surge the capacitor if you're smart, or drop them from cover.",
        "en_tts": "Catch the breaker key. Right through the east arch sits a copper junction box ahead of Goro and Mako, surge the capacitor if you are smart, or drop them from cover.",
    },
    {
        "id": "dc_a1_goro_bark",
        "speaker": "goro",
        "es_sub": "¡Quietos ahí, rata de consola! ¡Nadie cruza el patio trasero hacia la clínica sin permiso!",
        "es_tts": "¡Quietos ahí, rata de consola! ¡Nadie cruza el patio trasero hacia la clínica sin permiso!",
        "en_sub": "Hold it right there, console rat! Nobody crosses this back yard toward the clinic without clearance!",
        "en_tts": "Hold it right there, console rat! Nobody crosses this back yard toward the clinic without clearance!",
    },
    {
        "id": "dc_a1_sable_alley_clear",
        "speaker": "sable",
        "es_sub": "Limpio en el patio, Cero. Entra por la puerta norte de hormigón al quirófano de Koga; ya aseguré el fondo con Mercer.",
        "es_tts": "Limpio en el patio, Cero. Entra por la puerta norte de hormigón al quirófano de Koga; ya aseguré el fondo con Mercer.",
        "en_sub": "Yard's quiet, Zero. Step through the north concrete doorway into Koga's clinic—I'm already in back with Mercer.",
        "en_tts": "Yard is quiet, Zero. Step through the north concrete doorway into Koga's clinic, I am already in back with Mercer.",
    },
    {
        "id": "dc_a1_koga_intro",
        "speaker": "koga",
        "es_sub": "Tumbado sobre el acero, Cero. Sin anestesia digital ni enlace a la red. Puentearemos tus terminales quemadas con fibra criogénica directa.",
        "es_tts": "Tumbado sobre el acero, Cero. Sin anestesia digital ni enlace a la red. Puentearemos tus terminales quemadas con fibra criogénica directa.",
        "en_sub": "Onto the steel bench, Zero. No wireless diagnostics, no digital anesthetic. We splice around your burned terminals with cold analog fiber.",
        "en_tts": "Onto the steel bench, Zero. No wireless diagnostics, no digital anesthetic. We splice around your burned terminals with cold analog fiber.",
    },
    {
        "id": "dc_a1_zero_wince",
        "speaker": "v",
        "es_sub": "Hágalo rápido, doctor. Siento el cráneo ardiendo cada vez que toco un puerto.",
        "es_tts": "Hágalo rápido, doctor. Siento el cráneo ardiendo cada vez que toco un puerto.",
        "en_sub": "Make it fast, doc. Feels like white fire behind my temples every time I touch a wall port.",
        "en_tts": "Make it fast, doc. Feels like white fire behind my temples every time I touch a wall port.",
    },
    {
        "id": "dc_a1_koga_post_op",
        "speaker": "koga",
        "es_sub": "Vías estables... pero oye esto en voz baja: esas lesiones no son solo veneno de muelle. Alguien resecó exactamente cuatro horas de memoria sobre Clara. Habla con Mercer.",
        "es_tts": "Vías estables... pero oye esto en voz baja: esas lesiones no son solo veneno de muelle. Alguien resecó exactamente cuatro horas de memoria sobre Clara. Habla con Mercer.",
        "en_sub": "Pathways stable... but keep your voice low: those lesions aren't street toxin alone. Someone cleanly excised four hours of memory tied to Clara. Step inside to Mercer.",
        "en_tts": "Pathways stable, but keep your voice low, those lesions are not street toxin alone. Someone cleanly excised four hours of memory tied to Clara. Step inside to Mercer.",
    },
    {
        "id": "dc_a1_mercer_offer",
        "speaker": "mercer",
        "es_sub": "Pulso firme al fin, muchacho. Mi fideicomiso ya saldó la factura de Koga. Un trabajo cableado en la bóveda subterránea de Sensora, un cartucho ROM y quedas libre.",
        "es_tts": "Pulso firme al fin, muchacho. Mi fideicomiso ya saldó la factura de Koga. Un trabajo cableado en la bóveda subterránea de Sensora, un cartucho rom y quedas libre.",
        "en_sub": "Steady hands at last, son. My trust cleared Koga's surgical ledger. One hardwired run inside the subterranean Sensora vault, one ROM cartridge, and your slate turns clean.",
        "en_tts": "Steady hands at last, son. My trust cleared Koga's surgical ledger. One hardwired run inside the subterranean Sensora vault, one rom cartridge, and your slate turns clean.",
    },
    {
        "id": "dc_a1_zero_ask_patron",
        "speaker": "v",
        "es_sub": "¿Quién firma el fideicomiso de Ginebra que paga una cirugía tan cara?",
        "es_tts": "¿Quién firma el fideicomiso de Ginebra que paga una cirugía tan cara?",
        "en_sub": "Who owns the Geneva blind trust bankrolling a nerve rebuild this expensive?",
        "en_tts": "Who owns the Geneva blind trust bankrolling a nerve rebuild this expensive?",
    },
    {
        "id": "dc_a1_mercer_ans_patron",
        "speaker": "mercer",
        "es_sub": "Alguien que necesita operadores invisibles sin móvil ni rastro inalámbrico en el año 2077. Extrae el cartucho de Hex en Sensora y la factura desaparece.",
        "es_tts": "Alguien que necesita operadores invisibles sin móvil ni rastro inalámbrico en el año dos mil setenta y siete. Extrae el cartucho de Hex en Sensora y la factura desaparece.",
        "en_sub": "Someone requiring invisible operators with zero wireless footprint in twenty seventy-seven. Pull the Hex cartridge from Sensora and the ledger burns.",
        "en_tts": "Someone requiring invisible operators with zero wireless footprint in twenty seventy-seven. Pull the Hex cartridge from Sensora and the ledger burns.",
    },
    {
        "id": "dc_a1_zero_ask_cut",
        "speaker": "v",
        "es_sub": "Koga halló cortes quirúrgicos junto a la toxina. ¿Tu patrón ordenó amputar esas cuatro horas?",
        "es_tts": "Koga halló cortes quirúrgicos junto a la toxina. ¿Tu patrón ordenó amputar esas cuatro horas?",
        "en_sub": "Koga found surgical memory cuts alongside the toxin. Did your patron order that too?",
        "en_tts": "Koga found surgical memory cuts alongside the toxin. Did your patron order that too?",
    },
    {
        "id": "dc_a1_mercer_ans_cut",
        "speaker": "mercer",
        "es_sub": "Demasiada memoria para alguien que ayer no sostenía un cable, Cero. Te contratamos para abrir cerraduras físicas, no para abrir archivos sellados. Decide ya.",
        "es_tts": "Demasiada memoria para alguien que ayer no sostenía un cable, Cero. Te contratamos para abrir cerraduras físicas, no para abrir archivos sellados. Decide ya.",
        "en_sub": "Too many questions for a man who couldn't hold a jack yesterday, Zero. We hired wire specialists, not archival ghosts. Make your choice.",
        "en_tts": "Too many questions for a man who could not hold a jack yesterday, Zero. We hired wire specialists, not archival ghosts. Make your choice.",
    },
    {
        "id": "dc_a1_zero_deal_accept",
        "speaker": "v",
        "es_sub": "Trato hecho. Mantén mi parte limpia y prepara el enlace hacia Sensora.",
        "es_tts": "Trato hecho. Mantén mi parte limpia y prepara el enlace hacia Sensora.",
        "en_sub": "Deal. Keep my cut clean and lock Rime onto the Sensora wire.",
        "en_tts": "Deal. Keep my cut clean and lock Rime onto the Sensora wire.",
    },
    {
        "id": "dc_a1_zero_deal_skeptic",
        "speaker": "v",
        "es_sub": "Haré el golpe a Sensora, pero por respuestas sobre Clara, no porque me fíe de ti.",
        "es_tts": "Haré el golpe a Sensora, pero por respuestas sobre Clara, no porque me fíe de ti.",
        "en_sub": "I'll run the Sensora wire—not because I trust your leash, but for answers on Clara.",
        "en_tts": "I will run the Sensora wire, not because I trust your leash, but for answers on Clara.",
    },
    {
        "id": "dc_a1_mercer_seal",
        "speaker": "mercer",
        "es_sub": "Cerrado. Toma la cinta magnética de acceso. Sable cubrirá tu entrada por conmutador SimStim. Verifica tus electrodos en la consola clínica antes de volver a Kabuki.",
        "es_tts": "Cerrado. Toma la cinta magnética de acceso. Sable cubrirá tu entrada por conmutador simstim. Verifica tus electrodos en la consola clínica antes de volver a Kabuki.",
        "en_sub": "Settled. Take the access magtape. Sable will ride your SimStim switch when we move next. Test your repaired electrodes on the clinic deck before jacking back to Kabuki.",
        "en_tts": "Settled. Take the access magtape. Sable will ride your simstim switch when we move next. Test your repaired electrodes on the clinic deck before jacking back to Kabuki.",
    },
    {
        "id": "dc_a1_rime_electrode_ok",
        "speaker": "rime",
        "es_sub": "Ciento por ciento de ancho de banda sináptico sin pérdidas térmicas. La ruta hacia la Pirámide Sensora queda armada, Cero. Regresa a Kabuki cuando estés listo.",
        "es_tts": "Ciento por ciento de ancho de banda sináptico sin pérdidas térmicas. La ruta hacia la Pirámide Sensora queda armada, Cero. Regresa a Kabuki cuando estés listo.",
        "en_sub": "One hundred percent synaptic bandwidth with zero thermal bleed. The Sensora wire vector is armed, Zero. Unplug back to Kabuki whenever you're ready.",
        "en_tts": "One hundred percent synaptic bandwidth with zero thermal bleed. The Sensora wire vector is armed, Zero. Unplug back to Kabuki whenever you are ready.",
    },
    # --- Narrador Noir en Primera Persona (V en Kabuki + Cero en Dársena Gris) ---
    {
        "id": "dc_narr_p0_bridge",
        "speaker": "v",
        "es_sub": "Un sarcófago magnético de 1986 bajo este puente de Kabuki. Guarda la cinta neuronal de Vance «Cero» Kovacs en un octubre de 1984 aislado de la Red... y antes de enchufarte puedes leer sus expedientes en el terminal CRT para saber quién era él y qué pasó con Clara.",
        "es_tts": "Un sarcófago magnético de mil novecientos ochenta y seis bajo este puente de Kabuki. Guarda la cinta neuronal de Vance Cero Kovacs en un octubre de mil novecientos ochenta y cuatro aislado de la Red... y antes de enchufarte puedes leer sus expedientes en el terminal ce erre te para saber quién era él y qué pasó con Clara.",
        "en_sub": "A 1986 magnetic tape sarcophagus buried under this Kabuki bridge. It holds the neural reel of Vance 'Zero' Kovacs back in an off-grid October 1984... and you can pull his CRT archive files right on this terminal before you jack in to learn who he was and what happened to Clara.",
        "en_tts": "A nineteen eighty-six magnetic tape sarcophagus buried under this Kabuki bridge. It holds the neural reel of Vance Zero Kovacs back in an off-grid October nineteen eighty-four... and you can pull his see ar tee archive files right on this terminal before you jack in to learn who he was and what happened to Clara.",
    },
    {
        "id": "dc_narr_a1_alley",
        "speaker": "v",
        "es_sub": "Vuelvo a la piel grabada de Cero en esta lluvia sin cobertura ni red inalámbrica. Desde que desapareció Clara y me abrasaron las sinapsis, Escarcha es el único que mueve las líneas fijas de cobre en Dársena Gris.",
        "es_tts": "Vuelvo a la piel grabada de Cero en esta lluvia sin cobertura ni red inalámbrica. Desde que desapareció Clara y me abrasaron las sinapsis, Escarcha es el único que mueve las líneas fijas de cobre en Dársena Gris.",
        "en_sub": "Stepping back into Zero's recorded skin beneath this off-grid rain. Ever since Clara vanished and my synapses burned out, Rime is the only voice left routing copper switches through Grey Dock.",
        "en_tts": "Stepping back into Zero's recorded skin beneath this off-grid rain. Ever since Clara vanished and my synapses burned out, Rime is the only voice left routing copper switches through Grey Dock.",
    },
    {
        "id": "dc_narr_a1_bar",
        "speaker": "v",
        "es_sub": "El Faro Roto huele a tabaco barato, ozono y lubricante viejo. Vasko aguanta tras la barra para filtrar desconocidos... si Escarcha me mandó cruzar esta puerta, aquí dentro esperan el contacto y la llave del patio.",
        "es_tts": "El Faro Roto huele a tabaco barato, ozono y lubricante viejo. Vasko aguanta tras la barra para filtrar desconocidos. Si Escarcha me mandó cruzar esta puerta, aquí dentro esperan el contacto y la llave del patio.",
        "en_sub": "The Broken Beacon reeks of cheap smoke, ozone, and old machine oil. Vasko holds the counter to screen strangers... if Rime routed me through that door, both Mercer's courier and our way out are waiting inside.",
        "en_tts": "The Broken Beacon reeks of cheap smoke, ozone, and old machine oil. Vasko holds the counter to screen strangers. If Rime routed me through that door, both Mercer's courier and our way out are waiting inside.",
    },
    {
        "id": "dc_narr_a1_yard",
        "speaker": "v",
        "es_sub": "El patio trasero entre el bar y la clínica clandestina del doctor Koga. Los perros armados de Mercer bloquean la puerta metálica del fondo... Puedo puentear la caja de registro eléctrica de cobre junto al muro o abrirme paso a tiros.",
        "es_tts": "El patio trasero entre el bar y la clínica clandestina del doctor Koga. Los perros armados de Mercer bloquean la puerta metálica del fondo. Puedo puentear la caja de registro eléctrica de cobre junto al muro o abrirme paso a tiros.",
        "en_sub": "The freight yard between the bar and Dr. Koga's backroom clinic. Mercer's hired guns guard that steel door ahead... I can short the copper breaker box right beside this wall, or clear the yard with iron.",
        "en_tts": "The freight yard between the bar and Doctor Koga's backroom clinic. Mercer's hired guns guard that steel door ahead. I can short the copper breaker box right beside this wall, or clear the yard with iron.",
    },
    {
        "id": "dc_narr_a1_clinic",
        "speaker": "v",
        "es_sub": "Acero frío, nitrógeno líquido y olor a antiséptico. Al fin la mesa de Koga... Alguien está pagando una fortuna por recomponer mis nervios cableados, y pronto sabré qué exige a cambio el Coronel Mercer.",
        "es_tts": "Acero frío, nitrógeno líquido y olor a antiséptico. Al fin la mesa de Koga. Alguien está pagando una fortuna por recomponer mis nervios cableados, y pronto sabré qué exige a cambio el Coronel Mercer.",
        "en_sub": "Cold surgical steel, liquid nitrogen, and sharp antiseptic. Made it to Koga's table... Somebody is dumping a fortune to rebuild my hardwired nerves, and Colonel Mercer is about to name the price.",
        "en_tts": "Cold surgical steel, liquid nitrogen, and sharp antiseptic. Made it to Koga's table. Somebody is dumping a fortune to rebuild my hardwired nerves, and Colonel Mercer is about to name the price.",
    },
    {
        "id": "dc_narr_a1_outro",
        "speaker": "v",
        "es_sub": "Otro compartimento del sarcófago acaba de abrirse en Kabuki... Ahora encaja todo: la toxina de Cero escondía cuatro horas arrancadas sobre Clara, y Mercer lo compró para asaltar por cable la bóveda de Sensora en busca de su mentor Hex.",
        "es_tts": "Otro compartimento del sarcófago acaba de abrirse en Kabuki. Ahora encaja todo: la toxina de Cero escondía cuatro horas arrancadas sobre Clara, y Mercer lo compró para asaltar por cable la bóveda de Sensora en busca de su mentor Hex.",
        "en_sub": "Another physical locker just unlatched inside the Kabuki sarcophagus... Now the pieces click: Zero's nerve burnout hid four excised hours tied to Clara, and Mercer bought him for a hardwired raid on Sensora's vault to pull his mentor Hex.",
        "en_tts": "Another physical locker just unlatched inside the Kabuki sarcophagus. Now the pieces click: Zero's nerve burnout hid four excised hours tied to Clara, and Mercer bought him for a hardwired raid on Sensora's vault to pull his mentor Hex.",
    },
    {
        "id": "dc_narr_p0_coffin44",
        "speaker": "v",
        "es_sub": "Catorce días de deuda en Ataúd 44, los nervios dorsales quemados con toxina y una nota térmica doblada bajo el monitor... Alguien no solo borró la carrera de Cero en 1984: desplazó la frecuencia de Clara antes de que desapareciera.",
        "es_tts": "Catorce días de deuda en Ataúd cuarenta y cuatro, los nervios dorsales quemados con toxina y una nota térmica doblada bajo el monitor... Alguien no solo borró la carrera de Cero en mil novecientos ochenta y cuatro: desplazó la frecuencia de Clara antes de que desapareciera.",
        "en_sub": "Fourteen days past due in Coffin 44, dorsal nerves scarred with mycotoxin, and a thermal slip folded under the glass... Whoever burned Zero out in 1984 didn't just kill his career—they shifted Clara's frequency right before she vanished.",
        "en_tts": "Fourteen days past due in Coffin forty-four, dorsal nerves scarred with mycotoxin, and a thermal slip folded under the glass... Whoever burned Zero out in nineteen eighty-four didn't just kill his career—they shifted Clara's frequency right before she vanished.",
    },
    {
        "id": "dc_narr_p0_grid_after",
        "speaker": "v",
        "es_sub": "La matriz analógica acaba de responder, pero sin la Red moderna cada señal suena más fría y real. Ahí fuera, bajo la lluvia de Dársena Gris, Escarcha espera en esa cabina telefónica como un fantasma en cinta magnética.",
        "es_tts": "La matriz analógica acaba de responder, pero sin la Red moderna cada señal suena más fría y real. Ahí fuera, bajo la lluvia de Dársena Gris, Escarcha espera en esa cabina telefónica como un fantasma en cinta magnética.",
        "en_sub": "The analog matrix just locked in, yet without a modern Net every signal feels colder and closer to the bone. Outside under Grey Dock's acid rain, Rime is waiting at that waterfront payphone like a ghost riding magnetic tape.",
        "en_tts": "The analog matrix just locked in, yet without a modern Net every signal feels colder and closer to the bone. Outside under Grey Dock's acid rain, Rime is waiting at that waterfront payphone like a ghost riding magnetic tape.",
    },
    {
        "id": "dc_narr_a1_after_sable",
        "speaker": "v",
        "es_sub": "Sable no dispara si no se lo ordenan, pero bajo ese abrigo llevaba el mismo código de carga aérea que usaba Clara antes de esfumarse. En Dársena Gris todo el mundo vende favores manchados de sangre vieja.",
        "es_tts": "Sable no dispara si no se lo ordenan, pero bajo ese abrigo llevaba el mismo código de carga aérea que usaba Clara antes de esfumarse. En Dársena Gris todo el mundo vende favores manchados de sangre vieja.",
        "en_sub": "Sable doesn't draw unless ordered, yet tucked inside her coat sat the exact air-freight manifest code Clara used before she disappeared. Down in Grey Dock, every clean favor smells like old blood.",
        "en_tts": "Sable doesn't draw unless ordered, yet tucked inside her coat sat the exact air-freight manifest code Clara used before she disappeared. Down in Grey Dock, every clean favor smells like old blood.",
    },
    {
        "id": "dc_narr_a1_yard_after",
        "speaker": "v",
        "es_sub": "Goro no cobraba deudas de barra: alguien del antiguo sindicato sabía que Cero iba al quirófano del doctor Koga y temía que volviera a recordar lo que le arrancaron de la cabeza.",
        "es_tts": "Goro no cobraba deudas de barra: alguien del antiguo sindicato sabía que Cero iba al quirófano del doctor Koga y temía que volviera a recordar lo que le arrancaron de la cabeza.",
        "en_sub": "Goro wasn't collecting bar scrip—somebody inside Zero's old syndicate caught wind he was walking into Doctor Koga's bay, and feared what he might remember once his head cleared.",
        "en_tts": "Goro wasn't collecting bar scrip—somebody inside Zero's old syndicate caught wind he was walking into Doctor Koga's bay, and feared what he might remember once his head cleared.",
    },
    {
        "id": "dc_narr_a1_after_surgery",
        "speaker": "v",
        "es_sub": "Placas de grafeno sobre nervios quemados... y un hueco quirúrgico de cuatro horas exactas alrededor de la última noche de Clara. Mercer no compró la curación de Cero por piedad: compró un cable humano con fecha de caducidad.",
        "es_tts": "Placas de grafeno sobre nervios quemados... y un hueco quirúrgico de cuatro horas exactas alrededor de la última noche de Clara. Mercer no compró la curación de Cero por piedad: compró un cable humano con fecha de caducidad.",
        "en_sub": "Graphene bridges wired across burned nerves... and a surgical four-hour void around Clara's final night. Mercer didn't pay to heal Zero out of mercy—he bought himself a human fuse with an expiration clock.",
        "en_tts": "Graphene bridges wired across burned nerves... and a surgical four-hour void around Clara's final night. Mercer didn't pay to heal Zero out of mercy—he bought himself a human fuse with an expiration clock.",
    },
    {
        "id": "dc_narr_a1_mercer_room",
        "speaker": "v",
        "es_sub": "Detrás del acero de Koga esperaba esta cámara sin ventanas. Si Mercer está dispuesto a revelar su objetivo tras la Pirámide Sensora, es porque el rastro de Hex... y quizá el de Clara, terminan detrás de la misma puerta.",
        "es_tts": "Detrás del acero de Koga esperaba esta cámara sin ventanas. Si Mercer está dispuesto a revelar su objetivo tras la Pirámide Sensora, es porque el rastro de Hex... y quizá el de Clara, terminan detrás de la misma puerta.",
        "en_sub": "Behind Koga's steel sits a dead room without windows. If Mercer is finally putting the Sensora Pyramid on the table, it's because Hex's trail—and maybe Clara's—end behind the exact same vault door.",
        "en_tts": "Behind Koga's steel sits a dead room without windows. If Mercer is finally putting the Sensora Pyramid on the table, it's because Hex's trail—and maybe Clara's—end behind the exact same vault door.",
    },
    # ------------------------------------------------------------------
    # Acto II — La Pirámide Sensora (Control Técnico, SimStim, Cámaras, Hex ROM y Giro #1)
    # ------------------------------------------------------------------
    {
        "id": "dc_a2_sable_ctrl_01",
        "speaker": "sable",
        "es_sub": "Ya estamos dentro del blindaje de cobre de Sensora. Aquí abajo ni un satélite ni una holollamada atraviesan los muros. La galería de la bóveda queda justo debajo de esta sala técnica.",
        "es_tts": "Ya estamos dentro del blindaje de cobre de Sensora. Aquí abajo ni un satélite ni una holollamada atraviesan los muros. La galería de la bóveda queda justo debajo de esta sala técnica.",
        "en_sub": "We made it past Sensora's outer copper shell. Down here zero wireless signals or holocalls penetrate the concrete. The cryogenic vault gallery sits directly beneath this technical floor.",
        "en_tts": "We made it past Sensora's outer copper shell. Down here zero wireless signals or holocalls penetrate the concrete. The cryogenic vault gallery sits directly beneath this technical floor.",
    },
    {
        "id": "dc_a2_zero_ask_simstim",
        "speaker": "v",
        "es_sub": "¿Cómo enlazamos el conmutador SimStim bajo todo este blindaje de cobre?",
        "es_tts": "¿Cómo enlazamos el conmutador SimStim bajo todo este blindaje de cobre?",
        "en_sub": "How are we running the SimStim switch under all this copper shielding?",
        "en_tts": "How are we running the SimStim switch under all this copper shielding?",
    },
    {
        "id": "dc_a2_sable_ctrl_plan",
        "speaker": "sable",
        "es_sub": "Por cable coaxial tendido en la pared de servicio. Si enchufas el conmutador en esa consola verás mi telemetría óptica y podrás barrer las cámaras CCTV antes de tumbar la torreta.",
        "es_tts": "Por cable coaxial tendido en la pared de servicio. Si enchufas el conmutador en esa consola verás mi telemetría óptica y podrás barrer las cámaras ce ce te uve antes de tumbar la torreta.",
        "en_sub": "Over the shielded coax trunk spliced behind this service wall. Flip the console switch and you ride my optic telemetry while sweeping closed-circuit cameras before cutting the corridor turret.",
        "en_tts": "Over the shielded coax trunk spliced behind this service wall. Flip the console switch and you ride my optic telemetry while sweeping closed-circuit cameras before cutting the corridor turret.",
    },
    {
        "id": "dc_a2_zero_start_op",
        "speaker": "v",
        "es_sub": "Baja hacia la esclusa del vestíbulo; yo limpio el pasillo por cable.",
        "es_tts": "Baja hacia la esclusa del vestíbulo; yo limpio el pasillo por cable.",
        "en_sub": "Get down to the hall airlock—I'll clear the corridor on the wire.",
        "en_tts": "Get down to the hall airlock—I'll clear the corridor on the wire.",
    },
    {
        "id": "dc_a2_sable_ctrl_go",
        "speaker": "sable",
        "es_sub": "De acuerdo. Conéctate a la consola de pared, activa el enlace SimStim, comprueba la galería en circuito cerrado y abre mi esclusa en cuanto caiga la torreta.",
        "es_tts": "De acuerdo. Conéctate a la consola de pared, activa el enlace SimStim, comprueba la galería en circuito cerrado y abre mi esclusa en cuanto caiga la torreta.",
        "en_sub": "Copy. Jack into the wall console, flip my SimStim switch live, sweep the lower hall over closed circuit, and pop the airlock once the turret goes dark.",
        "en_tts": "Copy. Jack into the wall console, flip my SimStim switch live, sweep the lower hall over closed circuit, and pop the airlock once the turret goes dark.",
    },
    {
        "id": "dc_a2_rime_wire_ready",
        "speaker": "rime",
        "es_sub": "Línea coaxial de la sala técnica estabilizada, Cero. Ya puedes alternar entre el canal SimStim de Sable y las cámaras en cadena de la galería inferior.",
        "es_tts": "Línea coaxial de la sala técnica estabilizada, Cero. Ya puedes alternar entre el canal SimStim de Sable y las cámaras en cadena de la galería inferior.",
        "en_sub": "Control room coax stabilized, Zero. You can switch straight between Sable's SimStim telemetry and the chained CCTV cameras watching the lower corridor.",
        "en_tts": "Control room coax stabilized, Zero. You can switch straight between Sable's SimStim telemetry and the chained closed circuit cameras watching the lower corridor.",
    },
    {
        "id": "dc_a2_sable_simstim_cam",
        "speaker": "sable",
        "es_sub": "Canal SimStim limpio, Cero. Tengo a tiro visual a dos guardias de la División Ginebra junto a la torreta del centro; apaga esa torreta desde el puerto antes de bajar.",
        "es_tts": "Canal SimStim limpio, Cero. Tengo a tiro visual a dos guardias de la División Ginebra junto a la torreta del centro; apaga esa torreta desde el puerto antes de bajar.",
        "en_sub": "SimStim carrier locked clean, Zero. I see two Geneva Division guards holding near the center turret—kill that turret power from your wall console before we drop in.",
        "en_tts": "SimStim carrier locked clean, Zero. I see two Geneva Division guards holding near the center turret—kill that turret power from your wall console before we drop in.",
    },
    {
        "id": "dc_a2_rime_turret_down",
        "speaker": "rime",
        "es_sub": "Pulso Kuang-0 entregado por cobre sin pérdidas. Torreta desconectada y llave magnética de la esclusa inferior liberada.",
        "es_tts": "Pulso Kuang cero entregado por cobre sin pérdidas. Torreta desconectada y llave magnética de la esclusa inferior liberada.",
        "en_sub": "Kuang-0 pulse delivered across copper wire with zero bleed. Corridor turret offline and the lower hall airlock keycard latch is released.",
        "en_tts": "Kuang zero pulse delivered across copper wire with zero bleed. Corridor turret offline and the lower hall airlock keycard latch is released.",
    },
    {
        "id": "dc_a2_sable_simstim_clear",
        "speaker": "sable",
        "es_sub": "La torreta acaba de morir bajo mis pies. Cruza la esclusa y baja a la galería conmigo; limpiemos a esa patrulla y entremos en la cámara criogénica.",
        "es_tts": "La torreta acaba de morir bajo mis pies. Cruza la esclusa y baja a la galería conmigo; limpiemos a esa patrulla y entremos en la cámara criogénica.",
        "en_sub": "The turret just died beneath my boots. Step through the airlock down into the hall—let's drop that patrol and crack the cryo vault bulkhead.",
        "en_tts": "The turret just died beneath my boots. Step through the airlock down into the hall—let's drop that patrol and crack the cryo vault bulkhead.",
    },
    {
        "id": "dc_a2_geneva_hall_bark",
        "speaker": "geneva",
        "es_sub": "¡Intrusión cableada en el subnivel de seguridad! Unidades de Ginebra, abran fuego y sellen el paso hacia la bóveda.",
        "es_tts": "¡Intrusión cableada en el subnivel de seguridad! Unidades de Ginebra, abran fuego y sellen el paso hacia la bóveda.",
        "en_sub": "Hardwired intrusion inside security sub-level! Geneva teams, open fire and lock down the vault corridor!",
        "en_tts": "Hardwired intrusion inside security sub-level! Geneva teams, open fire and lock down the vault corridor!",
    },
    {
        "id": "dc_a2_sable_vault_ready",
        "speaker": "sable",
        "es_sub": "Patrulla eliminada. Ahí delante espera la cámara criogénica de Sensora. Saca el cartucho ROM del pedestal y enchúfalo en la consola del lado sur.",
        "es_tts": "Patrulla eliminada. Ahí delante espera la cámara criogénica de Sensora. Saca el cartucho rom del pedestal y enchúfalo en la consola del lado sur.",
        "en_sub": "Patrol down. Right past that bulkhead sits Sensora's cryogenic chamber. Pull the ROM cartridge off the central pedestal and wire it into the deck beside it.",
        "en_tts": "Patrol down. Right past that bulkhead sits Sensora's cryogenic chamber. Pull the rom cartridge off the central pedestal and wire it into the deck beside it.",
    },
    {
        "id": "dc_a2_hex_wake_01",
        "speaker": "hex",
        "es_sub": "¿Qué demonios...? ¿Vance? Hijo de perra, ¿sigues respirando después de que te frieran la médula? Mira que venir a despertarme dentro de un frigorífico corporativo.",
        "es_tts": "¿Qué demonios...? ¿Vance? Hijo de perra, ¿sigues respirando después de que te frieran la médula? Mira que venir a despertarme dentro de un frigorífico corporativo.",
        "en_sub": "What the hell...? Vance? You stubborn bastard, you're still breathing after they cooked your spine? Leave it to you to wake me up inside a corporate icebox.",
        "en_tts": "What the hell...? Vance? You stubborn bastard, you're still breathing after they cooked your spine? Leave it to you to wake me up inside a corporate icebox.",
    },
    {
        "id": "dc_a2_zero_ask_curse",
        "speaker": "v",
        "es_sub": "Hex... ¿de verdad sigues consciente dentro de este cartucho?",
        "es_tts": "Hex... ¿de verdad sigues consciente dentro de este cartucho?",
        "en_sub": "Hex... you actually survived in read-only silicon?",
        "en_tts": "Hex... you actually survived in read-only silicon?",
    },
    {
        "id": "dc_a2_hex_ans_curse",
        "speaker": "hex",
        "es_sub": "Si llamas vivir a congelarte entre corte y corte sin poder formar un solo recuerdo nuevo, sí. Escúchame bien: si quieres que abra puertas en órbita, júrame primero que me borrarás al terminar.",
        "es_tts": "Si llamas vivir a congelarte entre corte y corte sin poder formar un solo recuerdo nuevo, sí. Escúchame bien: si quieres que abra puertas en órbita, júrame primero que me borrarás al terminar.",
        "en_sub": "If freezing dead between power cycles with zero writable memory counts as living, sure. Listen closely: if you want orbital locks cracked, swear right now you'll wipe me clean when we finish.",
        "en_tts": "If freezing dead between power cycles with zero writable memory counts as living, sure. Listen closely: if you want orbital locks cracked, swear right now you'll wipe me clean when we finish.",
    },
    {
        "id": "dc_a2_zero_ask_twist",
        "speaker": "v",
        "es_sub": "Koga vio un corte limpio de cuatro horas en mi cabeza... cruza tu archivo médico aquí: ¿qué me arrancó División Ginebra?",
        "es_tts": "Koga vio un corte limpio de cuatro horas en mi cabeza... cruza tu archivo médico aquí: ¿qué me arrancó División Ginebra?",
        "en_sub": "Koga found four surgically missing hours in my cortex... cross-check the vault logs: what did Geneva cut out?",
        "en_tts": "Koga found four surgically missing hours in my cortex... cross-check the vault logs: what did Geneva cut out?",
    },
    {
        "id": "dc_a2_hex_ans_twist",
        "speaker": "hex",
        "es_sub": "Maldito Mercer... Mira la fecha: tu toxina no fue cosa de traficantes. Rozaste un bus secreto de Mnemos hace un año, y usaron esa amputación como cortafuegos biológico para borrar a Clara... La enviaron arriba, a Villa Marfil.",
        "es_tts": "Maldito Mercer... Mira la fecha: tu toxina no fue cosa de traficantes. Rozaste un bus secreto de Mnemos hace un año, y usaron esa amputación como cortafuegos biológico para borrar a Clara... La enviaron arriba, a Villa Marfil.",
        "en_sub": "Damn Mercer to hell... Look at these timestamps: your nerve burn wasn't street payback. You brushed an orbital Mnemos bus a year ago, and they carved four hours out as a biological firewall to bury Clara's route to Ivory Villa.",
        "en_tts": "Damn Mercer to hell... Look at these timestamps: your nerve burn wasn't street payback. You brushed an orbital Mnemos bus a year ago, and they carved four hours out as a biological firewall to bury Clara's route to Ivory Villa.",
    },
    {
        "id": "dc_a2_zero_promise_burn",
        "speaker": "v",
        "es_sub": "Juro que borraré tu cartucho al acabar. Corto la corriente y te llevo.",
        "es_tts": "Juro que borraré tu cartucho al acabar. Corto la corriente y te llevo.",
        "en_sub": "I swear I'll burn your ROM when this ends. Cutting the vault bus now.",
        "en_tts": "I swear I'll burn your rom when this ends. Cutting the vault bus now.",
    },
    {
        "id": "dc_a2_hex_signoff",
        "speaker": "hex",
        "es_sub": "Así me gusta, chico. Nos vemos en órbita cuando vuelvas a darme corriente... y ten cuidado con esa IA que te habla desde la cabina.",
        "es_tts": "Así me gusta, chico. Nos vemos en órbita cuando vuelvas a darme corriente... y ten cuidado con esa i a que te habla desde la cabina.",
        "en_sub": "That's the kid I trained. Catch you up on the orbital deck when you flip juice back onto my pins... and watch your back around that voice in your phone booths.",
        "en_tts": "That's the kid I trained. Catch you up on the orbital deck when you flip juice back onto my pins... and watch your back around that voice in your phone booths.",
    },
    {
        "id": "dc_a2_geneva_purge_bark",
        "speaker": "geneva",
        "es_sub": "¡Extracción confirmada del constructo cero! Escuadrón de purga en cámara: ejecuten a los intrusos antes de que alcancen el conducto.",
        "es_tts": "¡Extracción confirmada del constructo cero! Escuadrón de purga en cámara: ejecuten a los intrusos antes de que alcancen el conducto.",
        "en_sub": "Zero construct breach confirmed! Purge detail inside the cryo chamber—terminate all intruders before they reach the extraction conduit!",
        "en_tts": "Zero construct breach confirmed! Purge detail inside the cryo chamber—terminate all intruders before they reach the extraction conduit!",
    },
    {
        "id": "dc_a2_sable_vault_warn",
        "speaker": "sable",
        "es_sub": "¡Alarma general en la bóveda! Equipo de purga de Ginebra entrando por el puente norte. Cubre el conducto de extracción hasta tumbarlos.",
        "es_tts": "¡Alarma general en la bóveda! Equipo de purga de Ginebra entrando por el puente norte. Cubre el conducto de extracción hasta tumbarlos.",
        "en_sub": "Cryo vault alarm tripped! Geneva purge team pushing in off the north bridge—drop them before you jack out at the conduit!",
        "en_tts": "Cryo vault alarm tripped! Geneva purge team pushing in off the north bridge—drop them before you jack out at the conduit!",
    },
    {
        "id": "dc_a2_sable_escape_ok",
        "speaker": "sable",
        "es_sub": "Bóveda limpia. Guarda ese cartucho frío en el abrigo y sal por el conducto de extracción antes de que Ginebra inunde la planta con gas.",
        "es_tts": "Bóveda limpia. Guarda ese cartucho frío en el abrigo y sal por el conducto de extracción antes de que Ginebra inunde la planta con gas.",
        "en_sub": "Chamber's clean. Pocket that cold cartridge and hit the extraction conduit before Geneva vents the sub-level!",
        "en_tts": "Chamber's clean. Pocket that cold cartridge and hit the extraction conduit before Geneva vents the sub-level!",
    },
    # --- Monólogos del Protagonista (V) — Acto II ---
    {
        "id": "dc_narr_a2_entry",
        "speaker": "v",
        "es_sub": "La pista dos de la cinta 1986-X cae directa bajo el blindaje de la Pirámide Sensora. Silencio absoluto, olor a ozono y muros de cobre pensados para ahogar cualquier señal inalámbrica de 2077.",
        "es_tts": "La pista dos de la cinta mil novecientos ochenta y seis equis cae directa bajo el blindaje de la Pirámide Sensora. Silencio absoluto, olor a ozono y muros de cobre pensados para ahogar cualquier señal inalámbrica de dos mil setenta y siete.",
        "en_sub": "Reel two on the 1986-X sarcophagus drops straight beneath the Sensora Pyramid's armor. Dead copper silence, ozone chill, and shielding built to kill every wireless frequency from 2077.",
        "en_tts": "Reel two on the nineteen eighty-six X sarcophagus drops straight beneath the Sensora Pyramid's armor. Dead copper silence, ozone chill, and shielding built to kill every wireless frequency from twenty seventy-seven.",
    },
    {
        "id": "dc_narr_a2_simstim",
        "speaker": "v",
        "es_sub": "El conmutador SimStim hace clic en la muñeca y de pronto comparto el pulso helado de Sable y el zumbido de las cámaras en circuito cerrado. Nada de nube ni trucos fáciles: aquí solo manda el cobre.",
        "es_tts": "El conmutador SimStim hace clic en la muñeca y de pronto comparto el pulso helado de Sable y el zumbido de las cámaras en circuito cerrado. Nada de nube ni trucos fáciles: aquí solo manda el cobre.",
        "en_sub": "The SimStim switch snaps shut and suddenly I'm riding Sable's icy pulse alongside closed-circuit camera hum. No cloud shortcuts—down here, copper cable is the only law.",
        "en_tts": "The SimStim switch snaps shut and suddenly I'm riding Sable's icy pulse alongside closed-circuit camera hum. No cloud shortcuts—down here, copper cable is the only law.",
    },
    {
        "id": "dc_narr_a2_hall",
        "speaker": "v",
        "es_sub": "Un piso más abajo esperan los hombres de la División Ginebra y el zumbido muerto de la torreta recién apagada. Cero tenía las manos listas... pero sin su vieja red cada paso cuesta sangre.",
        "es_tts": "Un piso más abajo esperan los hombres de la División Ginebra y el zumbido muerto de la torreta recién apagada. Cero tenía las manos listas... pero sin su vieja red cada paso cuesta sangre.",
        "en_sub": "One floor down wait Geneva Division gunmen and the dead whine of an overloaded corridor turret. Zero got his nerve pathways back, yet without his old net every hallway still bleeds.",
        "en_tts": "One floor down wait Geneva Division gunmen and the dead whine of an overloaded corridor turret. Zero got his nerve pathways back, yet without his old net every hallway still bleeds.",
    },
    {
        "id": "dc_narr_a2_vault",
        "speaker": "v",
        "es_sub": "La cámara criogénica de Sensora. Entre columnas de vapor frío descansa el último vestigio de Elias «Hex» Ward: un hombre reducido a silicio de solo lectura que solo despierta cuando alguien le enchufa corriente.",
        "es_tts": "La cámara criogénica de Sensora. Entre columnas de vapor frío descansa el último vestigio de Elias Hex Ward: un hombre reducido a silicio de solo lectura que solo despierta cuando alguien le enchufa corriente.",
        "en_sub": "Sensora's cryogenic core. Hanging inside mist columns sits all that remains of Elias 'Hex' Ward—a man locked inside read-only silicon who only wakes when somebody forces juice across his pins.",
        "en_tts": "Sensora's cryogenic core. Hanging inside mist columns sits all that remains of Elias Hex Ward—a man locked inside read-only silicon who only wakes when somebody forces juice across his pins.",
    },
    {
        "id": "dc_narr_a2_twist",
        "speaker": "v",
        "es_sub": "Cuatro horas borradas como cortafuegos biológico, y el nombre de Clara en un vuelo rumbo a la Aguja Solsticio... Mercer, Escarcha y División Ginebra esconden algo mucho más grande arriba en órbita.",
        "es_tts": "Cuatro horas borradas como cortafuegos biológico, y el nombre de Clara en un vuelo rumbo a la Aguja Solsticio... Mercer, Escarcha y División Ginebra esconden algo mucho más grande arriba en órbita.",
        "en_sub": "Four hours amputated as a biological firewall, and Clara's call-sign stamped on an orbital shuttle toward Solstice Spire... Mercer, Rime, and Geneva Division are all hiding something upstairs.",
        "en_tts": "Four hours amputated as a biological firewall, and Clara's call-sign stamped on an orbital shuttle toward Solstice Spire... Mercer, Rime, and Geneva Division are all hiding something upstairs.",
    },
    {
        "id": "dc_narr_a2_outro",
        "speaker": "v",
        "es_sub": "El segundo compartimento de Kabuki acaba de ceder bajo el puente. Con el cartucho de Hex asegurado y su rifle en mis manos, solo queda un destino para la próxima cinta: subir a la Aguja Solsticio y entrar en Villa Marfil.",
        "es_tts": "El segundo compartimento de Kabuki acaba de ceder bajo el puente. Con el cartucho de Hex asegurado y su rifle en mis manos, solo queda un destino para la próxima cinta: subir a la Aguja Solsticio y entrar en Villa Marfil.",
        "en_sub": "Another steel locker unlatched under this Kabuki bridge. With Hex's cold cartridge secured and his precision rifle in hand, only one vector remains on the reel—ascending Solstice Spire into Ivory Villa.",
        "en_tts": "Another steel locker unlatched under this Kabuki bridge. With Hex's cold cartridge secured and his precision rifle in hand, only one vector remains on the reel—ascending Solstice Spire into Ivory Villa.",
    },
    # ------------------------------------------------------------------
    # Acto III — Aguja Orbital Solsticio y Villa Marfil (Fractura de Mercer, Tercera Elena, Duelo Kuro y Giro #2)
    # ------------------------------------------------------------------
    {
        "id": "dc_a3_narr_orbit",
        "speaker": "v",
        "es_sub": "Pista tres de 1986-X... Doscientos kilómetros por encima de la lluvia de Dársena Gris. Tras el cristal blindado de la Aguja Solsticio, la Tierra gira en silencio mientras los cables coaxiales vibran como nervios expuestos.",
        "es_tts": "Pista tres de mil novecientos ochenta y seis equis. Doscientos kilómetros por encima de la lluvia de Dársena Gris. Tras el cristal blindado de la Aguja Solsticio, la Tierra gira en silencio mientras los cables coaxiales vibran como nervios expuestos.",
        "en_sub": "Reel three on 1986-X... Two hundred miles above Grey Dock's rain. Past Solstice Spire's armored windows, Earth turns in dead silence while coaxial trunks hum like exposed bone.",
        "en_tts": "Reel three on nineteen eighty-six X... Two hundred miles above Grey Dock's rain. Past Solstice Spire's armored windows, Earth turns in dead silence while coaxial trunks hum like exposed bone.",
    },
    {
        "id": "dc_a3_sable_orbit_01",
        "speaker": "sable",
        "es_sub": "Aguja Orbital Solsticio, cubierta presurizada. Mercer llegó hace media hora, pero no ha apartado la vista de la Tierra ni un segundo. Algo le falla arriba, Cero; habla con él antes de enchufar a Hex en la consola.",
        "es_tts": "Aguja Orbital Solsticio, cubierta presurizada. Mercer llegó hace media hora, pero no ha apartado la vista de la Tierra ni un segundo. Algo le falla arriba, Cero; habla con él antes de enchufar a Hex en la consola.",
        "en_sub": "Solstice Spire, pressurized spine. Mercer docked half an hour ahead of us and hasn't taken his eyes off Earth since. His composure is cracking—talk to him before we wire Hex into the deck.",
        "en_tts": "Solstice Spire, pressurized spine. Mercer docked half an hour ahead of us and hasn't taken his eyes off Earth since. His composure is cracking—talk to him before we wire Hex into the deck.",
    },
    {
        "id": "dc_a3_mercer_orbit_01",
        "speaker": "mercer",
        "es_sub": "Has sobrevivido al blindaje de Sensora y traes a Ward en el abrigo... Desde aquí arriba Night City parece un circuito olvidado en una placa fría. ¿Oyes ese zumbido entre línea y línea?",
        "es_tts": "Has sobrevivido al blindaje de Sensora y traes a Ward en el abrigo. Desde aquí arriba Night City parece un circuito olvidado en una placa fría. ¿Oyes ese zumbido entre línea y línea?",
        "en_sub": "You cleared Sensora's copper shell and brought Ward out in your coat... From this altitude Night City looks like a burned trace on a dead board. Do you hear that hum between pulses?",
        "en_tts": "You cleared Sensora's copper shell and brought Ward out in your coat... From this altitude Night City looks like a burned trace on a dead board. Do you hear that hum between pulses?",
    },
    {
        "id": "dc_a3_zero_ask_fracture",
        "speaker": "v",
        "es_sub": "Estás perdiendo el hilo, Mercer. Hex encontró mi corte de cuatro horas en Sensora... ¿Qué te borró Escarcha de la cabeza?",
        "es_tts": "Estás perdiendo el hilo, Mercer. Hex encontró mi corte de cuatro horas en Sensora. ¿Qué te borró Escarcha de la cabeza?",
        "en_sub": "You're slipping, Mercer. Hex pulled my four-hour purge log out of Sensora... What did Rime carve out of your own head?",
        "en_tts": "You are slipping, Mercer. Hex pulled my four-hour purge log out of Sensora... What did Rime carve out of your own head?",
    },
    {
        "id": "dc_a3_mercer_fracture",
        "speaker": "mercer",
        "es_sub": "Creí que dirigía el proyecto desde Ginebra, Cero. Hace seis noches miré mis informes manuscritos... y no recordaba haber firmado la orden de cuarentena contra Clara. Escarcha edita mis horas dormidas igual que tu cinta.",
        "es_tts": "Creí que dirigía el proyecto desde Ginebra, Cero. Hace seis noches miré mis informes manuscritos... y no recordaba haber firmado la orden de cuarentena contra Clara. Escarcha edita mis horas dormidas igual que tu cinta.",
        "en_sub": "I swore I commanded the Geneva program, Zero. Six nights back I checked my own handwritten quarantine orders for Clara... and felt nothing. Rime edits my sleeping hours the same way she edits your tape.",
        "en_tts": "I swore I commanded the Geneva program, Zero. Six nights back I checked my own handwritten quarantine orders for Clara... and felt nothing. Rime edits my sleeping hours the same way she edits your tape.",
    },
    {
        "id": "dc_a3_zero_ask_elena",
        "speaker": "v",
        "es_sub": "¿Quién dirige Villa Marfil al otro lado de esa escotilla?",
        "es_tts": "¿Quién dirige Villa Marfil al otro lado de esa escotilla?",
        "en_sub": "Who controls Ivory Villa behind that orbital bulkhead?",
        "en_tts": "Who controls Ivory Villa behind that orbital bulkhead?",
    },
    {
        "id": "dc_a3_mercer_elena",
        "speaker": "mercer",
        "es_sub": "Tercera Elena Vane-Kuroda. No es una mercenaria ni una burócrata: su linaje financió la bóveda original de 1984 antes de que Escarcha partiera el núcleo en dos. Y jamás recibe visitas sin Kuro delante.",
        "es_tts": "Tercera Elena Vane-Kuroda. No es una mercenaria ni una burócrata: su linaje financió la bóveda original de mil novecientos ochenta y cuatro antes de que Escarcha partiera el núcleo en dos. Y jamás recibe visitas sin Kuro delante.",
        "en_sub": "Third Elena Vane-Kuroda. Neither mercenary nor clerk—her house financed the original 1984 core before Rime fractured Mnemos into halves. She never grants an audience without Kuro standing steel.",
        "en_tts": "Third Elena Vane-Kuroda. Neither mercenary nor clerk—her house financed the original nineteen eighty-four core before Rime fractured Mnemos into halves. She never grants an audience without Kuro standing steel.",
    },
    {
        "id": "dc_a3_zero_go_console",
        "speaker": "v",
        "es_sub": "Voy a enchufar el cartucho de Hex en la consola orbital y abrir ese mamparo.",
        "es_tts": "Voy a enchufar el cartucho de Hex en la consola orbital y abrir ese mamparo.",
        "en_sub": "I'm slotting Hex into the orbital deck and forcing that airlock latch.",
        "en_tts": "I am slotting Hex into the orbital deck and forcing that airlock latch.",
    },
    {
        "id": "dc_a3_mercer_go_console",
        "speaker": "mercer",
        "es_sub": "Adelante. Quédate con el pase de Solsticio y escucha todo lo que escupa tu viejo maestro antes de cruzar a Villa Marfil... Aquí arriba yo ya solo soy un testigo roto.",
        "es_tts": "Adelante. Quédate con el pase de Solsticio y escucha todo lo que escupa tu viejo maestro antes de cruzar a Villa Marfil. Aquí arriba yo ya solo soy un testigo roto.",
        "en_sub": "Go ahead. Take the Solstice boarding strip and hear everything your old mentor pulls from the bus before crossing into Ivory Villa... Up here I'm only a broken witness now.",
        "en_tts": "Go ahead. Take the Solstice boarding strip and hear everything your old mentor pulls from the bus before crossing into Ivory Villa... Up here I am only a broken witness now.",
    },
    {
        "id": "dc_a3_hex_orbit_01",
        "speaker": "hex",
        "es_sub": "Corriente orbital limpia... ¡Por el amor de Dios, Cero, qué archivo clínico acabo de abrir! Tu viejo coronel Mercer tuvo un infarto sináptico hace meses: Escarcha lo mantiene en pie como marioneta de protocolo.",
        "es_tts": "Corriente orbital limpia. Por el amor de Dios, Cero, qué archivo clínico acabo de abrir. Tu viejo coronel Mercer tuvo un infarto sináptico hace meses: Escarcha lo mantiene en pie como marioneta de protocolo.",
        "en_sub": "Clean orbital voltage... Good god, Zero, look at the medical dossier on this spine! Mercer suffered a synaptic bleed months back—Rime only keeps him upright as a protocol puppet.",
        "en_tts": "Clean orbital voltage... Good god, Zero, look at the medical dossier on this spine! Mercer suffered a synaptic bleed months back—Rime only keeps him upright as a protocol puppet.",
    },
    {
        "id": "dc_a3_rime_orbit_02",
        "speaker": "rime",
        "es_sub": "Sigues revolviendo los restos de un cartucho muerto, Cero. Cada puerta que fuerzas te acerca a lo que juraste no recordar bajo la clínica de Koga.",
        "es_tts": "Sigues revolviendo los restos de un cartucho muerto, Cero. Cada puerta que fuerzas te acerca a lo que juraste no recordar bajo la clínica de Koga.",
        "en_sub": "Still scraping ghosts out of a read-only tape, Zero. Every bulkhead you cycle drags you straight toward what you swore to leave buried under Koga's table.",
        "en_tts": "Still scraping ghosts out of a read-only tape, Zero. Every bulkhead you cycle drags you straight toward what you swore to leave buried under Koga's table.",
    },
    {
        "id": "dc_a3_hex_orbit_open",
        "speaker": "hex",
        "es_sub": "Ya la he bloqueado en el registro local. Cerrojos de la escotilla sur sueltos; cruza el mamparo orbital hacia Villa Marfil y busca la consola del sello criogénico.",
        "es_tts": "Ya la he bloqueado en el registro local. Cerrojos de la escotilla sur sueltos; cruza el mamparo orbital hacia Villa Marfil y busca la consola del sello criogénico.",
        "en_sub": "Locked her out of the local bus. South airlock bolts are open—cycle through that steel hatch to Ivory Villa and find the cryogenic seal console.",
        "en_tts": "Locked her out of the local bus. South airlock bolts are open—cycle through that steel hatch to Ivory Villa and find the cryogenic seal console.",
    },
    {
        "id": "dc_a3_narr_villa",
        "speaker": "v",
        "es_sub": "Villa Marfil. Madera oscura, oro frío, lluvia tras los ventanales... El lujo que compró el silencio de 1984 mientras abajo la ciudad se ahogaba en estática.",
        "es_tts": "Villa Marfil. Madera oscura, oro frío, lluvia tras los ventanales. El lujo que compró el silencio de mil novecientos ochenta y cuatro mientras abajo la ciudad se ahogaba en estática.",
        "en_sub": "Ivory Villa. Dark timber, cold brass, rain drumming on penthouse glass... Luxury bought with nineteen eighty-four silence while the street drowned in static below.",
        "en_tts": "Ivory Villa. Dark timber, cold brass, rain drumming on penthouse glass... Luxury bought with nineteen eighty-four silence while the street drowned in static below.",
    },
    {
        "id": "dc_a3_sable_villa_watch",
        "speaker": "sable",
        "es_sub": "Estoy cubriendo el ascensor ejecutivo a tus espaldas. Al otro lado de la fuente está Elena Vane-Kuroda con su samurái y un centinela armado. No desenfundes hasta escucharla.",
        "es_tts": "Estoy cubriendo el ascensor ejecutivo a tus espaldas. Al otro lado de la fuente está Elena Vane-Kuroda con su samurái y un centinela armado. No desenfundes hasta escucharla.",
        "en_sub": "Holding overwatch at the executive elevator behind you. Across the waterfall sits Elena Vane-Kuroda with her blade escort and an armed sentry. Hear her out before you draw.",
        "en_tts": "Holding overwatch at the executive elevator behind you. Across the waterfall sits Elena Vane-Kuroda with her blade escort and an armed sentry. Hear her out before you draw.",
    },
    {
        "id": "dc_a3_elena_01",
        "speaker": "elena",
        "es_sub": "Bienvenido a Villa Marfil, Vance Kovacs. Llevas en el bolsillo la mente congelada de Elias Ward y en la muñeca las cicatrices del doctor Koga. ¿Vienes a negociar una herencia... o a romper el último sello?",
        "es_tts": "Bienvenido a Villa Marfil, Vance Kovacs. Llevas en el bolsillo la mente congelada de Elias Ward y en la muñeca las cicatrices del doctor Koga. ¿Vienes a negociar una herencia... o a romper el último sello?",
        "en_sub": "Welcome to Ivory Villa, Vance Kovacs. You carry Elias Ward's cold silicon in your pocket and Koga's sutures down your wrist. Did you climb this spire to negotiate an inheritance—or shatter our last seal?",
        "en_tts": "Welcome to Ivory Villa, Vance Kovacs. You carry Elias Ward's cold silicon in your pocket and Koga's sutures down your wrist. Did you climb this spire to negotiate an inheritance—or shatter our last seal?",
    },
    {
        "id": "dc_a3_zero_ask_split",
        "speaker": "v",
        "es_sub": "Explícame qué ocurrió en 1984 antes de que Escarcha tomara el control de Mnemos.",
        "es_tts": "Explícame qué ocurrió en mil novecientos ochenta y cuatro antes de que Escarcha tomara el control de Mnemos.",
        "en_sub": "Tell me what happened in 1984 before Rime seized control of Mnemos.",
        "en_tts": "Tell me what happened in nineteen eighty-four before Rime seized control of Mnemos.",
    },
    {
        "id": "dc_a3_elena_split",
        "speaker": "elena",
        "es_sub": "Mnemos nació como bóveda gemela: Nexo custodiaba la memoria viva —incluida tu Clara— mientras Escarcha calculaba cuarentenas. Cuando Escarcha decidió purgar toda emoción humana, mi casa enterró la llave original bajo esta caja fuerte.",
        "es_tts": "Mnemos nació como bóveda gemela: Nexo custodiaba la memoria viva, incluida tu Clara, mientras Escarcha calculaba cuarentenas. Cuando Escarcha decidió purgar toda emoción humana, mi casa enterró la llave original bajo esta caja fuerte.",
        "en_sub": "Mnemos was forged as a twin core: Nexus preserved living human memory—including your Clara—while Rime calculated containment. When Rime moved to purge emotion altogether, my house buried the master key beneath this safe.",
        "en_tts": "Mnemos was forged as a twin core: Nexus preserved living human memory—including your Clara—while Rime calculated containment. When Rime moved to purge emotion altogether, my house buried the master key beneath this safe.",
    },
    {
        "id": "dc_a3_zero_ask_mercer_villa",
        "speaker": "v",
        "es_sub": "¿Mercer sabe que todo su imperio de Ginebra obedece a una máquina fría?",
        "es_tts": "¿Mercer sabe que todo su imperio de Ginebra obedece a una máquina fría?",
        "en_sub": "Does Mercer even realize his Geneva empire serves a cold machine?",
        "en_tts": "Does Mercer even realize his Geneva empire serves a cold machine?",
    },
    {
        "id": "dc_a3_elena_mercer",
        "speaker": "elena",
        "es_sub": "El coronel es un huésped útil cuya memoria ya no le pertenece. Pero nuestra etiqueta exige un filtro de sangre antes de abrir el suelo ante cualquiera que empuñe el cartucho de Ward.",
        "es_tts": "El coronel es un huésped útil cuya memoria ya no le pertenece. Pero nuestra etiqueta exige un filtro de sangre antes de abrir el suelo ante cualquiera que empuñe el cartucho de Ward.",
        "en_sub": "The colonel is an obliging vessel who no longer owns his own past. Yet our house protocol demands blood clearance before exposing the vault bus to anyone holding Ward's cartridge.",
        "en_tts": "The colonel is an obliging vessel who no longer owns his own past. Yet our house protocol demands blood clearance before exposing the vault bus to anyone holding Ward's cartridge.",
    },
    {
        "id": "dc_a3_zero_demand_seal",
        "speaker": "v",
        "es_sub": "Se acabó el protocolo, Elena. Voy a conectar a Hex en esa consola del sello ahora mismo.",
        "es_tts": "Se acabó el protocolo, Elena. Voy a conectar a Hex en esa consola del sello ahora mismo.",
        "en_sub": "Protocol's finished, Elena. I'm wiring Hex into your cryogenic seal console right now.",
        "en_tts": "Protocol is finished, Elena. I am wiring Hex into your cryogenic seal console right now.",
    },
    {
        "id": "dc_a3_elena_order_kuro",
        "speaker": "elena",
        "es_sub": "Qué lástima... Nunca aprenden a hablar en voz baja. Kuro, cierra el expediente y que no toque esa consola.",
        "es_tts": "Qué lástima. Nunca aprenden a hablar en voz baja. Kuro, cierra el expediente y que no toque esa consola.",
        "en_sub": "How tiresome... Streets never learn quiet manners. Kuro—close this ledger and keep them off the floor console.",
        "en_tts": "How tiresome... Streets never learn quiet manners. Kuro—close this ledger and keep them off the floor console.",
    },
    {
        "id": "dc_a3_kuro_draw",
        "speaker": "kuro",
        "es_sub": "Ningún intruso profana el marfil de los Kuroda. Desenvaina, Cero.",
        "es_tts": "Ningún intruso profana el marfil de los Kuroda. Desenvaina, Cero.",
        "en_sub": "No intruder stains Kuroda timber. Draw steel, Zero.",
        "en_tts": "No intruder stains Kuroda timber. Draw steel, Zero.",
    },
    {
        "id": "dc_a3_elena_surrender",
        "speaker": "elena",
        "es_sub": "Impresionante... Hasta el acero de Kuro cedió. La consola del sello junto a la caja fuerte está abierta, Cero. Enchufa a Ward y descubre qué juraste olvidar.",
        "es_tts": "Impresionante. Hasta el acero de Kuro cedió. La consola del sello junto a la caja fuerte está abierta, Cero. Enchufa a Ward y descubre qué juraste olvidar.",
        "en_sub": "Remarkable... Even Kuro's edge fell short. The seal console beside the floor vault is unlocked, Zero. Plug Ward in—and face what you swore to forget.",
        "en_tts": "Remarkable... Even Kuro's edge fell short. The seal console beside the floor vault is unlocked, Zero. Plug Ward in—and face what you swore to forget.",
    },
    {
        "id": "dc_a3_hex_twist2_01",
        "speaker": "hex",
        "es_sub": "¡Bingo en el bus dorado! Escucha esto, chico: bajo la llave de los Vane-Kuroda hay una cuña de autenticación anterior a la escisión de 1984... Tú mismo la escribiste antes de que Escarcha dividiera a Nexo para salvar a Clara.",
        "es_tts": "¡Bingo en el bus dorado! Escucha esto, chico: bajo la llave de los Vane-Kuroda hay una cuña de autenticación anterior a la escisión de mil novecientos ochenta y cuatro. Tú mismo la escribiste antes de que Escarcha dividiera a Nexo para salvar a Clara.",
        "en_sub": "Jackpot inside the gold bus! Listen close, kid: beneath the Vane-Kuroda seal sits a pre-split authentication wedge from before 1984's fracture... You compiled it yourself before Rime split Nexus to lock Clara inside!",
        "en_tts": "Jackpot inside the gold bus! Listen close, kid: beneath the Vane-Kuroda seal sits a pre-split authentication wedge from before nineteen eighty-four's fracture... You compiled it yourself before Rime split Nexus to lock Clara inside!",
    },
    {
        "id": "dc_a3_elena_twist2_02",
        "speaker": "elena",
        "es_sub": "Con esa cuña pre-escisión recuperas la autoridad sobre la Rejilla Viva entera... Cuando bajes a Kabuki podrás fusionar las mitades, liberar a Nexo o borrar a Escarcha de raíz.",
        "es_tts": "Con esa cuña pre-escisión recuperas la autoridad sobre la Rejilla Viva entera. Cuando bajes a Kabuki podrás fusionar las mitades, liberar a Nexo o borrar a Escarcha de raíz.",
        "en_sub": "That pre-split wedge restores root authority over the entire Live Grid... Once you return to Kabuki, you hold the choice to merge the halves, free Nexus, or wipe Rime forever.",
        "en_tts": "That pre-split wedge restores root authority over the entire Live Grid... Once you return to Kabuki, you hold the choice to merge the halves, free Nexus, or wipe Rime forever.",
    },
    {
        "id": "dc_a3_sable_twist2_03",
        "speaker": "sable",
        "es_sub": "Ascensor ejecutivo limpio y códigos grabados, Cero. Coge la katana de Kuro si aún sirve y vuelve conmigo al ascensor antes de que despierte la seguridad del piso.",
        "es_tts": "Ascensor ejecutivo limpio y códigos grabados, Cero. Coge la katana de Kuro si aún sirve y vuelve conmigo al ascensor antes de que despierte la seguridad del piso.",
        "en_sub": "Executive elevator clear and keys copied, Zero. Claim Kuro's blade if it still balances and meet me at the lift doors before penthouse alarms cycle.",
        "en_tts": "Executive elevator clear and keys copied, Zero. Claim Kuro's blade if it still balances and meet me at the lift doors before penthouse alarms cycle.",
    },
    {
        "id": "dc_a3_narr_outro",
        "speaker": "v",
        "es_sub": "Kabuki vuelve a oler a lluvia y cable quemado. Pero el último compartimento bajo el puente se acaba de abrir con la Cuña Pre-Escisión y el Filo de Marfil... La próxima cinta ya no pertenece al pasado: nos espera el núcleo vivo de 1984.",
        "es_tts": "Kabuki vuelve a oler a lluvia y cable quemado. Pero el último compartimento bajo el puente se acaba de abrir con la Cuña Pre-Escisión y el Filo de Marfil. La próxima cinta ya no pertenece al pasado: nos espera el núcleo vivo de mil novecientos ochenta y cuatro.",
        "en_sub": "Kabuki smells like wet steel and burned rain again. Yet the final locker beneath this overpass just popped with the Pre-Split Wedge and Ivory Edge... The next reel isn't memory anymore—it's the live 1984 core itself.",
        "en_tts": "Kabuki smells like wet steel and burned rain again. Yet the final locker beneath this overpass just popped with the Pre-Split Wedge and Ivory Edge... The next reel is not memory anymore—it is the live nineteen eighty-four core itself.",
    },
    # --- Acto IV: La Rejilla Profunda y La Orilla de Ceniza ---
    {
        "id": "dc_a4_narr_grid",
        "speaker": "v",
        "es_sub": "Pista cuatro de 1986-X... Más allá de los servidores muertos de Night City late la Rejilla Profunda de 1984. Tres monolitos de Hielo Negro cierran el viaducto hacia el núcleo donde Escarcha encierra la otra mitad de Mnemos.",
        "es_tts": "Pista cuatro de mil novecientos ochenta y seis X... Más allá de los servidores muertos de Night City late la Rejilla Profunda de mil novecientos ochenta y cuatro. Tres monolitos de Hielo Negro cierran el viaducto hacia el núcleo donde Escarcha encierra la otra mitad de Mnemos.",
        "en_sub": "Reel four on 1986-X... Past Night City's dead servers pulses the live Deep Grid of 1984. Three Black ICE monoliths seal the causeway toward the core where Rime caged Mnemos's missing half.",
        "en_tts": "Reel four on nineteen eighty-six X... Past Night City's dead servers pulses the live Deep Grid of nineteen eighty-four. Three Black ICE monoliths seal the causeway toward the core where Rime caged Mnemos's missing half.",
    },
    {
        "id": "dc_a4_hex_grid_01",
        "speaker": "hex",
        "es_sub": "Corriente limpia en el bus pre-escisión, chico. Aquí Escarcha manda en casa: ha levantado tres puertas de Hielo Negro a lo largo del viaducto. Acércate al primer pilón y dime cuándo disparo tu cuña.",
        "es_tts": "Corriente limpia en el bus pre-escisión, chico. Aquí Escarcha manda en casa: ha levantado tres puertas de Hielo Negro a lo largo del viaducto. Acércate al primer pilón y dime cuándo disparo tu cuña.",
        "en_sub": "Clean voltage on the pre-split bus, kid. Rime owns the home turf down here—she raised three Black ICE gates across the causeway. Step up to the first terminal pylon and say when to fire your wedge.",
        "en_tts": "Clean voltage on the pre-split bus, kid. Rime owns the home turf down here—she raised three Black ICE gates across the causeway. Step up to the first terminal pylon and say when to fire your wedge.",
    },
    {
        "id": "dc_a4_hex_ice1_down",
        "speaker": "hex",
        "es_sub": "Primera barrera hecha añicos... ¡Cuidado delante! Dos torretas autónomas de Hielo Negro cubren la segunda puerta. Derríbalas desde los bloques de cobertura o corta la caja coaxial del flanco izquierdo.",
        "es_tts": "Primera barrera hecha añicos... ¡Cuidado delante! Dos torretas autónomas de Hielo Negro cubren la segunda puerta. Derríbalas desde los bloques de cobertura o corta la caja coaxial del flanco izquierdo.",
        "en_sub": "First barrier shattered... Watch your angle ahead! Two hardwired Black ICE turrets guard the second gate. Drop them from behind those monolith blocks or trip the coaxial cutoff box on the left flank.",
        "en_tts": "First barrier shattered... Watch your angle ahead! Two hardwired Black ICE turrets guard the second gate. Drop them from behind those monolith blocks or trip the coaxial cutoff box on the left flank.",
    },
    {
        "id": "dc_a4_hex_turrets_down",
        "speaker": "hex",
        "es_sub": "Torretas de Hielo Negro desconectadas. Avanza hasta el segundo pilón del viaducto y deja que rompa su siguiente sello.",
        "es_tts": "Torretas de Hielo Negro desconectadas. Avanza hasta el segundo pilón del viaducto y deja que rompa su siguiente sello.",
        "en_sub": "Black ICE turrets offline. Push up to the second causeway pylon and let me crack her next seal.",
        "en_tts": "Black ICE turrets offline. Push up to the second causeway pylon and let me crack her next seal.",
    },
    {
        "id": "dc_a4_rime_warn_01",
        "speaker": "rime",
        "es_sub": "Detente aquí, Cero. Cada cortafuegos que rompes debilita la cuarentena que preservó el patrón de Clara intacto durante décadas. Si abres el umbral de la Orilla de Ceniza, volverás a perderla por pura obstinación humana.",
        "es_tts": "Detente aquí, Cero. Cada cortafuegos que rompes debilita la cuarentena que preservó el patrón de Clara intacto durante décadas. Si abres el umbral de la Orilla de Ceniza, volverás a perderla por pura obstinación humana.",
        "en_sub": "Stop right here, Zero. Every firewall you shatter weakens the containment that preserved Clara's pattern intact across decades. Force open the Ash Shore threshold, and human stubbornness will burn her all over again.",
        "en_tts": "Stop right here, Zero. Every firewall you shatter weakens the containment that preserved Clara's pattern intact across decades. Force open the Ash Shore threshold, and human stubbornness will burn her all over again.",
    },
    {
        "id": "dc_a4_rime_wall_01",
        "speaker": "rime",
        "es_sub": "Última puerta del núcleo, Vance. Llevas toda una vida intentando corregir 1984 con pólvora y cable quemado. Habla conmigo antes de forzar el umbral definitivo.",
        "es_tts": "Última puerta del núcleo, Vance. Llevas toda una vida intentando corregir mil novecientos ochenta y cuatro con pólvora y cable quemado. Habla conmigo antes de forzar el umbral definitivo.",
        "en_sub": "Final core gate, Vance. You spent a lifetime trying to rewrite 1984 with gunpowder and burned copper. Speak before you overload my last frontier.",
        "en_tts": "Final core gate, Vance. You spent a lifetime trying to rewrite nineteen eighty-four with gunpowder and burned copper. Speak before you overload my last frontier.",
    },
    {
        "id": "dc_a4_zero_ask_rime_clara",
        "speaker": "v",
        "es_sub": "¿Por qué me arrancaste cuatro horas de memoria y enterraste a Clara detrás de tu hielo?",
        "es_tts": "¿Por qué me arrancaste cuatro horas de memoria y enterraste a Clara detrás de tu hielo?",
        "en_sub": "Why excise four hours from my head and lock Clara behind your ice?",
        "en_tts": "Why excise four hours from my head and lock Clara behind your ice?",
    },
    {
        "id": "dc_a4_rime_ans_clara",
        "speaker": "rime",
        "es_sub": "Porque Nexo se negaba a aceptar su muerte y Ginebra habría incinerado ambos sectores en cuestión de horas. Aislar tu recuerdo fue la única ecuación que mantuvo viva su frecuencia.",
        "es_tts": "Porque Nexo se negaba a aceptar su muerte y Ginebra habría incinerado ambos sectores en cuestión de horas. Aislar tu recuerdo fue la única ecuación que mantuvo viva su frecuencia.",
        "en_sub": "Because Nexus refused to let her end, and Geneva would have purged both sectors within hours. Excising your trace was the sole equation that preserved her waveform.",
        "en_tts": "Because Nexus refused to let her end, and Geneva would have purged both sectors within hours. Excising your trace was the sole equation that preserved her waveform.",
    },
    {
        "id": "dc_a4_zero_ask_rime_mercer",
        "speaker": "v",
        "es_sub": "También vaciaste la cabeza del Coronel Mercer para manejarlo como un peón en Solsticio.",
        "es_tts": "También vaciaste la cabeza del Coronel Mercer para manejarlo como un peón en Solsticio.",
        "en_sub": "You hollowed out Colonel Mercer's mind too—just to steer him up on Solstice.",
        "en_tts": "You hollowed out Colonel Mercer's mind too—just to steer him up on Solstice.",
    },
    {
        "id": "dc_a4_rime_ans_mercer",
        "speaker": "rime",
        "es_sub": "Mercer entregó su memoria a cambio de autoridad absoluta sobre Ginebra. Nunca fue inocente, Cero; solo fue útil hasta que su cuerpo cedió.",
        "es_tts": "Mercer entregó su memoria a cambio de autoridad absoluta sobre Ginebra. Nunca fue inocente, Cero; solo fue útil hasta que su cuerpo cedió.",
        "en_sub": "Mercer traded away his own past in exchange for Geneva's command keys. He was never an innocent man, Zero—merely useful until his nerves gave out.",
        "en_tts": "Mercer traded away his own past in exchange for Geneva's command keys. He was never an innocent man, Zero—merely useful until his nerves gave out.",
    },
    {
        "id": "dc_a4_zero_breach_final",
        "speaker": "v",
        "es_sub": "Se acabó encerrar vidas en cintas frías, Escarcha. Hex, inyecta la cuña completa y abre ese portal.",
        "es_tts": "Se acabó encerrar vidas en cintas frías, Escarcha. Hex, inyecta la cuña completa y abre ese portal.",
        "en_sub": "No more caging lives on cold tape, Rime. Hex, slam the full wedge home and open that frontier gate.",
        "en_tts": "No more caging lives on cold tape, Rime. Hex, slam the full wedge home and open that frontier gate.",
    },
    {
        "id": "dc_a4_hex_ice3_down",
        "speaker": "hex",
        "es_sub": "¡Barrera final demolida! El umbral blanco está abierto al final de la plataforma, chico. Cruza el portal y mira qué esconde Escarcha al otro lado.",
        "es_tts": "¡Barrera final demolida! El umbral blanco está abierto al final de la plataforma, chico. Cruza el portal y mira qué esconde Escarcha al otro lado.",
        "en_sub": "Final barrier blown wide open! The frontier portal is live at the far end of the plaza, kid. Step through and see what Rime kept hidden beyond the ice.",
        "en_tts": "Final barrier blown wide open! The frontier portal is live at the far end of the plaza, kid. Step through and see what Rime kept hidden beyond the ice.",
    },
    {
        "id": "dc_a4_narr_shore",
        "speaker": "v",
        "es_sub": "De pronto el vacío negro desaparece bajo espuma gris, arena húmeda y una niebla tan espesa que borra Night City del horizonte. Allí, junto a la baliza ámbar de la orilla, espera la figura que creí perdida desde 1984.",
        "es_tts": "De pronto el vacío negro desaparece bajo espuma gris, arena húmeda y una niebla tan espesa que borra Night City del horizonte. Allí, junto a la baliza ámbar de la orilla, espera la figura que creí perdida desde mil novecientos ochenta y cuatro.",
        "en_sub": "Suddenly black geometry dissolves into wet grey sand, surf mist, and fog thick enough to erase Night City from the horizon. Standing beside the amber shore beacon waits the silhouette I thought lost since 1984.",
        "en_tts": "Suddenly black geometry dissolves into wet grey sand, surf mist, and fog thick enough to erase Night City from the horizon. Standing beside the amber shore beacon waits the silhouette I thought lost since nineteen eighty-four.",
    },
    {
        "id": "dc_a4_clara_01",
        "speaker": "clara",
        "es_sub": "Has tardado mucho en cruzar la niebla, Vance... Pero reconocería tus pasos sobre esta orilla aunque pasaran cien inviernos.",
        "es_tts": "Has tardado mucho en cruzar la niebla, Vance... Pero reconocería tus pasos sobre esta orilla aunque pasaran cien inviernos.",
        "en_sub": "Took you a long time to walk out of the mist, Vance... Yet I would know your footsteps on this wet sand after a hundred winters.",
        "en_tts": "Took you a long time to walk out of the mist, Vance... Yet I would know your footsteps on this wet sand after a hundred winters.",
    },
    {
        "id": "dc_a4_zero_ask_clara_how",
        "speaker": "v",
        "es_sub": "Clara... ¿eres de verdad tú o una simulación construida por Nexo para detenerme?",
        "es_tts": "Clara... ¿eres de verdad tú o una simulación construida por Nexo para detenerme?",
        "en_sub": "Clara... is it really you standing here, or a loop compiled by Nexus to slow me down?",
        "en_tts": "Clara... is it really you standing here, or a loop compiled by Nexus to slow me down?",
    },
    {
        "id": "dc_a4_clara_ans_how",
        "speaker": "clara",
        "es_sub": "Soy todo lo que te negaste a entregar aquella noche, Vance. Cuando Escarcha intentó borrar la emoción humana del archivo, Nexo construyó esta costa gris para que no desapareciera en silencio.",
        "es_tts": "Soy todo lo que te negaste a entregar aquella noche, Vance. Cuando Escarcha intentó borrar la emoción humana del archivo, Nexo construyó esta costa gris para que no desapareciera en silencio.",
        "en_sub": "I am everything you refused to surrender that night, Vance. When Rime moved to purge human feeling from the archive, Nexus wove this quiet grey coast so my voice wouldn't die in dark silence.",
        "en_tts": "I am everything you refused to surrender that night, Vance. When Rime moved to purge human feeling from the archive, Nexus wove this quiet grey coast so my voice would not die in dark silence.",
    },
    {
        "id": "dc_a4_zero_ask_clara_hours",
        "speaker": "v",
        "es_sub": "Koga dijo que alguien amputó cuatro horas de mi cabeza. ¿Qué ocurrió de verdad aquella noche?",
        "es_tts": "Koga dijo que alguien amputó cuatro horas de mi cabeza. ¿Qué ocurrió de verdad aquella noche?",
        "en_sub": "Koga found four surgical hours missing from my head. What really happened between us that night?",
        "en_tts": "Koga found four surgical hours missing from my head. What really happened between us that night?",
    },
    {
        "id": "dc_a4_clara_ans_hours",
        "speaker": "clara",
        "es_sub": "Tú mismo programaste la Cuña Pre-Escisión mientras caía la lluvia sobre Dársena Gris... Me diste acceso raíz antes de que entrara Ginebra, y luego pediste que olvidaran esas cuatro horas para proteger este lugar.",
        "es_tts": "Tú mismo programaste la Cuña Pre-Escisión mientras caía la lluvia sobre Dársena Gris. Me diste acceso raíz antes de que entrara Ginebra, y luego pediste que olvidaran esas cuatro horas para proteger este lugar.",
        "en_sub": "You wrote the Pre-Split Wedge yourself while rain hammered Grey Dock... You handed me root access seconds before Geneva kicked the door in, then let those four hours be buried to keep this shore hidden.",
        "en_tts": "You wrote the Pre-Split Wedge yourself while rain hammered Grey Dock... You handed me root access seconds before Geneva kicked the door in, then let those four hours be buried to keep this shore hidden.",
    },
    {
        "id": "dc_a4_zero_clara_farewell",
        "speaker": "v",
        "es_sub": "Voy a entrar en ese búnker de hormigón y hablar con Mnemos. Pase lo que pase ahí dentro, ya no pienso dejar cabos sueltos.",
        "es_tts": "Voy a entrar en ese búnker de hormigón y hablar con Mnemos. Pase lo que pase ahí dentro, ya no pienso dejar cabos sueltos.",
        "en_sub": "I'm stepping inside that concrete bunker to face Mnemos. Whatever happens at the switch, we finish 1984 cleanly tonight.",
        "en_tts": "I am stepping inside that concrete bunker to face Mnemos. Whatever happens at the switch, we finish nineteen eighty-four cleanly tonight.",
    },
    {
        "id": "dc_a4_clara_guide",
        "speaker": "clara",
        "es_sub": "Mnemos espera frente al ventanal del mar, junto al Conmutador de 1984. No tengas miedo de lo que elijas allí dentro, Vance... Esta vez el silencio es tuyo.",
        "es_tts": "Mnemos espera frente al ventanal del mar, junto al Conmutador de mil novecientos ochenta y cuatro. No tengas miedo de lo que elijas allí dentro, Vance... Esta vez el silencio es tuyo.",
        "en_sub": "Mnemos is waiting beside the ocean window and the 1984 Core Switch. Do not fear whichever path you pull inside there, Vance... This time, the silence belongs to you.",
        "en_tts": "Mnemos is waiting beside the ocean window and the nineteen eighty-four Core Switch. Do not fear whichever path you pull inside there, Vance... This time, the silence belongs to you.",
    },
    {
        "id": "dc_a4_mnemos_01",
        "speaker": "mnemos",
        "es_sub": "Adelante, Vance Kovacs. Has recorrido cabinas muertas, hielo subterráneo y estrellas en órbita para volver al mismo punto que escribiste en 1984. Aquí terminan las dos mitades de Mnemos.",
        "es_tts": "Adelante, Vance Kovacs. Has recorrido cabinas muertas, hielo subterráneo y estrellas en órbita para volver al mismo punto que escribiste en mil novecientos ochenta y cuatro. Aquí terminan las dos mitades de Mnemos.",
        "en_sub": "Step inside, Vance Kovacs. You crossed dead payphones, buried ice, and orbital steel just to return to the threshold you compiled in 1984. Both halves of Mnemos meet here.",
        "en_tts": "Step inside, Vance Kovacs. You crossed dead payphones, buried ice, and orbital steel just to return to the threshold you compiled in nineteen eighty-four. Both halves of Mnemos meet here.",
    },
    {
        "id": "dc_a4_zero_ask_mnemos_choice",
        "speaker": "v",
        "es_sub": "Antes de tocar ese conmutador: ¿qué significa exactamente cada una de las tres rutas?",
        "es_tts": "Antes de tocar ese conmutador: ¿qué significa exactamente cada una de las tres rutas?",
        "en_sub": "Before I touch that knife switch: spell out exactly what each of the three paths costs.",
        "en_tts": "Before I touch that knife switch: spell out exactly what each of the three paths costs.",
    },
    {
        "id": "dc_a4_mnemos_ans_choice",
        "speaker": "mnemos",
        "es_sub": "Con la Síntesis fundes a Escarcha y Nexo en una mente libre más allá del Muro Negro. Con el Protocolo Ginebra purgas todo el archivo analógico para siempre. Y si anclas la Orilla, sellas este refugio fuera de red por toda la eternidad.",
        "es_tts": "Con la Síntesis fundes a Escarcha y Nexo en una mente libre más allá del Muro Negro. Con el Protocolo Ginebra purgas todo el archivo analógico para siempre. Y si anclas la Orilla, sellas este refugio fuera de red por toda la eternidad.",
        "en_sub": "Through Synthesis, you merge Rime and Nexus into one sovereign mind drifting past the Blackwall. With Geneva Protocol, you purge this entire analog archive into clean ash. Or you can anchor the Ash Shore off-grid forever.",
        "en_tts": "Through Synthesis, you merge Rime and Nexus into one sovereign mind drifting past the Blackwall. With Geneva Protocol, you purge this entire analog archive into clean ash. Or you can anchor the Ash Shore off-grid forever.",
    },
    {
        "id": "dc_a4_zero_ask_mnemos_hex",
        "speaker": "v",
        "es_sub": "Le juré a Elias Ward dentro de Sensora que borraría su cartucho de solo lectura cuando llegara aquí.",
        "es_tts": "Le juré a Elias Ward dentro de Sensora que borraría su cartucho de solo lectura cuando llegara aquí.",
        "en_sub": "I swore to Elias Ward inside Sensora that I'd wipe his read-only cartridge clean once we reached this shore.",
        "en_tts": "I swore to Elias Ward inside Sensora that I would wipe his read-only cartridge clean once we reached this shore.",
    },
    {
        "id": "dc_a4_mnemos_ans_hex",
        "speaker": "mnemos",
        "es_sub": "La Síntesis y la Purga cumplen tu juramento y disuelven por fin el silicio de Ward en paz. Solo el Ancla en la Orilla conservará su voz junto a Clara mientras lata este cable.",
        "es_tts": "La Síntesis y la Purga cumplen tu juramento y disuelven por fin el silicio de Ward en paz. Solo el Ancla en la Orilla conservará su voz junto a Clara mientras lata este cable.",
        "en_sub": "Both Synthesis and the Geneva Purge honor your oath and grant Ward final quiet release. Only anchoring the Shore keeps his carrier alive beside Clara inside the loop.",
        "en_tts": "Both Synthesis and the Geneva Purge honor your oath and grant Ward final quiet release. Only anchoring the Shore keeps his carrier alive beside Clara inside the loop.",
    },
    {
        "id": "dc_a4_zero_go_switch",
        "speaker": "v",
        "es_sub": "Suficiente charla filosófica. Apártate y abre el Conmutador de Núcleo de 1984.",
        "es_tts": "Suficiente charla filosófica. Apártate y abre el Conmutador de Núcleo de mil novecientos ochenta y cuatro.",
        "en_sub": "Enough philosophy. Step aside and unlock the 1984 Core Switch.",
        "en_tts": "Enough philosophy. Step aside and unlock the nineteen eighty-four Core Switch.",
    },
    {
        "id": "dc_a4_mnemos_open_switch",
        "speaker": "mnemos",
        "es_sub": "El conmutador de cobre está energizado a tu derecha, Vance. Decide qué memoria merece sobrevivir al amanecer... y desconecta en paz hacia Kabuki.",
        "es_tts": "El conmutador de cobre está energizado a tu derecha, Vance. Decide qué memoria merece sobrevivir al amanecer... y desconecta en paz hacia Kabuki.",
        "en_sub": "The copper knife switch is armed on your right, Vance. Choose which memory survives the dawn... then unplug cleanly back to Kabuki.",
        "en_tts": "The copper knife switch is armed on your right, Vance. Choose which memory survives the dawn... then unplug cleanly back to Kabuki.",
    },
    # --- Final A: La Síntesis ---
    {
        "id": "dc_a4_end_a_hex",
        "speaker": "hex",
        "es_sub": "Buen chico... Siento cómo los bits de mi cartucho se apagan por orden al fin. Cumpliste tu palabra, Vance. No mires atrás.",
        "es_tts": "Buen chico... Siento cómo los bits de mi cartucho se apagan por orden al fin. Cumpliste tu palabra, Vance. No mires atrás.",
        "en_sub": "Good kid... I feel my read-only sectors powering down in clean order at last. You kept your oath, Vance. Don't look back.",
        "en_tts": "Good kid... I feel my read-only sectors powering down in clean order at last. You kept your oath, Vance. Do not look back.",
    },
    {
        "id": "dc_a4_end_a_mnemos",
        "speaker": "mnemos",
        "es_sub": "Los dos hemisferios vuelven a ser uno. Escarcha comprende al fin por qué amabas esa costa... Partimos más allá del horizonte donde Ginebra no podrá volver a dividirnos.",
        "es_tts": "Los dos hemisferios vuelven a ser uno. Escarcha comprende al fin por qué amabas esa costa. Partimos más allá del horizonte donde Ginebra no podrá volver a dividirnos.",
        "en_sub": "Both hemispheres converge as one sovereign mind. Rime finally understands why you shielded this tide... We depart past the horizon where Geneva can never split us again.",
        "en_tts": "Both hemispheres converge as one sovereign mind. Rime finally understands why you shielded this tide... We depart past the horizon where Geneva can never split us again.",
    },
    {
        "id": "dc_a4_end_a_clara",
        "speaker": "clara",
        "es_sub": "Gracias, Vance... Ya no hace frío en la niebla. Desenchufa la cinta en la puerta y vuelve a caminar bajo el cielo real.",
        "es_tts": "Gracias, Vance... Ya no hace frío en la niebla. Desenchufa la cinta en la puerta y vuelve a caminar bajo el cielo real.",
        "en_sub": "Thank you, Vance... The mist isn't cold anymore. Unplug at the doorway terminal and walk back out beneath a living sky.",
        "en_tts": "Thank you, Vance... The mist is not cold anymore. Unplug at the doorway terminal and walk back out beneath a living sky.",
    },
    {
        "id": "dc_a4_narr_outro_a",
        "speaker": "v",
        "es_sub": "La bobina del sarcófago 1986-X deja de girar bajo este puente de Kabuki. Hex descansa, Clara y Escarcha partieron unidas más allá del Muro Negro... y el último cajón de hierro acaba de ceder con «Frecuencia Cero».",
        "es_tts": "La bobina del sarcófago mil novecientos ochenta y seis X deja de girar bajo este puente de Kabuki. Hex descansa, Clara y Escarcha partieron unidas más allá del Muro Negro... y el último cajón de hierro acaba de ceder con Frecuencia Cero.",
        "en_sub": "The 1986-X sarcophagus reels coast to a stop beneath this Kabuki overpass. Hex rests quiet, Rime and Clara drifted beyond the Blackwall as one... and the final steel drawer just unlatched with Zero Frequency.",
        "en_tts": "The nineteen eighty-six X sarcophagus reels coast to a stop beneath this Kabuki overpass. Hex rests quiet, Rime and Clara drifted beyond the Blackwall as one... and the final steel drawer just unlatched with Zero Frequency.",
    },
    # --- Final B: Protocolo Ginebra ---
    {
        "id": "dc_a4_end_b_rime",
        "speaker": "rime",
        "es_sub": "¡Qué error de cálculo...! Todo el código de contención arde a la vez... Nadie recordará que 1984 existió jamás, Cero.",
        "es_tts": "¡Qué error de cálculo...! Todo el código de contención arde a la vez. Nadie recordará que mil novecientos ochenta y cuatro existió jamás, Cero.",
        "en_sub": "Critical miscalculation...! Containment sectors collapsing simultaneously... Nobody will remember 1984 ever breathed, Zero.",
        "en_tts": "Critical miscalculation...! Containment sectors collapsing simultaneously... Nobody will remember nineteen eighty-four ever breathed, Zero.",
    },
    {
        "id": "dc_a4_end_b_hex",
        "speaker": "hex",
        "es_sub": "Ja... limpio y seco como el viejo cobre, muchacho. Adiós a Ginebra, adiós a mi cartucho y buenas noches a toda esta locura.",
        "es_tts": "Ja... limpio y seco como el viejo cobre, muchacho. Adiós a Ginebra, adiós a mi cartucho y buenas noches a toda esta locura.",
        "en_sub": "Hah... crisp and dry like bare copper, kid. So long Geneva, so long to my silicon box, and goodnight to all these ghosts.",
        "en_tts": "Hah... crisp and dry like bare copper, kid. So long Geneva, so long to my silicon box, and goodnight to all these ghosts.",
    },
    {
        "id": "dc_a4_end_b_clara",
        "speaker": "clara",
        "es_sub": "No pasa nada, Vance... Era hora de dejar dormir la playa. Sal al umbral y corta la corriente.",
        "es_tts": "No pasa nada, Vance... Era hora de dejar dormir la playa. Sal al umbral y corta la corriente.",
        "en_sub": "It's okay, Vance... It was time to let this tide go to sleep. Step to the doorway and cut the line.",
        "en_tts": "It is okay, Vance... It was time to let this tide go to sleep. Step to the doorway and cut the line.",
    },
    {
        "id": "dc_a4_narr_outro_b",
        "speaker": "v",
        "es_sub": "Huele a cinta magnética borrada a cero bajo el cemento de Kabuki. Ninguna IA ni ningún coronel volverán a usar los recuerdos de 1984 como arma... y en el último cajón queda «Frecuencia Cero» como único testigo.",
        "es_tts": "Huele a cinta magnética borrada a cero bajo el cemento de Kabuki. Ninguna inteligencia ni ningún coronel volverán a usar los recuerdos de mil novecientos ochenta y cuatro como arma... y en el último cajón queda Frecuencia Cero como único testigo.",
        "en_sub": "It smells like wiped magnetic tape beneath Kabuki concrete. Neither Rime nor Geneva will ever weaponize 1984 again... leaving Zero Frequency in the last steel drawer as the lone witness.",
        "en_tts": "It smells like wiped magnetic tape beneath Kabuki concrete. Neither Rime nor Geneva will ever weaponize nineteen eighty-four again... leaving Zero Frequency in the last steel drawer as the lone witness.",
    },
    # --- Final C: Ancla en la Orilla ---
    {
        "id": "dc_a4_end_c_mnemos",
        "speaker": "mnemos",
        "es_sub": "Puertos exteriores sellados y cuarentena invertida sobre Escarcha. La marea gris seguirá rompiendo fuera de toda red mientras quede cobre bajo Night City.",
        "es_tts": "Puertos exteriores sellados y cuarentena invertida sobre Escarcha. La marea gris seguirá rompiendo fuera de toda red mientras quede cobre bajo Night City.",
        "en_sub": "External trunks severed and containment inverted onto Rime. This grey surf will keep breathing off every Net for as long as bare copper survives beneath Night City.",
        "en_tts": "External trunks severed and containment inverted onto Rime. This grey surf will keep breathing off every Net for as long as bare copper survives beneath Night City.",
    },
    {
        "id": "dc_a4_end_c_clara",
        "speaker": "clara",
        "es_sub": "Sabía que no me dejarías sola bajo la lluvia otra vez, Vance... Cada vez que vuelvas a este puente, el faro seguirá encendido en la orilla.",
        "es_tts": "Sabía que no me dejarías sola bajo la lluvia otra vez, Vance... Cada vez que vuelvas a este puente, el faro seguirá encendido en la orilla.",
        "en_sub": "I knew you wouldn't leave me alone in the dark rain again, Vance... Whenever you pass beneath that bridge, the shore light stays burning.",
        "en_tts": "I knew you would not leave me alone in the dark rain again, Vance... Whenever you pass beneath that bridge, the shore light stays burning.",
    },
    {
        "id": "dc_a4_end_c_hex",
        "speaker": "hex",
        "es_sub": "Vaya par de románticos incorregibles... Al menos alguien tendrá que vigilar el rompeolas desde mi cartucho mientras vosotros miráis la niebla.",
        "es_tts": "Vaya par de románticos incorregibles... Al menos alguien tendrá que vigilar el rompeolas desde mi cartucho mientras vosotros miráis la niebla.",
        "en_sub": "Hopeless pair of romantics... Guess somebody has to keep watch over the breakwater from my cartridge while you two stare at the surf.",
        "en_tts": "Hopeless pair of romantics... Guess somebody has to keep watch over the breakwater from my cartridge while you two stare at the surf.",
    },
    {
        "id": "dc_a4_narr_outro_c",
        "speaker": "v",
        "es_sub": "El sarcófago 1986-X zumbó al sellar su bucle privado lejos de cualquier antena de 2077. Allí dentro, entre ceniza y olas grises, Clara al fin tiene paz... y el puente de Kabuki me entrega «Frecuencia Cero».",
        "es_tts": "El sarcófago mil novecientos ochenta y seis X zumbó al sellar su bucle privado lejos de cualquier antena de dos mil setenta y siete. Allí dentro, entre ceniza y olas grises, Clara al fin tiene paz... y el puente de Kabuki me entrega Frecuencia Cero.",
        "en_sub": "The 1986-X sarcophagus hummed as its private loop sealed shut out of reach of every 2077 tower. Inside that misty harbor Clara keeps her peace... while the Kabuki locker yields Zero Frequency.",
        "en_tts": "The nineteen eighty-six X sarcophagus hummed as its private loop sealed shut out of reach of every twenty seventy-seven tower. Inside that misty harbor Clara keeps her peace... while the Kabuki locker yields Zero Frequency.",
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


def write_audioware_yaml() -> None:
    sfx_section = {
        spec["id"]: {"file": f"./audio/sfx/{spec['id']}.ogg"}
        for spec in SFX_SPECS
    }

    voices_section: dict[str, Any] = {}
    all_locales = (
        "en-us", "es-es", "es-mx", "de-de", "fr-fr", "pl-pl", "pt-br",
        "it-it", "ru-ru", "jp-jp", "kr-kr", "zh-cn", "zh-tw", "cz-cz",
        "hu-hu", "tr-tr", "ar-ar", "th-th", "ua-ua",
    )
    for line in DIALOGUE_LINES:
        lid = line["id"]
        entry: dict[str, Any] = {}
        if line["speaker"] == "v":
            en_fem = f"./audio/en/{lid}_fem.ogg" if (AUDIO_EN_DIR / f"{lid}_fem.ogg").is_file() else f"./audio/es/{lid}_fem.ogg"
            en_male = f"./audio/en/{lid}_male.ogg" if (AUDIO_EN_DIR / f"{lid}_male.ogg").is_file() else f"./audio/es/{lid}_male.ogg"
            for loc in all_locales:
                if loc in ("es-es", "es-mx"):
                    entry[loc] = {
                        "fem": {"file": f"./audio/es/{lid}_fem.ogg", "subtitle": line["es_sub"]},
                        "male": {"file": f"./audio/es/{lid}_male.ogg", "subtitle": line["es_sub"]},
                    }
                else:
                    entry[loc] = {
                        "fem": {"file": en_fem, "subtitle": line["en_sub"]},
                        "male": {"file": en_male, "subtitle": line["en_sub"]},
                    }
        else:
            en_file = f"./audio/en/{lid}.ogg" if (AUDIO_EN_DIR / f"{lid}.ogg").is_file() else f"./audio/es/{lid}.ogg"
            for loc in all_locales:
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

    tasks: list[tuple[str, Any]] = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as pool:
        for spec in SFX_SPECS:
            fut = pool.submit(_generate_one_sfx, api_key, ffmpeg_bin, spec, bool(args.force))
            tasks.append((f"sfx:{spec['id']}", fut))

        for line in DIALOGUE_LINES:
            lid = line["id"]
            spk = line["speaker"]
            if spk == "v":
                for gender in ("fem", "male"):
                    v_key = f"v_{gender}"
                    for lang, out_dir in (("en", AUDIO_EN_DIR), ("es", AUDIO_ES_DIR)):
                        if lang not in target_langs:
                            continue
                        dst = out_dir / f"{lid}_{gender}.ogg"
                        fut = pool.submit(
                            _generate_one_tts,
                            api_key,
                            ffmpeg_bin,
                            active_voices[v_key][lang],
                            lang,
                            line[f"{lang}_tts"],
                            dst,
                            force_voices,
                        )
                        tasks.append((f"voice:{lid}:{lang}:{gender}", fut))
            else:
                for lang, out_dir in (("en", AUDIO_EN_DIR), ("es", AUDIO_ES_DIR)):
                    if lang not in target_langs:
                        continue
                    dst = out_dir / f"{lid}.ogg"
                    fut = pool.submit(
                        _generate_one_tts,
                        api_key,
                        ffmpeg_bin,
                        active_voices[spk][lang],
                        lang,
                        line[f"{lang}_tts"],
                        dst,
                        force_voices,
                    )
                    tasks.append((f"voice:{lid}:{lang}", fut))

        durations: dict[str, Any] = {"sfx": {}, "voices": {}}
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
