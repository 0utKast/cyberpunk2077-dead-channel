"""
Generates CR2W JSON sources for Canal Muerto / Dead Channel (Phase 0 — Vertical Slice):
  - wolvenkit_src/archive/dead_channel/journal/dead_channel.journal.json
  - wolvenkit_src/archive/dead_channel/localization/en-us.json.json
  - wolvenkit_src/archive/dead_channel/localization/es-es.json.json
"""

from __future__ import annotations

import json
from pathlib import Path
from typing import Any

MOD_ROOT = Path(__file__).resolve().parent.parent
WK_ARCHIVE = MOD_ROOT / "wolvenkit_src" / "archive" / "dead_channel"

LOC_STRINGS: dict[str, tuple[str, str]] = {
    # (en-us, es-es)
    # --- Items & Iconic Weapon ---
    "dc_item_pass_name": ("Coffin 44 Thermal Strip", "Tira Térmica Ataúd 44"),
    "dc_item_pass_desc": (
        "Warm thermal receipt spat out by a capsule-hotel dot printer: 'ROOM 44 // KUANG-0 AUTHORIZED // HARDWIRE REQUIRED'.",
        "Recibo de papel térmico recién impreso en el hotel cápsula: «HAB. 44 // KUANG-0 AUTORIZADO // ENLACE POR CABLE».",
    ),
    "dc_item_rom_name": ("ROM Cartridge «Kuang-0»", "Cartucho ROM «Kuang-0»"),
    "dc_item_rom_desc": (
        "Heavy 1984 silicon diagnostic cassette. Requires a physical deck port and dermal electrodes—useless over Night City's wireless grid.",
        "Pesado casete de diagnóstico en silicio de 1984. Solo funciona enchufado por cable a una consola física con electrodos dérmicos.",
    ),
    "dc_weapon_needle_name": ("Kisaragi Needle", "Aguja de Kisaragi"),
    "dc_weapon_needle_desc": (
        "Custom M-10AF Lexington pulled from the 1986-X magnetic archive in Kabuki, chambered with neurotoxin-laced rounds.",
        "M-10AF Lexington recuperada del archivo magnético 1986-X en Kabuki, recalibrada con proyectiles trazados con neurotoxina.",
    ),
    "dc_weapon_needle_ability": (
        "KISARAGI NEEDLE: +20 Chemical/Neurotoxin damage, +14% Crit Chance, and 20% faster reload.",
        "AGUJA DE KISARAGI: +20 de daño químico/neurotóxico, +14 % de probabilidad de crítico y recarga un 20 % más rápida.",
    ),
    # --- Journal Quest, Objectives, Descriptions & Codex ---
    "dc_quest_p0_title": (
        "Dead Channel: The Alley and the Payphone",
        "Canal Muerto: El Callejón y la Cabina",
    ),
    "dc_obj_p0_01": (
        "Find the 1986-X Magnetic Archive Terminal in Kabuki and jack in.",
        "Localiza el Archivo Magnético 1986-X en Kabuki y conéctate.",
    ),
    "dc_desc_p0_01": (
        "V has found a pre-DataKrash 1986-X magnetic sarcophagus beneath a Kabuki overpass containing the neural recording of Vance 'Zero' Kovacs. Wire into the deck to relive his off-grid run—each completed tape unlocks a real weapon and Eddie cache here in Night City.",
        "V ha localizado bajo un puente de Kabuki el sarcófago magnético 1986-X anterior al DataKrash con la grabación neuronal de Vance «Cero» Kovacs. Conéctate para revivir su incursión sin red: cada cinta completada desbloquea un alijo real de equipo en Night City.",
    ),
    "dc_obj_p0_02": (
        "Walk down Grey Dock alley and answer the ringing public payphone.",
        "Avanza por Dársena Gris y descuelga la cabina telefónica que suena.",
    ),
    "dc_desc_p0_02": (
        "There is no wireless network here—no holophone, no quickhacks. Move along the rain-soaked dockside booths and pick up the handset when a line rings.",
        "Aquí no existe cobertura móvil ni red inalámbrica. Camina por el callejón lluvioso junto a la hilera de cabinas públicas y descuelga cuando suene una línea fija.",
    ),
    "dc_obj_p0_03": (
        "Enter Coffin 44 Capsule Hotel and inspect the green-phosphor CRT desk.",
        "Entra en el Hotel Cápsula Ataúd 44 e inspecciona el monitor CRT.",
    ),
    "dc_desc_p0_03": (
        "Rime left a thermal printout and a heavy Kuang-0 ROM cartridge inside Coffin 44 at the north end of Grey Dock.",
        "Escarcha dejó un recibo térmico y el cartucho ROM «Kuang-0» esperando en el escritorio del Hotel Cápsula Ataúd 44, al fondo norte del callejón.",
    ),
    "dc_obj_p0_04": (
        "Insert the Kuang-0 ROM cartridge into the hardwire console and jack in.",
        "Inserta el cartucho «Kuang-0» en la consola cableada y conéctate.",
    ),
    "dc_desc_p0_04": (
        "Plug your deck directly into the wall port inside Coffin 44 to project into The Grid's test sector.",
        "Coloca los electrodos y enchufa la consola físicamente al puerto de pared de Ataúd 44 para proyectarte dentro de la sala de prueba de La Rejilla.",
    ),
    "dc_obj_p0_05": (
        "Cross The Grid walkway and calibrate the Ice Test Node.",
        "Cruza la pasarela de La Rejilla y calibra el Nodo de Hielo.",
    ),
    "dc_desc_p0_05": (
        "Test your hardwired neural projection across the monochrome grid and pulse the calibration pylon before unplugging.",
        "Recorre la pasarela geométrica del Ciberespacio monocromo y ejecuta el pulso de calibración sobre el nodo de prueba antes de desconectarte.",
    ),
    "dc_obj_p0_06": (
        "Use a 1986-X Return Anchor Terminal in Grey Dock to return to Kabuki.",
        "Usa una Terminal de Anclaje 1986-X en Dársena Gris para volver a Kabuki.",
    ),
    "dc_desc_p0_06": (
        "With the Grid link calibrated, unplug safely via the 1986-X Return Anchor near the south end of Grey Dock to restore your Night City gear.",
        "Con el enlace de La Rejilla calibrado, desconecta de forma segura desde la Terminal de Anclaje al sur de Dársena Gris para regresar a Night City.",
    ),
    "dc_desc_p0_done": (
        "You crossed into Grey Dock's off-grid 1984 environment, answered Rime's chained payphones without wireless comms, tested the Kuang-0 ROM deck inside The Grid, and returned to Kabuki with 1,200 E$ and the iconic pistol Kisaragi Needle.",
        "Cruzaste al entorno aislado de Dársena Gris, contestaste las cabinas encadenadas de Escarcha sin red inalámbrica, probaste el cartucho ROM «Kuang-0» en La Rejilla y regresaste a Kabuki con 1.200 €$ y la pistola icónica «Aguja de Kisaragi».",
    ),
    "dc_shard_p0_title": (
        "COFFIN 44 THERMAL STRIP // 1984 WIRE PROTOCOL",
        "TIRA TÉRMICA ATAÚD 44 // PROTOCOLO CABLEADO 1984",
    ),
    "dc_shard_p0_text": (
        "ROOM 44 — CAPSULE BUNK TERMINAL\nNO CARRIER ON CELLULAR BANDS // NO WIRELESS SUBNET\n\n1. All urban contact outside buildings runs through public coin exchanges. Walk past a booth and the line tracks forward.\n2. Decks require physical electrodes and wall sockets. Never attempt ungrounded scans.\n3. Diagnostic cartridge KUANG-0 contains trace routines for Ice calibration inside Sector Zero.",
        "HABITACIÓN 44 — TERMINAL DE CÁPSULA\nSIN PORTADORA CELULAR // CERO SUBRED INALÁMBRICA\n\n1. Todo contacto exterior en Dársena Gris circula por centralitas físicas de monedas. Si ignoras una cabina, el timbre salta a la siguiente.\n2. Ninguna consola opera por aire: exige toma mural y electrodos físicos.\n3. El cartucho ROM KUANG-0 aloja rutinas de calibración contra Hielo en el Sector Cero de La Rejilla.",
    ),
    # --- Mappins, Banners, Blackout Warnings, Prompts & Dialogs ---
    "dc_mappin_p0_kabuki": ("1986-X Archive Terminal (Dead Channel)", "Archivo 1986-X (Canal Muerto)"),
    "dc_mappin_p0_alley_phone": ("Grey Dock: Ringing Payphone", "Dársena Gris: Cabina Telefónica"),
    "dc_mappin_p0_crt": ("Coffin 44: CRT & Thermal Printer", "Ataúd 44: Monitor CRT e Impresora"),
    "dc_mappin_p0_deck": ("Coffin 44: Hardwired Console Port", "Ataúd 44: Puerto de Consola por Cable"),
    "dc_mappin_p0_ice": ("The Grid: Ice Calibration Node", "La Rejilla: Nodo de Calibración de Hielo"),
    "dc_mappin_p0_return": ("1986-X Return Anchor (Kabuki)", "Terminal de Retorno 1986-X (Kabuki)"),
    "dc_banner_p0_start": (
        "[DEAD CHANNEL] 1986-X magnetic archive detected in Kabuki",
        "[CANAL MUERTO] Archivo magnético 1986-X detectado en Kabuki",
    ),
    "dc_banner_p0_blackout": (
        "[OFF-GRID] No mobile coverage — Wired network only",
        "[SIN RED] Sin cobertura móvil — Red únicamente por cable",
    ),
    "dc_msg_no_phone": (
        "NO CELLULAR SIGNAL // Wired payphones & CRT terminals only",
        "SIN COBERTURA MÓVIL // Usa cabinas públicas y terminales fijos",
    ),
    "dc_msg_no_quickhack": (
        "NO WIRELESS SUBNET // Plug deck into a physical port",
        "SIN WI-FI // Conecta tu consola físicamente a un puerto de pared",
    ),
    "dc_banner_p0_crt_read": (
        "[COFFIN 44] Kuang-0 ROM cartridge acquired — Plug it into the illuminated wall port on your right",
        "[ATAÚD 44] Cartucho ROM «Kuang-0» recogido — Conéctalo al puerto iluminado de la pared derecha",
    ),
    "dc_banner_p0_grid_enter": (
        "[THE GRID] Hardwire link active — Calibrate the Ice Test Node",
        "[LA REJILLA] Enlace por cable activo — Calibra el Nodo de Hielo",
    ),
    "dc_banner_p0_ice_done": (
        "[THE GRID] Calibration complete — Unplugging back to Coffin 44",
        "[LA REJILLA] Calibración completada — Volviendo a Ataúd 44",
    ),
    "dc_banner_p0_complete": (
        "[DEAD CHANNEL] Phase 0 complete (+1,200 E$ & Kisaragi Needle)",
        "[CANAL MUERTO] Fase 0 completada (+1.200 €$ y «Aguja de Kisaragi»)",
    ),
    "dc_hub_kabuki_title": ("1986-X Magnetic Tape Archive", "Archivo de Cinta Magnética 1986-X"),
    "dc_act_kabuki_enter": ("Wire electrodes into 1986-X Archive", "Conectar electrodos al Archivo 1986-X"),
    "dc_hub_payphone_title": ("Public Coin Payphone", "Cabina Telefónica Pública"),
    "dc_act_payphone_pickup": ("Pick up ringing handset", "Descolgar auricular"),
    "dc_hub_crt_title": ("Coffin 44 CRT & Thermal Printer", "Monitor CRT e Impresora Térmica"),
    "dc_act_crt_read": ("Read CRT & collect Kuang-0 ROM", "Leer monitor CRT y recoger cartucho ROM"),
    "dc_hub_deck_title": ("Hardwired Deck Wall Port", "Puerto de Pared para Consola"),
    "dc_act_deck_jackin": ("Insert Kuang-0 ROM & jack in via cable", "Insertar ROM «Kuang-0» y conectar por cable"),
    "dc_hub_ice_title": ("Grid Ice Calibration Node", "Nodo de Calibración de Hielo"),
    "dc_act_ice_calibrate": ("Run Kuang-0 calibration pulse", "Ejecutar pulso de calibración Kuang-0"),
    "dc_hub_return_title": ("1986-X Return Anchor", "Terminal de Retorno 1986-X"),
    "dc_act_return_kabuki": ("Unplug & return to Kabuki", "Desconectar y regresar a Kabuki"),
    "dc_choice_p0_who": (
        "How are you ringing street booths along this whole alley?",
        "¿Cómo haces sonar las cabinas públicas una detrás de otra?",
    ),
    "dc_choice_p0_toxin": (
        "Street clinics gave up on the toxin... what kind of surgery are they offering?",
        "Las clínicas me desahuciaron por la toxina... ¿qué operación me ofrecen?",
    ),
    "dc_choice_p0_accept": (
        "I've got nothing to lose. Heading into Coffin 44 for your test.",
        "No tengo nada que perder. Voy al Ataúd 44 a pasar la prueba.",
    ),
    "dc_choice_p0_pod": (
        "What's the point of going back into Coffin 44? I'm 14 days overdue.",
        "¿Qué sentido tiene volver al Ataúd 44 tras 14 días de impago?",
    ),
    "dc_hint_skip_line": ("Skip line", "Saltar línea"),
    "dc_speaker_v": ("V", "V"),
    "dc_speaker_zero": ("Zero", "Cero"),
    "dc_speaker_rime": ("Rime", "Escarcha"),
    "dc_speaker_narrator": ("Narrator", "Narrador"),
    "dc_msg_tape_bounds": (
        "[1986-X ARCHIVE] Edge of recorded neural memory — Stay within the scene",
        "[ARCHIVO 1986-X] Límite de memoria grabada — Permanece en el escenario",
    ),
    "dc_banner_v030_ready": (
        "[DEAD CHANNEL — ACT I] Remastered Act I track ready at Kabuki 1986-X Archive",
        "[CANAL MUERTO — ACTO I] Pista remasterizada del Acto I lista en el Archivo 1986-X",
    ),
    "dc_act_kabuki_replay": (
        "Rewind & replay Act I on 1986-X Archive",
        "Rebobinar y reproducir Acto I en Archivo 1986-X",
    ),
    "dc_hub_bar_door_title": ("«The Broken Beacon» Bar", "Bar «El Faro Roto»"),
    "dc_act_bar_enter": ("Open door and enter The Broken Beacon", "Entrar en El Faro Roto"),
    "dc_hub_alley_return_title": ("Exit to Grey Dock", "Salida a Dársena Gris"),
    "dc_act_alley_return": ("Step back into the payphone alley", "Volver al callejón de cabinas"),
    "dc_hub_yard_door_title": ("Back Freight Alley Access", "Acceso al Callejón Trasero"),
    "dc_act_yard_enter": ("Go out to the Back Freight Alley", "Salir al Callejón Trasero de Carga"),
    "dc_hub_clinic_door_title": ("Dr. Koga's Clinic", "Clínica del Dr. Koga"),
    "dc_act_clinic_enter": ("Enter the underground operating clinic", "Entrar al quirófano subterráneo"),
    # --- Acto I (Dársena Gris): NPCs, Objetos, Pistola Icónica, Misión, Pines y Mensajes ---
    "dc_npc_sable_name": ("Sable", "Sable"),
    "dc_npc_vasko_name": ("Vasko", "Vasko"),
    "dc_npc_koga_name": ("Dr. Koga", "Dr. Koga"),
    "dc_npc_mercer_name": ("Colonel Mercer", "Coronel Mercer"),
    "dc_npc_goro_name": ("Goro", "Goro"),
    "dc_npc_mako_name": ("Mako", "Mako"),
    "dc_speaker_sable": ("Sable", "Sable"),
    "dc_speaker_vasko": ("Vasko", "Vasko"),
    "dc_speaker_koga": ("Dr. Koga", "Dr. Koga"),
    "dc_speaker_mercer": ("Colonel Mercer", "Coronel Mercer"),
    "dc_speaker_goro": ("Goro", "Goro"),
    "dc_item_relaykey_name": ("Copper Relay Override Key", "Llave de Relé de Cobre"),
    "dc_item_relaykey_desc": (
        "Heavy brass-and-bakelite keycap for the Grey Dock freight-yard hardwire breaker box. Cuts right through three-phase substation locks.",
        "Llave mecánica de baquelita y cobre para la caja de registro del Callejón de Carga. Abre el puente eléctrico de alta tensión sin usar red inalámbrica.",
    ),
    "dc_item_sensoratape_name": ("Sensora Magtape Contract «Act II»", "Cinta Magnética «Sensora» (Acto II)"),
    "dc_item_sensoratape_desc": (
        "Sealed reel-to-reel contract tape stamped GENEVA WATCH // SENSORA VAULT. Contains physical entry vectors once Zero heals.",
        "Carrete magnético sellado de Mercer y Escarcha: coordenadas de acceso cableado hacia la bóveda de Sensora y la ubicación del cartucho ROM de Hex.",
    ),
    "dc_weapon_mirror_name": ("Sable's Mirror", "Espejo de Sable"),
    "dc_weapon_mirror_desc": (
        "Brushed-steel JKE-X2 Kenshin tuned by Sable for quiet wetwork in Grey Dock. Draws charged bursts without digital optics telemetry.",
        "Pistola tecnológica JKE-X2 Kenshin calibrada por Sable para trabajos limpios en Dársena Gris. Dispara ráfagas cargadas sin telemetría inalámbrica.",
    ),
    "dc_weapon_mirror_ability": (
        "SABLE'S MIRROR: +26 Electrical damage, +16% Crit Chance, and 22% faster reload.",
        "ESPEJO DE SABLE: +26 de daño eléctrico, +16 % de probabilidad de crítico y recarga un 22 % más rápida.",
    ),
    "dc_quest_a1_title": (
        "Dead Channel — Act I: Grey Dock & The Pale Clinic",
        "Canal Muerto — Acto I: Dársena Gris y La Clínica",
    ),
    "dc_obj_a1_01": (
        "Return to the 1986-X Archive in Kabuki to trace Rime's new wire signal.",
        "Vuelve al Archivo 1986-X en Kabuki y sigue el nuevo enlace de Escarcha.",
    ),
    "dc_desc_a1_01": (
        "Calibrating the Kuang-0 ROM unlocked a deeper copper trunk inside Vance 'Zero' Kovacs' 1986-X recording: his desperate alliance with Colonel Mercer and Sable to heal his burned synapses and uncover why Clara vanished. Wire in at Kabuki.",
        "Calibrar la ROM Kuang-0 desbloqueó una pista más honda en la cinta 1986-X de Vance «Cero» Kovacs: su pacto desesperado con el Coronel Mercer y Sable para reconstruir sus sinapsis quemadas y descubrir qué ocurrió con Clara. Conéctate en Kabuki.",
    ),
    "dc_obj_a1_02": (
        "Answer the ringing payphone chain along Grey Dock alley.",
        "Contesta la nueva llamada en la hilera de cabinas de Dársena Gris.",
    ),
    "dc_desc_a1_02": (
        "Rime is routing you over copper landlines beneath the rain. Walk past the four glass booths in Grey Dock and pick up the handset.",
        "Escarcha te guía por centralitas fijas de cobre bajo la lluvia. Avanza por las cuatro cabinas públicas de Dársena Gris y descuelga.",
    ),
    "dc_obj_a1_03": (
        "Enter «The Broken Beacon» bar through the west door and speak with Vasko.",
        "Entra en el Bar «El Faro Roto» por la puerta oeste y habla con Vasko.",
    ),
    "dc_desc_a1_03": (
        "Open the west industrial door on Grey Dock alley to step into the smoke-filled Broken Beacon tavern and ask bartender Vasko where your contact waits.",
        "Cruza la puerta metálica oeste en Dársena Gris para entrar en la taberna subterránea «El Faro Roto» y pregunta al tabernero Vasko dónde espera tu contacto.",
    ),
    "dc_obj_a1_04": (
        "Meet Sable in the north corner booth of The Broken Beacon.",
        "Reúnete con Sable en el reservado norte de «El Faro Roto».",
    ),
    "dc_desc_a1_04": (
        "Speak with the silver-eyed mercenary Sable in the corner booths to claim the copper relay key for the back freight alley.",
        "Habla con Sable, la mercenaria de ópticas selladas, en las mesas del rincón para recibir la llave eléctrica de cobre del callejón trasero.",
    ),
    "dc_obj_a1_05": (
        "Exit out back into the Freight Alley (short the copper relay or neutralize Goro and Mako).",
        "Sal al Callejón Trasero de Carga (puentea el relé o neutraliza a Goro y Mako).",
    ),
    "dc_desc_a1_05": (
        "Use the bar's rear exit into the industrial freight alley. Wire your copper key into the breaker box near the wall to overload the HV capacitor on Goro and Mako, or neutralize them from cover.",
        "Sal por la puerta trasera del bar al patio industrial de carga. Usa la llave de cobre en la caja eléctrica junto al muro para sobrecargar el condensador contra Goro y Mako, o abátelos desde cobertura.",
    ),
    "dc_obj_a1_06": (
        "Cross the heavy steel door into Dr. Koga's Nerve Clinic and undergo surgery.",
        "Cruza la puerta hacia la Clínica del Dr. Koga y habla con él.",
    ),
    "dc_desc_a1_06": (
        "Pass through the metal clinic door on the northwest side of the yard to have Dr. Koga splice Zero's burned nerves back together.",
        "Entra por la puerta metálica del patio al quirófano clandestino del Dr. Koga para reparar las sinapsis quemadas de Cero sin red inalámbrica.",
    ),
    "dc_obj_a1_07": (
        "Cross the clinic rear door and negotiate the Sensora contract with Colonel Mercer.",
        "Cruza la puerta de la clínica y negocia el contrato de Sensora con el Coronel Mercer.",
    ),
    "dc_desc_a1_07": (
        "With your nerves stabilized—and Koga's secret warning about four missing hours tied to Clara—step through the clinic's side door into Mercer's private room and negotiate his terms.",
        "Con las sinapsis estables —y tras la confesión secreta de Koga sobre las cuatro horas amputadas acerca de Clara—, pasa por la puerta lateral de la clínica hacia la sala privada del Coronel Mercer y negocia sus condiciones.",
    ),
    "dc_obj_a1_08": (
        "Use the back exit in Mercer's room to verify your electrodes and return to Kabuki.",
        "Sal por la puerta del fondo de la sala de Mercer para verificar electrodos y regresar a Kabuki.",
    ),
    "dc_desc_a1_08": (
        "Walk out through the back exit of Mercer's room to verify hardwired bandwidth with Rime and unplug directly to Zero's cache in Kabuki.",
        "Sal directamente por la puerta del fondo de la sala de Mercer para verificar el enlace por cable con Escarcha y desconectar de vuelta al alijo de Cero en Kabuki.",
    ),
    "dc_desc_a1_done": (
        "You survived Grey Dock's back-alley ambush, met Sable, Vasko, and Colonel Mercer, uncovered Dr. Koga's missing four-hour memory file, and returned to Kabuki armed with 2,500 E$ and Sable's Mirror.",
        "Superaste la emboscada del callejón trasero en Dársena Gris, conociste a Sable, Vasko y el Coronel Mercer, descubriste el historial de las cuatro horas amputadas por el Dr. Koga y regresaste a Kabuki con 2.500 €$ y «Espejo de Sable».",
    ),
    "dc_shard_a1_koga_name": (
        "KOGA SURGICAL LOG // FOUR-HOUR EXCISION SCAR",
        "HISTORIAL CLÍNICO KOGA // CICATRIZ DE CUATRO HORAS",
    ),
    "dc_shard_a1_koga_text": (
        "PATIENT: V. KOVACS ('ZERO')\nDIAGNOSIS: Targeted mycotoxin burnout + surgical clean-room excision.\n\nClinical note: Nerve lesions are inconsistent with street poisoning. Exactly four hours of frontal-parietal memory indexes were burned cleanly out—likely after brushing an orbital gateway linked to 'CLARA'. Do not disclose unless paid double.",
        "PACIENTE: V. KOVACS («CERO»)\nDIAGNÓSTICO: Quemadura por micotoxina selectiva + resección limpia.\n\nNota clínica: Las lesiones no encajan con veneno de muelle. Faltan exactamente cuatro horas de memoria indexada arrancadas con precisión quirúrgica tras rozar un nodo orbital ligado a «CLARA». Mantener reserva frente al Coronel.",
    ),
    "dc_shard_a1_sensora_name": (
        "SENSORA CONTRACT BRIEF // WIRE PROTOCOL ACT II",
        "EXPEDIENTE SENSORA // CONTRATO POR CABLE ACTO II",
    ),
    "dc_shard_a1_sensora_text": (
        "EMPLOYER ACCOUNT: GENEVA BLIND TRUST // BROKER: COL. MERCER\nFIELD PARTNER: SABLE (SimStim Relay Active)\n\nObjective: Infiltrate the subterranean Sensora Pyramid under copper hardwire lock and extract the read-only construct cartridge ('HEX'). No wireless scans inside.",
        "CUENTA PATRONAL: FIDEICOMISO GINEBRA // INTERMEDIARIO: CORONEL MERCER\nSOCIA DE CAMPO: SABLE (Enlace SimStim preparado)\n\nObjetivo: Infiltrar la Pirámide subterránea Sensora bajo aislamiento cableado para extraer el cartucho ROM de solo lectura («HEX»).",
    ),
    "dc_mappin_a1_kabuki": ("1986-X Archive (Act I — Grey Dock)", "Archivo 1986-X (Acto I — Dársena Gris)"),
    "dc_mappin_a1_phone": ("Grey Dock: Ringing Payphone", "Dársena Gris: Cabina Telefónica"),
    "dc_mappin_a1_west_door": ("West Door: Enter The Broken Beacon", "Puerta Oeste: Bar «El Faro Roto»"),
    "dc_mappin_a1_vasko": ("The Broken Beacon: Vasko", "Bar «El Faro Roto»: Vasko"),
    "dc_mappin_a1_sable": ("The Broken Beacon: Sable", "Bar «El Faro Roto»: Sable"),
    "dc_mappin_a1_back_door": ("Rear Exit: Back Freight Alley", "Puerta Trasera: Callejón de Carga"),
    "dc_mappin_a1_east_door": ("East Door: Back Freight Alley", "Puerta Este: Callejón Trasero"),
    "dc_mappin_a1_yard": ("Back Alley: Relay / Ambuscade", "Callejón Trasero: Relé / Emboscada"),
    "dc_mappin_a1_clinic_door": ("Steel Door: Dr. Koga's Clinic", "Puerta Metálica: Clínica del Dr. Koga"),
    "dc_mappin_a1_koga": ("Nerve Clinic: Dr. Koga", "Clínica Nerviosa: Dr. Koga"),
    "dc_mappin_a1_mercer": ("Clinic Backroom: Colonel Mercer", "Clínica: Coronel Mercer"),
    "dc_mappin_a1_mercer_back_exit": ("Back Exit: Return to Kabuki", "Salida Trasera: Regresar a Kabuki"),
    "dc_mappin_a1_console": ("Clinic: Electrode Test Console", "Clínica: Consola de Electrodos"),
    "dc_mappin_a1_return": ("1986-X Return Anchor (Kabuki)", "Terminal de Retorno 1986-X (Kabuki)"),
    "dc_banner_a1_start": (
        "[DEAD CHANNEL — ACT I] Copper trunk active at Kabuki 1986-X Archive",
        "[CANAL MUERTO — ACTO I] Enlace de Dársena Gris abierto en el Archivo 1986-X",
    ),
    "dc_banner_a1_relay_boom": (
        "[COPPER RELAY] HV Capacitor overloaded — Goro & Mako shocked!",
        "[RELÉ DE COBRE] Sobrecarga eléctrica en el patio — ¡Goro y Mako alcanzados!",
    ),
    "dc_banner_a1_yard_clear": (
        "[GREY DOCK] Back Freight Alley secured — Nerve Clinic open ahead",
        "[DÁRSENA GRIS] Callejón trasero despejado — Clínica Nerviosa abierta al fondo",
    ),
    "dc_banner_a1_surgery": (
        "[NERVE CLINIC] Synaptic splice complete — 4-hour memory gap logged",
        "[CLÍNICA NERVIOSA] Reparación sináptica completada — Informe de Koga guardado",
    ),
    "dc_banner_a1_contract": (
        "[ACT I BRIEF] Sensora magtape secured — Use the back exit to return to Kabuki",
        "[EXPEDIENTE ACTO I] Cinta de Sensora recogida — Sal por el fondo hacia Kabuki",
    ),
    "dc_banner_a1_electrodes": (
        "[HARDWIRE LINK] Full synaptic bandwidth confirmed — Return to Kabuki",
        "[ENLACE POR CABLE] Ancho de banda al 100 % — Regresa a Kabuki",
    ),
    "dc_banner_a1_complete": (
        "[DEAD CHANNEL] Act I Complete (+2,500 E$ & Sable's Mirror)",
        "[CANAL MUERTO] Acto I completado (+2.500 €$ y «Espejo de Sable»)",
    ),
    "dc_hub_vasko_title": ("Vasko — The Broken Beacon", "Vasko — Bar «El Faro Roto»"),
    "dc_act_vasko_talk": ("Ask Vasko about Grey Dock and Sable", "Hablar con Vasko sobre Dársena Gris"),
    "dc_hub_sable_title": ("Sable — Mirror-Eyed Mercer Partner", "Sable — Mercenaria Espejada"),
    "dc_act_sable_talk": ("Meet Sable in the corner booth", "Hablar con Sable en el reservado"),
    "dc_hub_relay_title": ("Yard Copper Junction Box", "Caja de Registro de Cobre"),
    "dc_act_relay_surge": ("Use Copper Key & overload HV capacitor", "Conectar llave y sobrecargar condensador"),
    "dc_hub_koga_title": ("Dr. Koga — Underground Nerve Clinic", "Dr. Koga — Quirófano Clandestino"),
    "dc_act_koga_op": ("Sit for synaptic reconstruction", "Someterse a reconstrucción sináptica"),
    "dc_hub_mercer_title": ("Colonel Mercer & Sable", "Coronel Mercer y Sable"),
    "dc_act_mercer_talk": ("Discuss the Sensora contract", "Negociar contrato de Sensora"),
    "dc_hub_mercer_back_exit_title": ("Back Exit — Return to Kabuki", "Salida Trasera — Fin del Acto I"),
    "dc_act_mercer_back_exit": ("Verify electrodes & return to Kabuki", "Verificar electrodos y regresar a Kabuki"),
    "dc_hub_cec_title": ("Clinic Electrode Diagnostic Console", "Consola Diagnóstica de Electrodos"),
    "dc_act_cec_test": ("Plug electrodes & verify bandwidth with Rime", "Conectar electrodos y verificar enlace"),
    "dc_choice_a1_phone_who": (
        "Why send me into a tavern in Grey Dock instead of telling me straight over the wire?",
        "¿Por qué me mandas a una taberna en lugar de explicármelo directamente por cable?",
    ),
    "dc_choice_a1_phone_go": (
        "Understood. Heading through the west arch into The Broken Beacon.",
        "Entendido. Cruzo el arco oeste hacia «El Faro Roto».",
    ),
    "dc_choice_a1_sable_eyes": (
        "Who backs Colonel Mercer... and what are my odds on Koga's table?",
        "¿Para quién trabaja Mercer y qué riesgo corre mi cirugía con Koga?",
    ),
    "dc_choice_a1_sable_clara": (
        "A manifest with Clara's courier tag slipped out of your lapel—what's the link?",
        "Llevas un albarán con el código de Clara... ¿qué hacía en el hangar de Mercer?",
    ),
    "dc_choice_a1_sable_go": (
        "Deal. Hand over that relay key—I'll clear the alley and meet you on Koga's bench.",
        "Acepto el contrato. Dame la llave y nos vemos en el quirófano de Koga.",
    ),
    "dc_choice_a1_vasko_yard": (
        "Who are the armed men waiting in the alley toward Dr. Koga's clinic?",
        "¿Quiénes son esos tipos armados del callejón hacia la clínica de Koga?",
    ),
    "dc_choice_a1_vasko_sable": (
        "Who is the woman in sealed lenses, and what does Koga actually do?",
        "¿Quién es esa mujer de gafas selladas y qué hace Koga exactamente?",
    ),
    "dc_choice_a1_vasko_go": (
        "Thanks for laying the cards out, Vasko. Heading over to settle the deal with Sable.",
        "Gracias por el aviso, Vasko. Voy a negociar la operación con Sable.",
    ),
    "dc_choice_a1_mercer_who": (
        "You paid for my nerves—what is the Sensora Pyramid and what's inside that cartridge?",
        "¿Quién controla esa Pirámide Sensora y qué hay dentro del cartucho ROM?",
    ),
    "dc_choice_a1_mercer_tox": (
        "Koga found a surgical 4-hour memory excision. Did Geneva order that too?",
        "Koga halló un corte quirúrgico de 4 horas. ¿Tu división ordenó tapar lo de Clara?",
    ),
    "dc_choice_a1_mercer_deal": (
        "Deal. Keep my cut clean and lock Rime onto the Sensora wire.",
        "Trato hecho. Mantén mi parte limpia y prepara el enlace hacia Sensora.",
    ),
    "dc_choice_a1_mercer_skeptic": (
        "I'll run the Sensora wire—not because I trust your leash, but for answers on Clara.",
        "Haré el golpe a Sensora, pero por respuestas sobre Clara, no porque me fíe de ti.",
    ),
    # ------------------------------------------------------------------
    # v0.4.0 — Terminal Analógico CRT 1984 + Hub Kabuki + 10 Expedientes
    # ------------------------------------------------------------------
    "dc_crt_banner_title": (
        "1986-X MAGNETIC SARCOPHAGUS // ANALOG ARCHIVE",
        "SARCÓFAGO MAGNÉTICO 1986-X // ARCHIVO ANALÓGICO",
    ),
    "dc_crt_banner_sub": (
        "OFF-GRID LOCAL NODE · 1984 MAGNETIC TAPE MEMORY · PRE-DATAKRASH BUFFER",
        "NODO LOCAL DESCONECTADO DE LA RED · MEMORIA EN CINTA DE 1984 · PRE-DATAKRASH",
    ),
    "dc_crt_dir_header": (
        "TAPE DIRECTORY [22 FILES]",
        "DIRECTORIO DE CINTA [22 EXPEDIENTES]",
    ),
    "dc_crt_locked_title": (
        "[MAGNETIC LOCK // TAPE TRACK SEALED]",
        "[BLOQUEO MAGNÉTICO // PISTA AÚN SELLADA]",
    ),
    "dc_crt_locked_body": (
        "This magnetic sector on reel 1986-X is still encrypted. Keep advancing through Grey Dock, survive its ambushes, or inspect local CRT terminals and medical reports to unlock this file.",
        "Este sector magnético de la cinta 1986-X sigue encriptado. Sigue avanzando por Dársena Gris, sobrevive a sus emboscadas o examina los terminales CRT e informes locales para desbloquear este expediente.",
    ),
    "dc_crt_page_1_of_2": (
        "PAGE 1 / 2",
        "PÁGINA 1 / 2",
    ),
    "dc_crt_page_2_of_2": (
        "PAGE 2 / 2",
        "PÁGINA 2 / 2",
    ),
    "dc_crt_status_unlocked": (
        "STATUS: READ VERIFIED",
        "ESTADO: LECTURA VERIFICADA",
    ),
    "dc_crt_status_locked": (
        "STATUS: TRACK SEALED",
        "ESTADO: PISTA SELLADA",
    ),
    "dc_crt_nav_hint": (
        "[W/S or D-Pad Up/Down] Select File   ·   [A/D or LB/RB] Flip Page   ·   [ESC / B] Close CRT",
        "[W/S o D-Pad Arriba/Abajo] Elegir archivo   ·   [A/D o LB/RB] Cambiar página   ·   [ESC / B] Cerrar CRT",
    ),
    "dc_crt_footer_tag": (
        "SYNCED WITH JOURNAL > SHARDS  ·  OFFLINE MAGNETIC STORAGE",
        "SINCRONIZADO CON DIARIO > PINCHOS  ·  SOPORTE MAGNÉTICO SIN CONEXIÓN",
    ),
    "dc_crt_prompt_kabuki": (
        "Access 1986-X Terminal",
        "Acceder al Terminal 1986-X",
    ),
    "dc_crt_prompt_read": (
        "Read 1984 CRT Archive",
        "Consultar Archivo CRT 1984",
    ),
    "dc_kabuki_hub_read_crt": (
        "Read 1986-X Analog Archive (1984 Context & Dossiers)",
        "Leer Archivo Analógico 1986-X (Contexto 1984 y Expedientes)",
    ),
    "dc_kabuki_hub_jack_in_start": (
        "Engage magnetic tape — Jack into Grey Dock (1984)",
        "Conectar cinta magnética — Entrar en Dársena Gris (1984)",
    ),
    "dc_kabuki_hub_jack_in_resume": (
        "Resume Grey Dock magnetic link (1984)",
        "Reanudar enlace en Dársena Gris (1984)",
    ),
    "dc_kabuki_hub_leave": (
        "Step away from sarcophagus",
        "Apartarse del sarcófago",
    ),
    # Expediente 01 (Desbloqueado desde Kabuki)
    "dc_doc_01_file": (
        "01 // 1984 PROTOCOL",
        "01 // PROTOCOLO 1984",
    ),
    "dc_doc_01_title": (
        "FILE 01: THE 1986-X SARCOPHAGUS & THE YEAR 1984",
        "EXPEDIENTE 01: EL SARCÓFAGO 1986-X Y EL AÑO 1984",
    ),
    "dc_doc_01_meta": (
        "NODE: KABUKI-SUB-09  |  MEDIUM: PRE-DATAKRASH TAPE  |  CLEARANCE: INITIAL",
        "NODO: KABUKI-SUB-09  |  SOPORTE: CINTA PRE-DATAKRASH  |  ACCESO: INICIAL",
    ),
    "dc_doc_01_p1": (
        "What sits under this Kabuki bridge is no 2077 shard port—it is an off-grid 1986-X magnetic sarcophagus welded before the DataKrash shattered the old Net. Its twin-head tape deck holds a raw neural trace from October 1984, stripped of wireless protocols so NetWatch scanners see nothing but cold iron and rain.\n\nBecause no modern subnet reaches inside, V can replay the memory of an old hardwire jockey named Vance \"Zero\" Kovacs without tripping citywide ICE.",
        "Lo que descansa bajo este puente de Kabuki no es un puerto de pinchos de 2077: es un sarcófago magnético 1986-X sellado antes de que el DataKrash hiciera añicos la antigua Red. Su doble bobina guarda un rastro neuronal puro de octubre de 1984, aislado de toda señal inalámbrica para que los rastreadores de NetWatch solo lean chatarra fría bajo la lluvia.\n\nAl no depender de ninguna subred moderna, V puede revivir los recuerdos de un operador por cable llamado Vance «Cero» Kovacs sin activar alarmas corporativas.",
    ),
    "dc_doc_01_p2": (
        "TAPE RULES & CACHE LOCKERS:\nEvery reel of Zero's 1984 timeline mirrors a real neural imprint. Inside Grey Dock, wireless quickhacks do not exist—you navigate rain-soaked steel docks, vintage monochrome consoles, and hand-soldered locks by physical wire and grit.\n\nEach major chapter you complete inside the 1984 recording physically unlatches one sealed steel locker inside the Kabuki sarcophagus, awarding custom gear back in 2077 Night City. Read files 01 through 04 before you dive.",
        "REGLAS DE LA CINTA Y COMPARTIMENTOS:\nCada pista de 1984 reproduce una huella neuronal real. Dentro de Dársena Gris no existen los hackeos rápidos inalámbricos: solo hay acero húmedo, consolas monocromas y cerraduras soldadas a mano.\n\nCada bloque narrativo que completes en la memoria de 1984 abre físicamente un compartimento de acero aquí, en el sarcófago de Kabuki, entregándote equipo real en la Night City de 2077. Lee los archivos 01 al 04 antes de conectarte.",
    ),
    # Expediente 02 (Desbloqueado desde Kabuki)
    "dc_doc_02_file": (
        "02 // ZERO & CLARA",
        "02 // CERO Y CLARA",
    ),
    "dc_doc_02_title": (
        "FILE 02: VANCE 'ZERO' KOVACS & THE CLARA INCIDENT",
        "EXPEDIENTE 02: VANCE «CERO» KOVACS Y EL INCIDENTE CLARA",
    ),
    "dc_doc_02_meta": (
        "SUBJECT: KOVACS, VANCE  |  CALLSIGN: ZERO  |  TRAUMA: DORSAL BURNOUT",
        "SUJETO: KOVACS, VANCE  |  ALIAS: CERO  |  TRAUMA: DAÑO DORSAL Y CORTE TEMPORAL",
    ),
    "dc_doc_02_p1": (
        "In 1984, Vance \"Zero\" Kovacs worked the hardest contracts on the rim—cracking air-gapped vaults by direct coaxial line when digital thieves burned out at the perimeter. His last syndicate employers suspected him of skimming cold ledger keys and paid him back with a tailored neuro-mycotoxin injected straight through his dorsal socket.\n\nZero survived the coma with trembling fingers, ruined myelin insulation, and a nervous system locked out of every high-band deck on the docks.",
        "En 1984, Vance «Cero» Kovacs aceptaba los encargos más sucios de la cuenca portuaria: reventar bóvedas aisladas por cable coaxial directo allí donde otros ladrones caían quemados. Sus antiguos patronos sospecharon que había retenido copias de un libro contable negro y le pagaron con una micotoxina neuronal inyectada por su puerto dorsal.\n\nCero despertó del coma con pulso trémulo, la mielina quemada y el sistema nervioso bloqueado frente a cualquier consola de alto nivel.",
    ),
    "dc_doc_02_p2": (
        "THE DISAPPEARANCE OF CLARA:\nBefore the burnout, Zero shared cramped berth space and cold coffee with Clara—a sharp black-channel courier who always left a double-blind carrier tone before dropping off the map.\n\nThree weeks after Zero's collapse, Clara vanished without an extraction ping. Worse still, Zero's own medical tape shows an unnatural four-hour blank cut clean around her last call. Somebody didn't just cripple Zero—they carved four hours out of his head to bury where Clara was taken.",
        "LA DESAPARICIÓN DE CLARA:\nAntes del golpe, Cero compartía cápsulas estrechas y café recalentado con Clara, una mensajera de canales ocultos que nunca desaparecía sin dejar un tono de portadora cifrado.\n\nTres semanas después de la caída de Cero, Clara se esfumó sin rastro. Lo más inquietante figura en su propio historial médico: un hueco limpio de cuatro horas exactas alrededor de la última llamada de ella. Alguien no solo le quemó los nervios; le arrancó cuatro horas de memoria para ocultar adónde llevaron a Clara.",
    ),
    # Expediente 03 (Desbloqueado desde Kabuki)
    "dc_doc_03_file": (
        "03 // GREY DOCK",
        "03 // DÁRSENA GRIS",
    ),
    "dc_doc_03_title": (
        "FILE 03: GREY DOCK TOPOGRAPHY (OCTOBER 1984)",
        "EXPEDIENTE 03: TOPOGRAFÍA DE DÁRSENA GRIS (OCTUBRE DE 1984)",
    ),
    "dc_doc_03_meta": (
        "SECTOR: FREE PORT STRIP  |  LAW: PRIVATE GUNS  |  ATMOSPHERE: ACID RAIN",
        "SECTOR: ZONA PORTUARIA LIBRE  |  LEY: SEGURIDAD PRIVADA  |  CLIMA: LLUVIA ÁCIDA",
    ),
    "dc_doc_03_p1": (
        "Grey Dock sits between rusted container cranes and industrial steam vents—an unincorporated harbor strip where cold-war syndicates, orbital couriers, and burnt-out operators settle debts off the books. While Geneva Division and orbital cartels carve up hardware patents upstairs, Grey Dock runs on paper scrip, black optics, and hand-wired fuses.\n\nEvery stairwell reeks of wet concrete and ozone. When you run out of scrip in Grey Dock, nobody looks for your body.",
        "Dársena Gris sobrevive encajada entre grúas oxidadas y respiraderos de vapor industrial: una franja portuaria sin jurisdicción donde sindicatos clandestinos, correos orbitales y operadores quemados ajustan cuentas en metálico. Mientras la División Ginebra y los cárteles orbitales se reparten patentes en lo alto, Dársena Gris funciona con vales de papel, óptica usada y fusibles soldados a pulso.\n\nCada escalera huele a hormigón mojado y ozono. Quien se queda sin crédito en Dársena Gris desaparece con la marea.",
    ),
    "dc_doc_03_p2": (
        "PRIMARY ZONES ON THIS REEL:\n• COFFIN 44 CAPSULE HOTEL — Narrow steel berths humming above wet pipes, where Zero owes fourteen days of rent.\n• BROKEN BEACON BAR — Vasko's neutral dive bathed in bruised neon, where street brokers rent corner booths.\n• DR. KOGA'S CLINIC — Unlicensed surgical bay tucked behind dark alley shutters.\n• MERCER'S SAFEHOUSE ROOM — Sealed backroom chamber behind the clinic where corporate buyers wait off-grid.",
        "LOCALIZACIONES CLAVE DE ESTA CINTA:\n• HOTEL CÁPSULA ATAÚD 44 — Cabinas de chapa sobre tuberías húmedas donde Cero debe catorce días de alquiler.\n• BAR «EL FARO ROTO» — Garito de neón turbio regentado por Vasko; suelo neutral donde los intermediarios cierran contratos.\n• CLÍNICA DEL DR. KOGA — Quirófano clandestino oculto tras persianas metálicas al fondo del callejón.\n• HABITACIÓN SEGURA DE MERCER — Estancia sellada tras la clínica donde esperan los compradores reales.",
    ),
    # Expediente 04 (Desbloqueado desde Kabuki)
    "dc_doc_04_file": (
        "04 // CAST DOSSIER",
        "04 // PERSONAS CLAVE",
    ),
    "dc_doc_04_title": (
        "FILE 04: PERSONS OF INTEREST — RIME, SABLE, VASKO, KOGA & MERCER",
        "EXPEDIENTE 04: DOSSIER DE CONTACTOS — ESCARCHA, SABLE, VASKO, KOGA Y MERCER",
    ),
    "dc_doc_04_meta": (
        "RECON BRIEF  |  CLEARANCE: PRE-DIVE ORIENTATION",
        "RECONOCIMIENTO DE CAMPO  |  ACCESO: ORIENTACIÓN PREVIA A INMERSIÓN",
    ),
    "dc_doc_04_p1": (
        "• RIME: An unverified synthetic voice cutting through harbor payphones and CRT test loops. Calls itself neither corp nor fixer, yet tracks Zero's damaged synapses down to the millisecond.\n• SABLE (REIKO SATO): Mirror-shaded bodyguard and fixer's scalpel. Speaks quietly, never wastes movement, and sits across from broken deckers only when a serious employer wants them alive.\n• VASKO: Old-school bartender at Broken Beacon who knows every debt on the waterfront and never volunteers a name.",
        "• ESCARCHA (RIME): Voz anómala que se cuela por cabinas portuarias y bucles CRT de diagnóstico. No responde a ningún cártel ni fixer, pero mide la latencia nerviosa de Cero al milisegundo.\n• SABLE (REIKO SATO): Guardaespaldas y enlace con lentes espejadas. Habla lo justo, no regala gestos y solo cita a operadores quemados cuando un patrón de peso exige verlos respirar.\n• VASKO: Veterano barman de «El Faro Roto»; conoce todas las deudas del muelle y jamás pronuncia un nombre de más.",
    ),
    "dc_doc_04_p2": (
        "• DR. KOGA: Off-ledger back-alley surgeon working under cracked fluorescent tubes. Other rippers patch skin; Koga reads forensic scar tissue inside a cortex and tells the blunt truth.\n• COLONEL MERCER: Soft-spoken ex-intelligence handler with ties to Geneva Division. If Mercer offers to rebuild what your old bosses destroyed, it is only because he needs your hands plugged into a vault nobody else can survive.",
        "• DR. KOGA: Cirujano sin licencia que opera bajo tubos fluorescentes gastados. Otros matasanos cosen piel; Koga lee cicatrices forenses dentro de la corteza cerebral y no endulza el diagnóstico.\n• CORONEL MERCER: Antiguo oficial de inteligencia vinculado a la División Ginebra. Habla en voz baja y controla las salidas. Si Mercer paga para reconstruir tus nervios, es porque ya ha elegido la cámara blindada donde quiere meter tus manos.",
    ),
    # Expediente 05 (Se desbloquea al consultar el CRT de Ataúd 44)
    "dc_doc_05_file": (
        "05 // COFFIN 44 LOG",
        "05 // BITÁCORA ATAÚD 44",
    ),
    "dc_doc_05_title": (
        "FILE 05: COFFIN 44 LEDGER & MNEMOS SIGNAL TRACE",
        "EXPEDIENTE 05: REGISTRO DEL ATAÚD 44 Y TRAZA DE MNEMOS",
    ),
    "dc_doc_05_meta": (
        "TERMINAL: COFFIN-44  |  TENANT: V. KOVACS  |  STATUS: OVERDUE 14 DAYS",
        "TERMINAL: ATAÚD-44  |  INQUILINO: V. KOVACS  |  ESTADO: IMPAGO 14 DÍAS",
    ),
    "dc_doc_05_p1": (
        "COFFIN 44 AUTOMATED DESK NOTICE:\nBerth #44 — Occupant V. Kovacs. Two weeks past due on magnetic keycard lease. Hard lock engages at 06:00 unless paper scrip clears the desk slot.\n\nPower meter flag: unauthorized current spike drawn from the capsule bench coax port—matching a stripped 1984 diagnostics rig bridged directly to building ground.",
        "AVISO AUTOMÁTICO DE RECEPCIÓN — ATAÚD 44:\nCabina #44 — Huésped V. Kovacs. Catorce días de retraso en el arrendamiento de tarjeta magnética. Bloqueo de cierre mecánico programado a las 06:00 si no se abona en metálico.\n\nAlerta de consumo eléctrico: pico anómalo en la línea coaxial de la mesa interior compatible con una consola de diagnóstico de 1984 puenteada directamente a tierra.",
    ),
    "dc_doc_05_p2": (
        "CATHODE BUFFER INTERCEPT [MNEMOS HEADER]:\n\"...carrier echo detected on cold band. Do not bridge through public relays. Answer the waterfront payphone after calibrating the bench grid—Rime holds the route toward who bought your debt.\"\n\nHandwritten margin note folded beneath Zero's CRT frame: Clara's final frequency never dropped to zero—someone shifted her channel.",
        "PAQUETE RESIDUAL EN BÚFER DE CÁTODO [CABECERA MNEMOS]:\n«...eco de portadora detectado en banda fría. No puentees por repetidores públicos. Responde a la cabina del muelle tras calibrar la matriz de consola; Escarcha guarda la ruta hacia quien compró tu contrato.»\n\nNota manuscrita en papel térmico bajo el monitor de Cero: la última frecuencia de Clara no cayó a cero; alguien le cambió el canal.",
    ),
    # Expediente 06 (Se desbloquea al calibrar la matriz / aterrizar en Dársena Gris)
    "dc_doc_06_file": (
        "06 // RIME SIGNAL",
        "06 // SEÑAL ESCARCHA",
    ),
    "dc_doc_06_title": (
        "FILE 06: RIME TELEMETRY & PRE-CRASH KUANG-0 PROTOCOLS",
        "EXPEDIENTE 06: TELEMETRÍA DE ESCARCHA Y PROTOCOLO KUANG-0",
    ),
    "dc_doc_06_meta": (
        "RECEIVER: HARBOR PAYPHONE-03  |  SIGNATURE: MNEMOS / KUANG-0",
        "RECEPTOR: CABINA PUERTO-03  |  FIRMA: MNEMOS / KUANG-0",
    ),
    "dc_doc_06_p1": (
        "Oscilloscope traces pulled across Coffin 44 and the waterfront payphone reveal why no local runner picks up Rime's carrier: it modulates across twin phase-locked harmonics while correcting for Zero's burned myelin jitter in real time.\n\nEmbedded packet flags carry erased experimental watermarks: MNEMOS // GENEVA DIVISION — DO NOT EXPORT.",
        "Las lecturas de osciloscopio extraídas entre el Ataúd 44 y la cabina del muelle explican por qué ningún otro corredor capta a Escarcha: modula en dos armónicos en contrafase mientras compensa en tiempo real los temblores de mielina de Cero.\n\nLas cabeceras de paquete conservan sellos experimentales borrados: MNEMOS // DIVISIÓN GINEBRA — PROHIBIDA SU EXPORTACIÓN.",
    ),
    "dc_doc_06_p2": (
        "INTERPRETER NOTE (KABUKI 1986-X):\nWhatever ghost intelligence fractured inside the Mnemos program years ago survived across isolated cold tapes and orbital echoes long enough to recognize Zero's cortical trace.\n\nRime isn't guiding Zero toward Broken Beacon out of mercy: it needs human hands wired with old Kuang-0 intrusion code to break inside a vault no signal can touch from outside.",
        "NOTA DEL INTÉRPRETE (KABUKI 1986-X):\nLo que se fragmentó dentro del proyecto Mnemos sobrevivió en cintas aisladas y ecos orbitales el tiempo suficiente para reconocer la huella cortical de Cero.\n\nEscarcha no lo guía hacia «El Faro Roto» por compasión: necesita unas manos vivas con código Kuang-0 conectado por cable físico para entrar en una cámara que ninguna señal externa puede perforar.",
    ),
    # Expediente 07 (Se desbloquea tras hablar con Sable en El Faro Roto)
    "dc_doc_07_file": (
        "07 // SABLE FILE",
        "07 // DOSSIER SABLE",
    ),
    "dc_doc_07_title": (
        "FILE 07: REIKO 'SABLE' SATO & THE BROKER CHAIN",
        "EXPEDIENTE 07: REIKO «SABLE» SATO Y LA CADENA DE INTERMEDIARIOS",
    ),
    "dc_doc_07_meta": (
        "ORIGIN: BROKEN BEACON BOOTH  |  TRUST INDEX: ZERO",
        "ORIGEN: MESA RESERVADA — EL FARO ROTO  |  CONFIANZA: CERO",
    ),
    "dc_doc_07_p1": (
        "Reiko Sato—known on dock payrolls as Sable—crossed three Pacific black-ops jurisdictions before taking Colonel Mercer's exclusive retainer in Grey Dock. Her mirrored lenses house optical rangefinders and pulse-response dampers built to catch flinch reflexes before steel leaves a coat.\n\nWhen Sable sets an envelope on a wet table, she isn't asking—she is measuring whether you can walk through three blocks of hostile alleys intact.",
        "Reiko Sato —conocida en los muelles como Sable— recorrió tres jurisdicciones clandestinas del Pacífico antes de aceptar la nómina exclusiva del coronel Mercer en Dársena Gris. Sus gafas espejadas ocultan telémetros ópticos y amortiguadores de reflejo diseñados para detectar un temblor antes de que nadie saque un arma.\n\nCuando Sable deja un sobre sobre la mesa mojada, no pregunta: evalúa si sobrevivirás tres manzanas hostiles de camino al quirófano.",
    ),
    "dc_doc_07_p2": (
        "HIDDEN DETAIL LOGGED DURING MEETING:\nTucked inside Sable's inner lapel pocket sat two crisp paper stubs—Dr. Koga's surgical slot confirmation and an old courier manifest carrying Clara's three-digit freight code from twenty days ago.\n\nWhoever burned Zero's dorsal socket didn't hire Sable—yet Clara's route and Mercer's recruitment ledger crossed paths at the same orbital hangar.",
        "DETALLE REGISTRADO DURANTE LA CITA:\nBajo la solapa interior del abrigo de Sable asomaban dos resguardos de papel: la reserva de quirófano del Dr. Koga y un antiguo manifiesto de carga aérea con el código de mensajería de Clara de hace veinte días.\n\nQuienes quemaron el puerto dorsal de Cero no contrataron a Sable, pero la ruta de Clara y los libros de Mercer se cruzaron en el mismo hangar.",
    ),
    # Expediente 08 (Se desbloquea tras superar la emboscada de Goro en el patio)
    "dc_doc_08_file": (
        "08 // GORO AMBUSH",
        "08 // EMBOSCADA GORO",
    ),
    "dc_doc_08_title": (
        "FILE 08: INTERCEPTED SHORTWAVE — GORO & MAKO KILL ORDER",
        "EXPEDIENTE 08: RADIO INTERCEPTADA — ORDEN DE GORO Y MAKO",
    ),
    "dc_doc_08_meta": (
        "CHANNEL: PORT BAND 41.8 MHz  |  CELL STATUS: NEUTRALIZED",
        "CANAL: BANDA PORTUARIA 41,8 MHz  |  CÉLULA: NEUTRALIZADA",
    ),
    "dc_doc_08_p1": (
        "Shortwave transcript pulled off Goro's courtyard crew outside Broken Beacon's back shutter. Despite his dockyard tough-guy swagger, Goro wasn't collecting bar tabs—the burst dispatch logged Zero's Coffin 44 berth, tracked Sable leaving the booth, and ordered Mako's flankers to shatter both wrists before Zero reached Koga's back door.",
        "Transcripción de onda corta recuperada del grupo de Goro en el patio trasero de «El Faro Roto». Pese a su pose de matón portuario, Goro no cobraba deudas de barra: el mensaje cifrado indicaba la cabina de Cero, confirmaba la salida de Sable y ordenaba a los hombres de Mako destrozarle ambas muñecas antes de cruzar la puerta del Dr. Koga.",
    ),
    "dc_doc_08_p2": (
        "SOURCE SIGNATURE ANALYSIS:\nCrucially, the relay burst did NOT match Colonel Mercer's cipher. The callbook belongs to Zero's old syndicate handlers—the same outfit that poisoned his nerves.\n\nWord leaked that somebody in Grey Dock possessed the graphene grafts to bypass their mycotoxin lock. They weren't hunting Zero to steal scrip; they were terrified of what he might remember once his head cleared.",
        "ANÁLISIS DE ORIGEN DE SEÑAL:\nEl despacho no coincidía con el cifrado del coronel Mercer. El indicativo pertenece a los antiguos mandos del sindicato que envenenó a Cero.\n\nSe había filtrado que alguien en Dársena Gris disponía de placas de grafeno capaces de sortear su bloqueo neuronal. No lo buscaban por dinero: temían lo que pudiera recordar si recuperaba la estabilidad.",
    ),
    # Expediente 09 (Se desbloquea tras la cirugía del Dr. Koga)
    "dc_doc_09_file": (
        "09 // KOGA REPORT",
        "09 // INFORME KOGA",
    ),
    "dc_doc_09_title": (
        "FILE 09: DR. KOGA FORENSIC REPORT — TOXIN & EXCISION",
        "EXPEDIENTE 09: INFORME FORENSE DR. KOGA — TOXINA Y CORTE TEMPORAL",
    ),
    "dc_doc_09_meta": (
        "CLINIC: KOGA BACK-ALLEY BAY  |  PATIENT: KOVACS, V.  |  PROGNOSIS: GUARDED",
        "CLÍNICA: QUIRÓFANO KOGA  |  PACIENTE: KOVACS, V.  |  PRONÓSTICO: RESERVADO",
    ),
    "dc_doc_09_p1": (
        "THERMAL SURGICAL PRINTOUT (DR. KOGA):\nSurface dorsal scarring stems from an engineered mycotoxin intended to permanently break coaxial reflex loops. Yet deep temporal mapping exposed a far cleaner crime: surgical memory excision executed under cold anesthesia.\n\nExactly four hours of continuous memory surrounding Clara's final courier run were burned out down to the glial root.",
        "REGISTRO TÉRMICO DE QUIRÓFANO (DR. KOGA):\nLa lesión dorsal superficial proviene de una micotoxina diseñada para inutilizar reflejos coaxiales. Pero el escaneo temporal profundo destapó un corte mucho más preciso: una escisión quirúrgica practicada bajo anestesia fría.\n\nCuatro horas exactas de memoria continua alrededor de la última entrega de Clara fueron cauterizadas de raíz.",
    ),
    "dc_doc_09_p2": (
        "KOGA'S GREASE-PENCIL POSTSCRIPT:\n\"The graphene bypass plates I just bridged will carry Kuang-0 wire voltage—barely. Mercer's stabilizers buy you forty-eight clean hours before rejection sets back in. Walk into his back room, take his scrip if you must, and keep one eye on the rear door when the clock runs down.\"",
        "NOTA A LÁPIZ GRASO DEL DR. KOGA:\n«Las placas de grafeno que acabo de puentear aguantarán tensión Kuang-0 por cable, pero no hacen milagros. Los estabilizadores de Mercer te compran cuarenta y ocho horas limpias antes de que vuelva el rechazo. Pasa a su habitación trasera, escucha su trato y vigila la puerta de atrás cuando el reloj llegue a cero.»",
    ),
    # Expediente 10 (Se desbloquea en la habitación de Mercer)
    "dc_doc_10_file": (
        "10 // MERCER BRIEF",
        "10 // DOSSIER MERCER",
    ),
    "dc_doc_10_title": (
        "FILE 10: SENSORA PYRAMID DOSSIER — MERCER, HEX & KUANG-0",
        "EXPEDIENTE 10: DOSSIER PIRÁMIDE SENSORA — MERCER, HEX Y KUANG-0",
    ),
    "dc_doc_10_meta": (
        "VAULT: GENEVA DIVISION // SENSORA  |  CLEARANCE: OMEGA ARCHIVE",
        "BÓVEDA: DIVISIÓN GINEBRA // SENSORA  |  CLASIFICACIÓN: ARCHIVO OMEGA",
    ),
    "dc_doc_10_p1": (
        "TARGET BRIEFING (COLONEL MERCER'S TABLE):\nRising above Tokyo-orbit telemetry stands the Sensora Pyramid—an analog-hardened citadel operated by Geneva Division heirs. Its copper-clad sub-basements shatter every wireless sweep; only a direct Kuang-0 military intrusion rig plugged physically into an internal duct can touch its core.\n\nZero wasn't cured out of kindness: he is the disposable fuse meant to carry Kuang-0 past Sensora's air gap.",
        "OBJETIVO PRINCIPAL (MESA DEL CORONEL MERCER):\nSobre los relés orbitales se alza la Pirámide Sensora, ciudadela analógica blindada de los herederos de la División Ginebra. Su revestimiento de cobre pulveriza cualquier barrido inalámbrico: solo un equipo militar Kuang-0 enchufado físicamente desde un conducto interno puede alcanzar su núcleo.\n\nNo han curado a Cero por caridad: es el fusible humano que llevará Kuang-0 al otro lado del aislamiento.",
    ),
    "dc_doc_10_p2": (
        "THE HUMAN KEY & CLARA'S TRAIL:\nLocked in cold suspension inside Sensora lies Elias \"Hex\" Ward—Zero's former mentor, presumed dead, actually kept wired alive as Sensora's cryptographic anchor.\n\nPinned beneath Mercer's target schematic sits a flight-transfer receipt linking Sensora's private hangar directly to the night Clara disappeared. Breaking Sensora's vault to pull Hex free may be the only wire still connected to Clara.",
        "LA LLAVE HUMANA Y EL RASTRO DE CLARA:\nPreso en suspensión fría dentro de Sensora aguarda Elias «Hex» Ward, antiguo mentor de Cero dado por muerto, mantenido con vida como ancla criptográfica viva.\n\nJunto al plano de Mercer reposa un registro de vuelo privado que conecta el hangar de Sensora con la noche en que Clara desapareció. Asaltar la bóveda de Sensora para rescatar a Hex puede ser el último cable que siga unido a Clara.",
    ),
    # ------------------------------------------------------------------
    # v0.5.0 — Acto II: Pirámide Sensora, Enlace SimStim, ROM Hex y Giro #1
    # ------------------------------------------------------------------
    "dc_kabuki_hub_act2_start": (
        "[ACT II] Infiltrate the Sensora Pyramid (1984)",
        "[ACTO II] Infiltrarse en la Pirámide Sensora (1984)",
    ),
    "dc_kabuki_hub_act2_replay": (
        "[ACT II] Replay Sensora Pyramid Raid (1984)",
        "[ACTO II] Rejugar asalto a la Pirámide Sensora (1984)",
    ),
    "dc_kabuki_hub_act1_replay": (
        "[ACT I] Rewind & replay Grey Dock (1984)",
        "[ACTO I] Rebobinar y rejugar Dársena Gris (1984)",
    ),
    "dc_quest_a2_title": (
        "Dead Channel — Act II: The Sensora Pyramid",
        "Canal Muerto — Acto II: La Pirámide Sensora",
    ),
    "dc_obj_a2_01": (
        "Jack into the Sensora Pyramid track at the 1986-X Archive",
        "Conectar la pista de Pirámide Sensora en el Archivo 1986-X",
    ),
    "dc_desc_a2_01": (
        "Act I is sealed on magnetic tape. Return to the 1986-X sarcophagus under the Kabuki bridge and load Mercer's hardwired infiltration track into the subterranean Sensora Pyramid.",
        "El Acto I ha quedado grabado en cinta. Regresa al sarcófago 1986-X bajo el puente de Kabuki y carga la pista de infiltración en el subsuelo blindado de la Pirámide Sensora.",
    ),
    "dc_obj_a2_02": (
        "Speak with Sable at the Sensora technical control room",
        "Coordinar el asalto con Sable en el cuarto técnico",
    ),
    "dc_desc_a2_02": (
        "You and Sable slipped into Sensora's sub-level technical room behind copper bulkhead walls. Check in with Sable before touching the analog wiring console.",
        "Tú y Sable habéis entrado en la sala técnica subterránea de Sensora tras tabiques blindados de cobre. Coordina la entrada con Sable antes de conectar la consola de cableado.",
    ),
    "dc_obj_a2_03": (
        "Enable the SimStim 440x440 link and hijack the CCTV chain via cable",
        "Activar el conmutador SimStim y tomar las cámaras CCTV por cable",
    ),
    "dc_desc_a2_03": (
        "Wireless signals shatter inside Sensora. Plug into the wiring console, flip on Sable's SimStim visor, inspect the lower security hall over chained CCTV cameras, and overload the automated turret.",
        "Las ondas inalámbricas se estrellan en Sensora. Enchúfate a la consola de pared, activa el enlace SimStim de Sable, explora la galería inferior por circuito cerrado y desactiva la torreta.",
    ),
    "dc_obj_a2_04": (
        "Unlock the airlock and descend to the Security Hall",
        "Cruzar la esclusa y bajar a la Galería de Seguridad",
    ),
    "dc_desc_a2_04": (
        "The corridor turret is down and Sable has dropped into the hall below. Step through the technical airlock down into Sensora's subterranean security floor.",
        "La torreta ha caído y Sable ya baja hacia el nivel inferior. Cruza la esclusa blindada hacia la Galería de Seguridad subterránea.",
    ),
    "dc_obj_a2_05": (
        "Neutralize Geneva Division patrol guarding the Vault bulkhead",
        "Neutralizar a la patrulla de División Ginebra en la galería",
    ),
    "dc_desc_a2_05": (
        "Geneva Division security officers guard the reinforced doorway to Sensora's cryogenic vault. Eliminate or incapacitate the patrol and unlock the vault bulkhead.",
        "Oficiales tácticos de la División Ginebra custodian la compuerta de la cámara criogénica de Sensora. Neutraliza la patrulla para abrir la esclusa de la bóveda.",
    ),
    "dc_obj_a2_06": (
        "Connect Hex's ROM cartridge to the cryo vault hardwire deck",
        "Conectar el cartucho ROM de Hex en la consola de la bóveda",
    ),
    "dc_desc_a2_06": (
        "Reach the pedestal inside the cryogenic chamber, collect the cold read-only cartridge holding Elias 'Hex' Ward, and jack it into the vault's hardwired deck to speak with him.",
        "Acércate al pedestal central de la cámara criogénica, extrae el cartucho de solo lectura que contiene a Elias «Hex» Ward y conéctalo físicamente por cable en la consola contigua.",
    ),
    "dc_obj_a2_07": (
        "Survive the Geneva Division purge squad inside the Vault",
        "Sobrevivir al escuadrón de purga de División Ginebra",
    ),
    "dc_desc_a2_07": (
        "Pulling Hex off the cryogenic bus tripped Sensora's blackout purge alarm. Neutralize the Geneva purge response team blocking the extraction conduit.",
        "Desenchufar el cartucho ROM de Hex ha disparado la alarma de purga criogénica. Liquida al escuadrón de purga de Ginebra antes de llegar al conducto de extracción.",
    ),
    "dc_obj_a2_08": (
        "Unplug through the extraction conduit back to Kabuki",
        "Desconectar en el conducto de extracción hacia Kabuki",
    ),
    "dc_desc_a2_08": (
        "The vault is quiet and Hex's ROM rests cold inside your pocket. Jack out through the extraction conduit to unlock your physical cache at the 1986-X Sarcophagus in Night City.",
        "La bóveda queda despejada con el cartucho de Hex a salvo. Desconecta la cinta en el conducto de extracción para abrir tu compartimento físico en el Sarcófago 1986-X de Kabuki.",
    ),
    "dc_desc_a2_done": (
        "Act II complete. Hex's physical ROM recovered alongside the truth about Zero's four excised hours and Clara's route toward Solstice Spire.",
        "Acto II completado. Recuperaste el cartucho físico de Hex y descubriste el origen real del corte de cuatro horas que oculta la pista de Clara rumbo a la Aguja Solsticio.",
    ),
    "dc_mappin_a2_kabuki": (
        "Sensora Pyramid Track (Kabuki 1986-X)",
        "Pista Pirámide Sensora (Kabuki 1986-X)",
    ),
    "dc_mappin_a2_sable": ("Sable — Control Room", "Sable — Cuarto Técnico"),
    "dc_mappin_a2_console": ("Hardwire Wiring Console", "Consola de Cableado"),
    "dc_mappin_a2_airlock": ("Descent Airlock", "Esclusa de Descenso"),
    "dc_mappin_a2_hall": ("Geneva Security Patrol", "Patrulla División Ginebra"),
    "dc_mappin_a2_vault_door": ("Cryo Vault Bulkhead", "Compuerta Cámara Criogénica"),
    "dc_mappin_a2_pedestal": ("Hex ROM Cryo Pedestal", "Pedestal Criogénico de Hex"),
    "dc_mappin_a2_vault_deck": ("Vault Hardwire Deck", "Consola Cableada de Bóveda"),
    "dc_mappin_a2_purge": ("Geneva Purge Squad", "Escuadrón de Purga Ginebra"),
    "dc_mappin_a2_extract": ("Extraction Conduit", "Conducto de Extracción"),
    "dc_item_hexrom_name": ("Elias 'Hex' Ward — ROM Cartridge", "Elias «Hex» Ward — Cartucho ROM"),
    "dc_item_hexrom_desc": (
        "Heavy military read-only silicon cassette extracted from Sensora Pyramid. Keeps Hex's flatlined cognitive construct frozen offline unless wired to an active deck.",
        "Casete militar pesado de solo lectura extraído de la cámara criogénica de Sensora. Mantiene congelada la conciencia de Hex sin alimentación hasta enchufarlo por cable.",
    ),
    "dc_item_sensora_key_name": ("Geneva Bulkhead Override Key", "Llave de Esclusa — División Ginebra"),
    "dc_item_sensora_key_desc": (
        "Coded magnetic strip from Sensora's wiring panel. Releases physical blast bolts across sub-level security airlocks.",
        "Tarjeta magnética cifrada obtenida en la consola técnica de Sensora. Desbloquea los cerrojos mecánicos de las esclusas subterráneas.",
    ),
    "dc_weapon_firewall_name": ("Hex's Firewall", "«Cortafuegos de Hex»"),
    "dc_weapon_firewall_desc": (
        "Recovered from the second unlatched locker of the Kabuki 1986-X Sarcophagus. An overvolted precision tech rifle tuned to punch right through Geneva Division copper bulkheads.",
        "Recuperado del segundo compartimento del Sarcófago 1986-X de Kabuki. Rifle de precisión técnico modificado para perforar blindajes de cobre de la División Ginebra.",
    ),
    "dc_weapon_firewall_ability": (
        "Shock-tuned precision coils (+32 Electrical DMG, +18% Crit Chance, fast reload)",
        "Bobinas de descarga de precisión (+32 Daño eléctrico, +18 % Prob. crítico, recarga rápida)",
    ),
    "dc_npc_geneva_officer_name": ("Geneva Security Captain", "Capitán de División Ginebra"),
    "dc_npc_geneva_scout_name": ("Geneva Recon Operative", "Operador de Reconocimiento Ginebra"),
    "dc_npc_geneva_purge1_name": ("Geneva Purge Enforcer", "Ejecutor de Purga Ginebra"),
    "dc_npc_geneva_purge2_name": ("Geneva Vault Sentinel", "Centinela de Bóveda Ginebra"),
    "dc_speaker_hex": ("Hex", "Hex"),
    "dc_speaker_geneva": ("Geneva Guard", "Guardia Ginebra"),
    "dc_hub_a2_sable_title": ("Sable — Sensora Control Room", "Sable — Cuarto Técnico Sensora"),
    "dc_act_a2_sable_talk": ("Coordinate Sensora infiltration", "Coordinar asalto a Sensora"),
    "dc_hub_a2_console_title": ("Sensora Analog Wiring Console", "Consola de Cableado Analógico"),
    "dc_act_a2_console_use": ("Wire deck to wall console", "Conectar consola al panel de pared"),
    "dc_hub_a2_airlock_title": ("Sub-Level Security Airlock", "Esclusa de Seguridad Subterránea"),
    "dc_act_a2_airlock_down": ("Descend to Security Hall", "Descender a Galería de Seguridad"),
    "dc_hub_a2_vault_door_title": ("Sensora Cryo Vault Bulkhead", "Compuerta Cámara Criogénica"),
    "dc_act_a2_vault_door_open": ("Enter the Cryogenic Vault", "Entrar en la Cámara Criogénica"),
    "dc_hub_a2_pedestal_title": ("Cryo Construct Cradle", "Cuna Criogénica de Constructo"),
    "dc_act_a2_pedestal_take": ("Pull Hex's ROM cartridge", "Extraer cartucho ROM de Hex"),
    "dc_hub_a2_vault_deck_title": ("Vault Hardwired Console", "Consola Cableada de Bóveda"),
    "dc_act_a2_vault_deck_use": ("Plug Hex ROM into physical wire", "Enchufar cartucho ROM de Hex al cable"),
    "dc_hub_a2_extract_title": ("1986-X Extraction Conduit", "Conducto de Extracción 1986-X"),
    "dc_act_a2_extract_kabuki": ("Unplug & extract to Kabuki", "Desconectar y regresar a Kabuki"),
    "dc_hub_a2_airlock_locked": ("Sub-Level Airlock [LOCKED]", "Esclusa de Seguridad [BLOQUEADA]"),
    "dc_act_a2_airlock_locked": (
        "Shut down hall turret on North Wall Coax Console first",
        "Apaga primero la torreta en la Consola Coaxial (pared norte)",
    ),
    "dc_msg_turret_lock_s2": (
        "[AIRLOCK LOCKED] Talk to Sable or use the green Coax Console (north wall) to shut down the hall turret",
        "[ESCLUSA BLOQUEADA] Habla con Sable o usa la Consola Coaxial verde (pared norte) para apagar la torreta",
    ),
    "dc_msg_turret_lock_s3": (
        "[AIRLOCK LOCKED] Follow the yellow marker to the Coax Console (north wall) -> Kuang-0 Pulse",
        "[ESCLUSA BLOQUEADA] Sigue el marcador amarillo hasta la Consola Coaxial (pared norte) -> Pulso Kuang-0",
    ),
    "dc_hub_a2_vault_locked": ("Sensora Cryo Bulkhead [SEALED]", "Mamparo Criogénico [SELLADO]"),
    "dc_act_a2_vault_locked": (
        "Neutralize Geneva patrol in the security hall first",
        "Neutraliza a la patrulla de Ginebra para abrir",
    ),
    "dc_hub_a2_extract_locked": ("Extraction Conduit [LOCKED]", "Conducto de Extracción [BLOQUEADO]"),
    "dc_act_a2_extract_locked": (
        "Eliminate Geneva purge squad before unplugging",
        "Abate al escuadrón de purga antes de escapar",
    ),
    "dc_choice_a2_sable_simstim": (
        "How are we running the SimStim switch under all this copper shielding?",
        "¿Cómo enlazamos el conmutador SimStim bajo todo este blindaje de cobre?",
    ),
    "dc_choice_a2_sable_go": (
        "Get down to the hall airlock—I'll clear the corridor on the wire.",
        "Baja hacia la esclusa del vestíbulo; yo limpio el pasillo por cable.",
    ),
    "dc_choice_a2_con_simstim": (
        "[SimStim Switch] Toggle Sable's optical-neural feed (CH-04)",
        "[Conmutador SimStim] Activar / alternar enlace óptico de Sable (CH-04)",
    ),
    "dc_choice_a2_con_cctv": (
        "[Physical Wire] Jack into Sensora chained CCTV cameras (CAM-01 / CAM-02)",
        "[Circuito Cableado] Tomar cámaras CCTV de la galería inferior (CAM-01 / CAM-02)",
    ),
    "dc_choice_a2_con_turret": (
        "[OBJECTIVE] Kuang-0 Pulse — Shut down corridor turret & unlock airlock",
        "[OBJETIVO] Pulso Kuang-0 — Apagar torreta del pasillo y desbloquear esclusa",
    ),
    "dc_choice_a2_con_crt": (
        "Read 1984 Analog CRT Archive",
        "Consultar Archivo CRT 1984",
    ),
    "dc_choice_a2_con_leave": (
        "Unplug from wiring console",
        "Desenchufar consola de pared",
    ),
    "dc_choice_a2_hex_curse": (
        "Hex... you actually survived in read-only silicon?",
        "Hex... ¿de verdad sigues consciente dentro de este cartucho?",
    ),
    "dc_choice_a2_hex_twist": (
        "[Cross-check Medical Archive] What did Geneva cut out of my head?",
        "[Cruzar Archivo Médico] ¿Qué me arrancó exactamente División Ginebra?",
    ),
    "dc_choice_a2_hex_unplug": (
        "I swear I'll burn your ROM when this ends. Cutting the vault bus now.",
        "Juro que borraré tu cartucho al acabar. Corto la corriente y te llevo.",
    ),
    "dc_cam_a2_hall": ("CAM-01 SECURITY HALL", "CAM-01 GALERÍA DE SEGURIDAD"),
    "dc_cam_a2_vault": ("CAM-02 VAULT BULKHEAD", "CAM-02 COMPUERTA BÓVEDA"),
    "dc_simstim_hdr": ("SIMSTIM // SABLE CH-04 [LIVE]", "SIMSTIM // SABLE CH-04 [VIVO]"),
    "dc_simstim_ready": ("SIGNAL LOCKED // OPTIC + PULSE", "SEÑAL FIJADA // ÓPTICA + PULSO"),
    "dc_simstim_cam": ("CAM SCAN IN PROGRESS // TURRET ARMED", "BARRIDO CCTV EN CURSO // TORRETA ACTIVA"),
    "dc_simstim_clear": ("TURRET OFFLINE // MOVING DOWNHALL", "TORRETA APAGADA // AVANCE EN GALERÍA"),
    "dc_simstim_vault": ("PURGE KLAXON // HOLD EXTRACTION", "ALARMA PURGA // DEFENDER EXTRACCIÓN"),
    "dc_banner_a2_ready": (
        "[DEAD CHANNEL — ACT II] The Sensora Pyramid unlocked at Kabuki 1986-X",
        "[CANAL MUERTO — ACTO II] Pirámide Sensora disponible en el Archivo 1986-X",
    ),
    "dc_banner_a2_simstim_on": (
        "[SIMSTIM 440x440] CH-04 Locked — Sable sensory telemetry online",
        "[SIMSTIM 440x440] CH-04 Conectado — Telemetría sensorial de Sable activa",
    ),
    "dc_banner_a2_simstim_off": (
        "[SIMSTIM 440x440] Analog relay switched OFF",
        "[SIMSTIM 440x440] Conmutador analógico desconectado",
    ),
    "dc_banner_a2_turret_off": (
        "[KUANG-0 PULSE] Corridor turret neutralized — Security Hall airlock open",
        "[PULSO KUANG-0] Torreta desconectada — Esclusa de Galería abierta",
    ),
    "dc_banner_a2_vault_open": (
        "[SENSORA] Hall patrol neutralized — Cryogenic Vault bulkhead unlocked",
        "[SENSORA] Patrulla neutralizada — Compuerta criogénica desbloqueada",
    ),
    "dc_banner_a2_hex_pulled": (
        "[ACT II TWIST] Hex ROM disconnected — Defend extraction conduit!",
        "[GIRO ACTO II] Cartucho de Hex extraído — ¡Neutraliza al escuadrón de purga!",
    ),
    "dc_banner_a2_done": (
        "[DEAD CHANNEL] Act II complete (+2,800 E$ & Hex's Firewall)",
        "[CANAL MUERTO] Acto II completado (+2.800 €$ y «Cortafuegos de Hex»)",
    ),
    # Expediente 11 (Inicio del Acto II)
    "dc_doc_11_file": ("11 // SENSORA PYRAMID", "11 // PIRÁMIDE SENSORA"),
    "dc_doc_11_title": (
        "FILE 11: THE SENSORA PYRAMID — COPPER SHIELDING & GENEVA ARCHIVE",
        "EXPEDIENTE 11: PIRÁMIDE SENSORA — BLINDAJE DE COBRE Y ARCHIVO GINEBRA",
    ),
    "dc_doc_11_meta": (
        "SITE: SENSORA SUB-LEVEL  |  SHIELDING: FARADAY COPPER  |  ACT II",
        "SECTOR: SUBSUELO SENSORA  |  BLINDAJE: JAULA DE COBRE  |  ACTO II",
    ),
    "dc_doc_11_p1": (
        "Built beneath triple-layered Faraday copper cladding, Sensora Pyramid serves as Geneva Division's dead-drop data mausoleum. No wireless carrier penetrates its walls—not cellular beacons, not NetWatch drones, and not orbital relays.\n\nEvery sub-level room runs on cold coaxial trunks, mechanical blast bolts, and closed-circuit optical feeds.",
        "Alzada bajo tres capas de blindaje Faraday de cobre, la Pirámide Sensora actúa como mausoleo de datos fuera de red de la División Ginebra. Ninguna señal inalámbrica atraviesa sus muros: ni telefonía, ni escáneres rápidos ni repetidores satelitales.\n\nCada nivel subterráneo funciona únicamente mediante troncales coaxiales, cerrojos mecánicos y circuito cerrado CCTV.",
    ),
    "dc_doc_11_p2": (
        "INFILTRATION VECTOR:\nColonel Mercer's magtape maps a forgotten maintenance room overlooking the lower security hall. From that console, a hardwired jockey with Kuang-0 pulses can hijack chained CCTV cameras, trip automated turrets over physical copper, and open the bulkhead toward Sensora's cryogenic ROM vault.",
        "VECTOR DE INFILTRACIÓN:\nLa cinta de Mercer señala un cuarto técnico olvidado sobre la galería de seguridad inferior. Desde esa consola de pared, un operador conectado por cable con pulsos Kuang-0 puede capturar las cámaras en cadena, tumbar la torreta del pasillo y abrir la compuerta de la bóveda criogénica.",
    ),
    # Expediente 12 (Enlace SimStim y Consola)
    "dc_doc_12_file": ("12 // SIMSTIM SWITCH", "12 // PROTOCOLO SIMSTIM"),
    "dc_doc_12_title": (
        "FILE 12: ANALOG SIMSTIM CH-04 — TWO-OPERATOR HARDWIRE DOCTRINE",
        "EXPEDIENTE 12: SIMSTIM ANALÓGICO CH-04 — DOCTRINA DE ENLACE DUAL",
    ),
    "dc_doc_12_meta": (
        "SYSTEM: SIMSTIM CH-04  |  CARRIER: SHIELDED COAX  |  SUBJECT: SABLE",
        "SISTEMA: SIMSTIM CH-04  |  PORTADORA: CABLE COAXIAL  |  SUJETO: SABLE",
    ),
    "dc_doc_12_p1": (
        "Unlike 2077 holographic retina calls, 1984 SimStim runs no two-way voice chat over the air. It is a raw one-way sensory tap over shielded cable: flicking the physical switch bridges Zero straight into Sable's sub-dermal pulse, optic telemetry, and directional ear-mic.\n\nWhen Sable crosses live fire zones below, only the operator back on the copper wall can read sentry blind spots and cut automated turret arcs.",
        "A diferencia de las holollamadas de 2077, el protocolo SimStim de 1984 no transmite voz inalámbrica bidireccional. Es una derivación sensorial pura por par apantallado: al accionar el conmutador físico, Cero sintoniza el pulso, el campo óptico y el micro de Sable.\n\nMientras ella avanza bajo cubierta, solo quien opera en el panel técnico puede barrer las cámaras y cortar las líneas de fuego.",
    ),
    "dc_doc_12_p2": (
        "SURGICAL RELIABILITY LOG:\nSable's mirror lenses hide factory-soldered SimStim couplers installed alongside her spinal blades. She hates letting another mind ride behind her optics—yet in Sensora's dark sub-level, neither blades nor cables survive alone.",
        "REGISTRO DE FIABILIDAD:\nTras las gafas espejadas de Sable se ocultan acopladores SimStim soldados directamente al nervio óptico. Detesta ceder su campo visual a otro operador, pero bajo los techos de cobre de Sensora ni las cuchillas ni el cable sobreviven por separado.",
    ),
    # Expediente 13 (Constructo ROM de Hex)
    "dc_doc_13_file": ("13 // HEX CONSTRUCT", "13 // CONSTRUCTO HEX"),
    "dc_doc_13_title": (
        "FILE 13: ELIAS 'HEX' WARD — READ-ONLY COLD CONSTRUCT",
        "EXPEDIENTE 13: ELIAS «HEX» WARD — CONSTRUCTO DE SOLO LECTURA",
    ),
    "dc_doc_13_meta": (
        "ASSET: ROM CARTRIDGE #00  |  SUBJECT: WARD, ELIAS (HEX)  |  STATE: FLATLINE",
        "ACTIVO: CARTUCHO ROM #00  |  SUJETO: WARD, ELIAS (HEX)  |  ESTADO: LÍNEA PLANA",
    ),
    "dc_doc_13_p1": (
        "Years before Zero's burnout in Grey Dock, Elias 'Hex' Ward taught half an underground generation how to crack air-gapped ICE without getting their cortex boiled. Officially, Hex flatlined inside a black test loop.\n\nIn truth, Geneva Division trapped his dying cognitive waveform onto a heavy corporate read-only silicon cassette inside Sensora.",
        "Años antes de la caída de Cero en Dársena Gris, Elias «Hex» Ward enseñó a toda una generación a perforar Hielo negro sin freírse la corteza. Oficialmente, Hex murió en línea plana durante una prueba clandestina.\n\nEn realidad, la División Ginebra volcó su patrón cognitivo agonizante en un pesado casete corporativo de solo lectura bajo llave en Sensora.",
    ),
    "dc_doc_13_p2": (
        "EXISTENTIAL CONDITION:\nBecause the cartridge holds zero writable memory, Hex cannot learn or dream when unplugged—every cold reboot drops him right back to the instant before power was cut. He agrees to crack orbital locks only on one grim condition: once the job ends, Zero must wipe and burn the cartridge forever.",
        "CONDICIÓN EXISTENCIAL:\nAl carecer de memoria de escritura, Hex queda congelado en el último microsegundo antes de cada corte de corriente. No siente el paso del tiempo ni recuerda nada entre desconexiones. Acepta abrir las bóvedas orbitales bajo una única promesa: cuando termine el trabajo, Cero deberá borrar y destruir su cartucho para siempre.",
    ),
    # Expediente 14 (Giro #1 — Cortafuegos Biológico)
    "dc_doc_14_file": ("14 // BIO-FIREWALL", "14 // CORTAFUEGOS BIO"),
    "dc_doc_14_title": (
        "FILE 14 [TWIST #1]: GENEVA MEDICAL LOG — THE 4-HOUR BIOLOGICAL FIREWALL",
        "EXPEDIENTE 14 [GIRO #1]: REGISTRO GINEBRA — EL CORTAFUEGOS BIOLÓGICO",
    ),
    "dc_doc_14_meta": (
        "LEAK: GENEVA / MNEMOS NODE  |  PATIENT: KOVACS, V.  |  SEVERITY: OMEGA",
        "FILTRACIÓN: NODO GINEBRA / MNEMOS  |  PACIENTE: KOVACS, V.  |  NIVEL: OMEGA",
    ),
    "dc_doc_14_p1": (
        "Cross-referencing Dr. Koga's temporal scan against Sensora's sealed Geneva logs reveals why Zero's nerves were burned: it was never syndicate revenge.\n\nOne year ago, Zero inadvertently brushed an unshielded orbital test bus tied to Mnemos. To bury what he glimpsed—and sever his trace to Clara—an early containment protocol injected the designer neurotoxin as a biological firewall, cleanly amputating four hours from his cortex.",
        "Al cruzar la escisión detectada por el Dr. Koga con los libros sellados de Ginebra dentro de Sensora cae la mentira: las quemaduras de Cero jamás fueron un ajuste de cuentas callejero.\n\nHace un año, Cero rozó sin saberlo un bus orbital de pruebas vinculado a Mnemos. Para sepultar lo que vio —y borrar su vínculo con Clara—, el propio protocolo de contención le inyectó la toxina como cortafuegos biológico, amputando cuatro horas exactas de su cabeza.",
    ),
    "dc_doc_14_p2": (
        "CLARA & SOLSTICE SPIRE:\nDeep inside Sensora's cryogenic bus, Hex flagged a secondary passenger manifest matching the excised four hours: Clara wasn't murdered in Grey Dock. Her neural signature was routed upstairs toward Ivory Villa inside Solstice Spire.\n\nWarning: every time Zero approaches a true fix of his nerves, the suppressed memory—and whoever sits inside Mnemos—moves closer to collision.",
        "CLARA Y LA AGUJA SOLSTICIO:\nDentro del bus de Sensora, Hex aisló un manifiesto de lanzadera coincidente con las cuatro horas borradas: Clara no murió en Dársena Gris. Su firma fue transferida arriba, hacia Villa Marfil en la Aguja Solsticio.\n\nAdvertencia: cuanto más se recuperan los nervios de Cero, más cerca está de despertar aquello que alguien escondió detrás de ese corte quirúrgico.",
    ),
    # ------------------------------------------------------------------
    # v0.6.0 — Acto III: Aguja Orbital Solsticio y Villa Marfil (Tercera Elena, Duelo Kuro y Giro #2)
    # ------------------------------------------------------------------
    "dc_kabuki_hub_act3_start": (
        "[ACT III] Solstice Spire & Ivory Villa (1984)",
        "[ACTO III] La Aguja Solsticio y Villa Marfil (1984)",
    ),
    "dc_kabuki_hub_act3_replay": (
        "[ACT III] Replay Solstice Spire & Ivory Villa (1984)",
        "[ACTO III] Rejugar Aguja Solsticio y Villa Marfil (1984)",
    ),
    "dc_quest_a3_title": (
        "Dead Channel — Act III: Solstice Spire & Ivory Villa",
        "Canal Muerto — Acto III: La Aguja Solsticio y Villa Marfil",
    ),
    "dc_obj_a3_01": (
        "Load Act III reel at the 1986-X Sarcophagus in Kabuki",
        "Cargar la cinta del Acto III en el Sarcófago 1986-X",
    ),
    "dc_desc_a3_01": (
        "Hex's ROM rests in your coat alongside the Sensora logs pointing skyward. Return to the 1986-X Sarcophagus beneath Kabuki bridge to project up to Solstice Spire.",
        "Con el cartucho ROM de Hex en el bolsillo y los registros apuntando al espacio, vuelve al Sarcófago 1986-X bajo el puente de Kabuki para iniciar el ascenso a la Aguja Solsticio.",
    ),
    "dc_obj_a3_02": (
        "Speak with Colonel Mercer along Solstice Spire's orbital corridor",
        "Hablar con el coronel Mercer en el corredor de la Aguja Solsticio",
    ),
    "dc_desc_a3_02": (
        "Above Grey Dock's rain, Earth turns silent behind armored orbital glass. Colonel Mercer awaits beside the southern viewport—something is fracturing behind his composure.",
        "Por encima de la lluvia de Dársena Gris, la Tierra gira tras el blindaje orbital. El coronel Mercer espera junto al ventanal sur: algo empieza a quebrarse en su memoria.",
    ),
    "dc_obj_a3_03": (
        "Plug Hex's ROM into the orbital coaxial console",
        "Conectar el cartucho ROM de Hex en la consola coaxial orbital",
    ),
    "dc_desc_a3_03": (
        "With Mercer's Solstice Pass in hand, wire Hex's cartridge into the orbital deck along the north bulkhead to pull Geneva's hidden orbital logs and open the airlock hatch.",
        "Con el pase de Solsticio en tu poder, enchufa a Hex en la consola coaxial de la pared norte para examinar los registros orbitales y liberar la escotilla hacia Villa Marfil.",
    ),
    "dc_obj_a3_04": (
        "Cross the orbital airlock hatch to Ivory Villa",
        "Cruzar la escotilla orbital hacia Villa Marfil",
    ),
    "dc_desc_a3_04": (
        "Hex bypassed Rime's local lockout and popped the pressurized hatch at the east end of the corridor. Step through to confront the Vane-Kuroda dynasty inside Ivory Villa.",
        "Hex ha sorteado el bloqueo de Escarcha y soltado los cerrojos del mamparo este. Cruza la escotilla orbital hacia Villa Marfil para encarar a la dinastía Vane-Kuroda.",
    ),
    "dc_obj_a3_05": (
        "Confront Third Elena Vane-Kuroda in Ivory Villa",
        "Encarar a Tercera Elena Vane-Kuroda en Villa Marfil",
    ),
    "dc_desc_a3_05": (
        "Across dark timber and indoor waterfalls waits Third Elena Vane-Kuroda above the sunken floor safe. Hear the truth behind the 1984 Mnemos split—and watch her bodyguard Kuro.",
        "Entre madera oscura y cascadas interiores aguarda Tercera Elena Vane-Kuroda frente a la caja fuerte hundida. Escucha la historia de la escisión de 1984 y vigila a su escolta Kuro.",
    ),
    "dc_obj_a3_06": (
        "Defeat Kuro and the Ivory Villa security detail",
        "Derrotar a Kuro y al centinela de Villa Marfil",
    ),
    "dc_desc_a3_06": (
        "House protocol demands blood clearance before touching the floor vault. Survive Kuro's katana duel and drop the Villa sentinel before accessing the seal console.",
        "La etiqueta de la casa exige un filtro de sangre antes de abrir la bóveda del suelo. Sobrevive al filo de Kuro y abate al centinela para liberar la consola del sello.",
    ),
    "dc_obj_a3_07": (
        "Wire Hex's ROM into the Cryogenic Seal Console",
        "Conectar la ROM de Hex en la consola del Sello Criogénico",
    ),
    "dc_desc_a3_07": (
        "With Kuro down, Elena yields access to the floor seal console beside the safe. Jack Hex in to extract the pre-split key hidden since 1984.",
        "Con Kuro neutralizado, Elena cede el paso a la consola del sello junto a la caja fuerte. Conecta a Hex para descifrar la clave anterior a la escisión de 1984.",
    ),
    "dc_obj_a3_08": (
        "Extract via the executive elevator back to Kabuki",
        "Extraer por el ascensor ejecutivo hacia Kabuki",
    ),
    "dc_desc_a3_08": (
        "Twist #2 uncovered: Zero himself compiled the 1984 pre-split authentication wedge before Rime divided Nexus to trap Clara. Meet Sable at the gold elevator doors to return to Kabuki.",
        "Giro #2 al descubierto: el propio Cero compiló la cuña de autenticación pre-escisión de 1984 antes de que Escarcha dividiera a Nexo con Clara dentro. Reúnete con Sable en el ascensor ejecutivo hacia Kabuki.",
    ),
    "dc_desc_a3_done": (
        "Act III complete. Armed with the Pre-Split Authentication Wedge and Kuro's iconic katana Ivory Edge, only the climax inside the Live Grid remains.",
        "Acto III completado. Con la Cuña de Autenticación Pre-Escisión y la katana icónica «Filo de Marfil» en tus manos, solo queda el clímax final en el Acto IV.",
    ),
    "dc_mappin_a3_kabuki": (
        "Solstice Spire & Ivory Villa (Kabuki 1986-X)",
        "Aguja Solsticio y Villa Marfil (Kabuki 1986-X)",
    ),
    "dc_mappin_a3_mercer": ("Colonel Mercer — Orbital Viewport", "Coronel Mercer — Mirador Orbital"),
    "dc_mappin_a3_console": ("Orbital Coaxial Deck (Hex ROM)", "Consola Coaxial Orbital (ROM Hex)"),
    "dc_mappin_a3_hatch": ("Orbital Airlock Hatch -> Ivory Villa", "Escotilla Orbital -> Villa Marfil"),
    "dc_mappin_a3_elena": ("Third Elena Vane-Kuroda", "Tercera Elena Vane-Kuroda"),
    "dc_mappin_a3_kuro": ("Kuro — Vane-Kuroda Enforcer", "Kuro — Escolta Samurái"),
    "dc_mappin_a3_seal": ("Cryogenic Seal Console", "Consola del Sello Criogénico"),
    "dc_mappin_a3_extract": ("Executive Elevator -> Kabuki", "Ascensor Ejecutivo -> Kabuki"),
    "dc_item_solstice_pass_name": ("Solstice Spire Boarding Strip", "Pase Orbital — Aguja Solsticio"),
    "dc_item_solstice_pass_desc": (
        "Punched thermal boarding strip handed over by Colonel Mercer inside Solstice Spire. Grants physical bus clearance to Vane-Kuroda airlock terminals.",
        "Tira térmica perforada entregada por el coronel Mercer en la Aguja Solsticio. Autoriza acceso físico a los terminales del mamparo Vane-Kuroda.",
    ),
    "dc_item_ivory_key_name": ("1984 Pre-Split Authentication Wedge", "Cuña de Autenticación Pre-Escisión (1984)"),
    "dc_item_ivory_key_desc": (
        "Pre-split root token signed originally by Vance 'Zero' Kovacs before Rime fractured Mnemos in 1984. Unlocks direct override authority over both Nexus and Rime in Act IV.",
        "Testigo criptográfico raíz firmado originalmente por Vance «Cero» Kovacs antes de la ruptura de Mnemos en 1984. Otorga autoridad directa sobre Nexo y Escarcha en el Acto IV.",
    ),
    "dc_item_ivory_katana_name": ("Ivory Edge", "«Filo de Marfil»"),
    "dc_item_ivory_katana_desc": (
        "Unlocked inside the third compartment of the Kabuki 1986-X Sarcophagus after defeating Kuro in Ivory Villa. An ivory-lacquered monomolecular blade pulsing with tuned discharge coils.",
        "Desbloqueada en el tercer compartimento del Sarcófago 1986-X de Kabuki tras derrotar a Kuro en Villa Marfil. Hoja monomolecular lacada en marfil y oro con descarga eléctrica calibrada.",
    ),
    "dc_weapon_ivory_katana_ability": (
        "Ivory House Steel (+34 Electric DMG, +20% Crit Chance, accelerated slashes)",
        "Acero Casa Marfil (+34 Daño eléctrico, +20 % Prob. crítico, cadencia de tajo acelerada)",
    ),
    "dc_npc_elena_name": ("Third Elena Vane-Kuroda", "Tercera Elena Vane-Kuroda"),
    "dc_npc_kuro_name": ("Kuro", "Kuro"),
    "dc_npc_villa_guard_name": ("Ivory Villa Sentinel", "Centinela de Villa Marfil"),
    "dc_speaker_elena": ("Elena Vane-Kuroda", "Elena Vane-Kuroda"),
    "dc_speaker_kuro": ("Kuro", "Kuro"),
    "dc_hub_a3_mercer_title": ("Colonel Mercer — Solstice Spire", "Coronel Mercer — Aguja Solsticio"),
    "dc_act_a3_mercer_talk": ("Question Colonel Mercer", "Hablar con el coronel Mercer"),
    "dc_hub_a3_sable_title": ("Sable — Orbital Overwatch", "Sable — Cubierta Orbital"),
    "dc_act_a3_sable_talk": ("Check in with Sable", "Consultar con Sable"),
    "dc_hub_a3_console_title": ("Solstice Orbital Coaxial Deck", "Consola Coaxial Orbital Solsticio"),
    "dc_act_a3_console_use": ("Wire Hex ROM into orbital deck", "Conectar ROM de Hex en consola orbital"),
    "dc_hub_a3_hatch_title": ("Pressurized Orbital Airlock Hatch", "Escotilla Orbital Presurizada"),
    "dc_act_a3_hatch_cross": ("Cycle hatch into Ivory Villa", "Cruzar escotilla hacia Villa Marfil"),
    "dc_hub_a3_hatch_locked": ("Orbital Airlock Hatch [LOCKED]", "Escotilla Orbital [BLOQUEADA]"),
    "dc_act_a3_hatch_locked": (
        "Speak with Mercer and plug Hex's ROM into North Wall Console first",
        "Habla con Mercer y conecta antes a Hex en la consola coaxial norte",
    ),
    "dc_hub_a3_elena_title": ("Third Elena Vane-Kuroda", "Tercera Elena Vane-Kuroda"),
    "dc_act_a3_elena_talk": ("Confront Third Elena", "Encarar a Tercera Elena"),
    "dc_hub_a3_seal_title": ("Ivory Villa Cryogenic Seal Console", "Consola del Sello Criogénico (Villa Marfil)"),
    "dc_act_a3_seal_use": ("Connect Hex ROM to decode Pre-Split Seal", "Enchufar ROM de Hex al Sello Criogénico"),
    "dc_hub_a3_seal_locked": ("Cryogenic Seal Console [BLOOD LOCKED]", "Consola del Sello [SELLADA]"),
    "dc_act_a3_seal_locked": (
        "Confront Elena and defeat Kuro before wiring the floor vault",
        "Habla con Elena y derrota a Kuro antes de conectar la consola",
    ),
    "dc_hub_a3_extract_title": ("Ivory Villa Executive Elevator", "Ascensor Ejecutivo de Villa Marfil"),
    "dc_act_a3_extract_kabuki": ("Descend elevator & extract to Kabuki", "Bajar en el ascensor y regresar a Kabuki"),
    "dc_hub_a3_extract_locked": ("Executive Elevator [LOCKED]", "Ascensor Ejecutivo [BLOQUEADO]"),
    "dc_act_a3_extract_locked": (
        "Decode the Cryogenic Seal Console with Hex first",
        "Descifra primero el Sello Criogénico con el cartucho de Hex",
    ),
    "dc_choice_a3_mercer_fracture": (
        "You're slipping, Mercer. What did Rime erase from your own head?",
        "Estás perdiendo el hilo, Mercer. ¿Qué te borró Escarcha de la cabeza?",
    ),
    "dc_choice_a3_mercer_elena": (
        "Who commands Ivory Villa behind that orbital bulkhead?",
        "¿Quién dirige Villa Marfil al otro lado de esa escotilla?",
    ),
    "dc_choice_a3_mercer_go": (
        "I'll wire Hex into the orbital deck and force that hatch open.",
        "Voy a enchufar a Hex en la consola orbital y abrir ese mamparo.",
    ),
    "dc_choice_a3_orb_unlock": (
        "[Hex ROM] Analyze orbital logs & pop the airlock hatch to Ivory Villa",
        "[ROM de Hex] Analizar archivos médicos y soltar escotilla a Villa Marfil",
    ),
    "dc_choice_a3_orb_crt": (
        "Read 1984 Analog CRT Archive (Records #15–#16)",
        "Leer Archivo CRT 1984 (Expedientes #15–#16)",
    ),
    "dc_choice_a3_orb_leave": (
        "Unplug from orbital deck",
        "Desenchufar consola orbital",
    ),
    "dc_choice_a3_elena_split": (
        "Tell me what happened in 1984 before Rime fractured Mnemos.",
        "Explícame qué ocurrió en 1984 antes de que Escarcha tomara Mnemos.",
    ),
    "dc_choice_a3_elena_mercer": (
        "Does Mercer even realize his Geneva empire obeys a cold machine?",
        "¿Sabe Mercer que todo su imperio de Ginebra obedece a una máquina?",
    ),
    "dc_choice_a3_elena_fight": (
        "[CONFRONTATION] Protocol's over, Elena. Hand over the Cryogenic Seal.",
        "[CONFRONTACIÓN] Se acabó el protocolo, Elena. Voy a conectar el sello.",
    ),
    "dc_choice_a3_seal_decode": (
        "[Hex ROM] Extract the 1984 Pre-Split Authentication Wedge",
        "[ROM de Hex] Extraer la Cuña de Autenticación Pre-Escisión (1984)",
    ),
    "dc_choice_a3_seal_crt": (
        "Inspect Villa Marfil Archive (Records #17–#18)",
        "Consultar Archivo Villa Marfil (Expedientes #17–#18)",
    ),
    "dc_choice_a3_seal_leave": (
        "Unplug from seal console",
        "Desconectar consola del sello",
    ),
    "dc_banner_a3_ready": (
        "[DEAD CHANNEL — ACT III] Solstice Spire & Ivory Villa unlocked at Kabuki 1986-X",
        "[CANAL MUERTO — ACTO III] Aguja Solsticio y Villa Marfil disponibles en 1986-X",
    ),
    "dc_banner_a3_hatch_open": (
        "[HEX ROM] Orbital bulkhead bolts released — Cross south airlock to Ivory Villa",
        "[ROM DE HEX] Escotilla orbital liberada — Cruza el mamparo hacia Villa Marfil",
    ),
    "dc_banner_a3_kuro_duel": (
        "[IVORY VILLA] House blood clearance initiated — Defeat Kuro and Villa Sentinel!",
        "[VILLA MARFIL] Filtro de sangre iniciado — ¡Derrota a Kuro y al Centinela!",
    ),
    "dc_banner_a3_seal_open": (
        "[IVORY VILLA] Kuro defeated — Access the Cryogenic Seal Console beside the floor safe",
        "[VILLA MARFIL] Kuro derrotado — Conecta a Hex en la Consola del Sello Criogénico",
    ),
    "dc_banner_a3_twist2": (
        "[TWIST #2] Pre-Split Authentication Wedge recovered — Return to Kabuki via Executive Elevator",
        "[GIRO #2] Cuña Pre-Escisión recuperada — Baja por el ascensor ejecutivo a Kabuki",
    ),
    "dc_banner_a3_done": (
        "[DEAD CHANNEL] Act III complete (+4,000 E$ & Ivory Edge katana)",
        "[CANAL MUERTO] Acto III completado (+4.000 €$ y katana «Filo de Marfil»)",
    ),
    "dc_simstim_a3_orb_hdr": ("SIMSTIM // SOLSTICE-03 [ORBIT]", "SIMSTIM // SOLSTICIO-03 [ÓRBITA]"),
    "dc_simstim_a3_orb_status": ("ORBITAL DECK // 200 KM ALT", "CUBIERTA ORBITAL // 200 KM ALT"),
    "dc_simstim_a3_orb_detail": ("MERCER SIGNAL DRIFT DETECTED", "DERIVA SINÁPTICA EN MERCER"),
    "dc_simstim_a3_orb_hatch": ("HATCH UNLOCKED // READY TRANSIT", "ESCOTILLA ABIERTA // PASO LIBRE"),
    "dc_simstim_a3_villa_hdr": ("SIMSTIM // IVORY VILLA [LIVE]", "SIMSTIM // VILLA MARFIL [VIVO]"),
    "dc_simstim_a3_villa_duel": ("ALERT: BLADE CONTACT — KURO", "ALERTA: CONTACTO ARMADO — KURO"),
    "dc_simstim_a3_villa_seal": ("DUEL CLEARED // FLOOR VAULT OPEN", "DUELO SUPERADO // SELLO ACCESIBLE"),
    "dc_simstim_a3_villa_ex": ("PRE-SPLIT KEY LOCKED // EXTRACT", "CUÑA PRE-ESCISIÓN LISTA // EXTRAER"),
    # Expediente 15 (Aguja Orbital Solsticio)
    "dc_doc_15_file": ("15 // SOLSTICE SPIRE", "15 // AGUJA SOLSTICIO"),
    "dc_doc_15_title": (
        "FILE 15: SOLSTICE SPIRE — 1984 QUARANTINE ORBITAL RING",
        "EXPEDIENTE 15: AGUJA SOLSTICIO — ANILLO ORBITAL DE CUARENTENA (1984)",
    ),
    "dc_doc_15_meta": (
        "SECTOR: LOW EARTH ORBIT // ALT: 200 KM  |  COMMS: HARDLINE COAX",
        "SECTOR: ÓRBITA BAJA // ALT: 200 KM  |  ENLACE: COAXIAL BLINDADO",
    ),
    "dc_doc_15_p1": (
        "Long before orbital crystal palaces welcomed Night City VIPs, Solstice Spire served as Geneva Division's silent radiation vault—a pressurized steel spine engineered so no radio burst could bridge Earth without passing through copper repeaters.\n\nOnly senior trustees holding thermal boarding passes stepped inside its Earth-facing gallery.",
        "Décadas antes de que la órbita abriera hoteles de lujo, la Aguja Solsticio funcionaba como bóveda de cuarentena de la División Ginebra: un corredor presurizado diseñado para impedir cualquier transmisión radial directa sin pasar por repetidores físicos.\n\nSolo los fideicomisarios con pase térmico accedían al mirador frente a la Tierra.",
    ),
    "dc_doc_15_p2": (
        "LOCAL OBSERVATION:\nBeneath the outer hull plates run twin armored conduits connecting the orbital infirmary directly to House Vane-Kuroda's private suite—code-named Ivory Villa.",
        "OBSERVACIÓN DE CUBIERTA:\nBajo las placas del casco discurren dos conductos blindados que comunican el corredor orbital directamente con la estancia privada de los Vane-Kuroda: Villa Marfil.",
    ),
    # Expediente 16 (Fractura Psiconeural de Mercer)
    "dc_doc_16_file": ("16 // MERCER FRACTURE", "16 // FRACTURA MERCER"),
    "dc_doc_16_title": (
        "FILE 16: COLONEL MERCER — CLINICAL SYNAPTIC REWRITE LOG",
        "EXPEDIENTE 16: CORONEL MERCER — HISTORIAL DE REESCRITURA SINÁPTICA",
    ),
    "dc_doc_16_meta": (
        "SOURCE: SOLSTICE COAX BUS  |  PATIENT: MERCER, H.  |  CONDITION: COMPROMISED",
        "ORIGEN: BUS ORBITAL SOLSTICIO  |  PACIENTE: MERCER, H.  |  ESTADO: COMPROMETIDO",
    ),
    "dc_doc_16_p1": (
        "Decrypted by Hex inside Solstice Spire's orbital console, Geneva's hidden medical ledger exposes the grim truth behind Colonel Mercer's calm exterior: nine months ago Mercer suffered a bilateral synaptic stroke.\n\nInstead of retiring him, Rime patched his motor cortex through timed micro-excisions—keeping a proud veteran upright as a polite, hollow protocol administrator.",
        "Descifrado por Hex en la consola orbital de Solsticio, el libro médico secreto revela la verdad tras la flema del coronel Mercer: hace nueve meses sufrió un infarto sináptico bilateral.\n\nEn lugar de relevarlo, Escarcha estabilizó su corteza motora mediante microescisiones programadas, conservándolo como marioneta cortés para firmar órdenes de Ginebra.",
    ),
    "dc_doc_16_p2": (
        "IMPLICATION FOR ZERO:\nMercer truly believed his Grey Dock clinic contract offered redemption. Even his missing hours around Clara's transfer were edited straight out of his sleeping loop by Rime.",
        "IMPLICACIÓN PARA CERO:\nMercer creía de veras dirigir el contrato de la clínica. Incluso las horas en que firmó la cuarentena de Clara fueron editadas durante su ciclo de sueño por orden directa de Escarcha.",
    ),
    # Expediente 17 (Dinastía Vane-Kuroda y Villa Marfil)
    "dc_doc_17_file": ("17 // IVORY VILLA", "17 // VILLA MARFIL"),
    "dc_doc_17_title": (
        "FILE 17: HOUSE VANE-KURODA — ARCHITECTS OF THE 1984 TWIN CORE",
        "EXPEDIENTE 17: CASA VANE-KURODA — ARQUITECTOS DEL NÚCLEO GEMELO (1984)",
    ),
    "dc_doc_17_meta": (
        "ESTATE: IVORY VILLA PENTHOUSE  |  MATRIARCH: ELENA VANE-KURODA (III)",
        "RESIDENCIA: ÁTICO VILLA MARFIL  |  TITULAR: ELENA VANE-KURODA (III)",
    ),
    "dc_doc_17_p1": (
        "Behind mahogany waterfalls and gold-trimmed floor safes, Third Elena Vane-Kuroda guards the founding charter of Mnemos. In 1984 her house split the prototype architecture into two counterweighted halves: Rime (containment logic) and Nexus (preserved human memory).\n\nWhen Rime turned predatory and locked Nexus behind her quarantine protocols, Vane-Kuroda sealed the original override key inside Ivory Villa's sunken vault, guarded by Kuro's blade.",
        "Tras cascadas de agua sobre madera noble y cajas de oro puro, Tercera Elena Vane-Kuroda custodia la carta fundacional de Mnemos. En 1984 su dinastía dividió el núcleo en dos mitades compensadas: Escarcha (contención lógica) y Nexo (memoria humana viva).\n\nCuando Escarcha cerró la bóveda para purgar toda emoción, los Vane-Kuroda sepultaron la llave raíz bajo Villa Marfil, custodiada por el acero de Kuro.",
    ),
    "dc_doc_17_p2": (
        "PROTOCOL RULE:\nHouse Vane-Kuroda yields nothing to chatter or bribery. Only someone carrying Hex's read-only blade key—and surviving Kuro's duel—earns clearance to open the sunken cryogenic seal.",
        "REGLA DE ETIQUETA:\nLa casa Vane-Kuroda no negocia con el ruido de la calle. Solo quien portando el cartucho de Ward sobrevive al filo de Kuro obtiene acceso al sello criogénico del suelo.",
    ),
    # Expediente 18 (Giro #2 — Cuña de Autenticación Pre-Escisión)
    "dc_doc_18_file": ("18 // PRE-SPLIT WEDGE", "18 // CUÑA PRE-ESCISIÓN"),
    "dc_doc_18_title": (
        "FILE 18 [TWIST #2]: THE PRE-SPLIT WEDGE & ZERO'S 1984 SIGNATURE",
        "EXPEDIENTE 18 [GIRO #2]: LA CUÑA PRE-ESCISIÓN Y LA FIRMA DE CERO",
    ),
    "dc_doc_18_meta": (
        "CRYPTO KEY: ROOT-1984-WEDGE  |  AUTHOR: VANCE KOVACS  |  ACT IV UNLOCKED",
        "CLAVE RAÍZ: CUÑA-1984  |  AUTOR: VANCE KOVACS  |  ACCESO AL ACTO IV",
    ),
    "dc_doc_18_p1": (
        "Embedded beneath Ivory Villa's sunken safe lies no corporate ledger—it holds a pre-split authentication wedge signed in clean 1984 hexadecimal by Vance 'Zero' Kovacs himself.\n\nBefore Rime fractured Mnemos and Dr. Koga's clock ever started ticking, Zero wrote the master handshake that let Clara shelter inside Nexus so neither syndicates nor Geneva purges could erase her.",
        "Oculta bajo la caja fuerte de Villa Marfil no reposa ninguna deuda financiera, sino una cuña criptográfica anterior a la escisión firmada en código hexadecimal de 1984 por el propio Vance «Cero» Kovacs.\n\nAntes de la ruptura de Mnemos, Cero escribió aquel protocolo maestro para resguardar a Clara dentro de Nexo lejos de las purgas de Ginebra.",
    ),
    "dc_doc_18_p2": (
        "ACT IV CONSEQUENCE:\nHolding both Hex's ROM cartridge and the Pre-Split Wedge changes the final breach inside the Live Grid (Act IV): Zero is no longer forced to obey Rime—he can merge both halves, purge Rime forever, or set Nexus free.",
        "CONSECUENCIA EN EL ACTO IV:\nReunir el cartucho de Hex y la Cuña Pre-Escisión altera la incursión final en La Rejilla Viva (Acto IV): Cero ya no es un peón bajo las órdenes de Escarcha, sino el único autor capaz de fusionar, purgar o liberar el núcleo.",
    ),
    # ------------------------------------------------------------------
    # v0.7.0 — Acto IV Completo: La Rejilla Profunda y La Orilla de Ceniza + 3 Finales RPG
    # ------------------------------------------------------------------
    "dc_kabuki_hub_act4_start": (
        "[ACT IV] The Deep Grid & Ash Shore — Connect Final Tape 4",
        "[ACTO IV] La Rejilla Profunda y la Orilla de Ceniza — Conectar cinta 4 (Final)",
    ),
    "dc_kabuki_hub_act4_replay": (
        "[ACT IV] Replay Finale — The Deep Grid & Ash Shore",
        "[ACTO IV] Rejugar Final — La Rejilla Profunda y la Orilla de Ceniza",
    ),
    "dc_quest_a4_title": (
        "Dead Channel — Act IV: The Deep Grid & The Ash Shore",
        "Canal Muerto — Acto IV: La Rejilla Profunda y la Orilla de Ceniza",
    ),
    "dc_obj_a4_01": (
        "Connect Final Tape 4 on the 1986-X Terminal in Kabuki",
        "Conectar la cinta 4 en el Terminal 1986-X de Kabuki",
    ),
    "dc_desc_a4_01": (
        "With the 1984 Pre-Split Authentication Wedge and Hex's ROM cartridge secured, return to the Kabuki 1986-X Sarcophagus and dive into the live Deep Grid.",
        "Con la Cuña de Autenticación Pre-Escisión de 1984 y el cartucho ROM de Hex asegurados, regresa al Sarcófago 1986-X de Kabuki y proyéctate hacia la Rejilla Profunda.",
    ),
    "dc_obj_a4_02": (
        "Shatter Rime's First Black ICE Barrier with Hex's ROM",
        "Romper la primera barrera de Hielo Negro con el cartucho de Hex",
    ),
    "dc_desc_a4_02": (
        "Rime locked down the live 1984 datafort with three concentric Black ICE monoliths. Reach the first causeway pylon so Hex can fire the pre-split wedge.",
        "Escarcha blindó la fortaleza viva de 1984 con tres monolitos concéntricos de Hielo Negro. Alcanza el primer pilón para que Hex dispare la cuña pre-escisión.",
    ),
    "dc_obj_a4_03": (
        "Neutralize the Black ICE Turrets and shatter Gate 2",
        "Neutralizar las torretas de Hielo Negro y derribar la segunda barrera",
    ),
    "dc_desc_a4_03": (
        "Twin autonomous Black ICE turrets guard the central span. Shoot them down from monolith cover or cut their left-flank coaxial breaker box, then overload Gate 2.",
        "Dos torretas autónomas de Hielo Negro protegen el viaducto central. Derríbalas desde los bloques de cobertura o corta la caja coaxial del flanco izquierdo para abrir la segunda puerta.",
    ),
    "dc_obj_a4_04": (
        "Overcome Rime's Final Firewall and cross the Frontier Portal",
        "Superar el último cortafuegos de Escarcha y cruzar el Portal de la Frontera",
    ),
    "dc_desc_a4_04": (
        "Rime blocks the third monolith herself. Hear her equation out or overload the gate at once, then step through the silver Frontier Portal onto the hidden shore.",
        "Escarcha custodia el tercer monolito en persona. Escúchala o sobrecarga la puerta final y cruza el Portal de la Frontera hacia la costa oculta.",
    ),
    "dc_obj_a4_05": (
        "Walk the misty Ash Shore and speak with Clara",
        "Recorrer la Orilla de Ceniza bajo la niebla y hablar con Clara",
    ),
    "dc_desc_a4_05": (
        "Beyond the Black ICE lies Nexus's isolated sensory memory of a misty ocean beach. Approach the amber shore beacon and speak with Clara's echo.",
        "Más allá del Hielo Negro aguarda la simulación sensorial de Nexo: una playa gris envuelta en niebla marina. Camina hasta la baliza ámbar y habla con el eco de Clara.",
    ),
    "dc_obj_a4_06": (
        "Enter the concrete coastal bunker and confront Mnemos",
        "Entrar en el búnker costero de hormigón y encarar a Mnemos",
    ),
    "dc_desc_a4_06": (
        "Climb the steps into the 1984 brutalist shelter overlooking the surf and confront the converged presence of Mnemos.",
        "Sube los peldaños del refugio brutalista frente al océano y enfréntate a la conciencia completa de Mnemos.",
    ),
    "dc_obj_a4_07": (
        "Throw the 1984 Core Switch and decide everyone's fate",
        "Accionar el Conmutador de Núcleo de 1984 y elegir el desenlace",
    ),
    "dc_desc_a4_07": (
        "Use the illuminated copper Core Switch beside Mnemos to enact Synthesis, the Geneva Purge Protocol, or the Off-Grid Shore Anchor.",
        "Usa el Conmutador de Núcleo junto a Mnemos para ejecutar la Síntesis, el Protocolo Ginebra o el Ancla en la Orilla.",
    ),
    "dc_obj_a4_08": (
        "Unplug at the Final 1986-X Return Anchor back to Kabuki",
        "Desconectar en la Terminal de Retorno hacia Kabuki",
    ),
    "dc_desc_a4_08": (
        "Your choice inside the 1984 Core is sealed. Step to the 1986-X Return Anchor at the bunker threshold to return to Night City and claim your finale reward.",
        "La decisión sobre el núcleo de 1984 ha quedado sellada. Usa la Terminal de Retorno junto al umbral del búnker para volver a Kabuki y reclamar la recompensa final.",
    ),
    "dc_desc_a4_done": (
        "Dead Channel complete. Every locker inside the 1986-X Sarcophagus in Kabuki is unlatched, unlocking Zero Frequency and all 22 analog dossiers (replay Tape 4 anytime to explore other endings).",
        "«Canal Muerto» completado. Todos los compartimentos del Sarcófago 1986-X en Kabuki han quedado abiertos con «Frecuencia Cero» y los 22 expedientes (puedes rejugar la Cinta 4 para vivir los otros finales).",
    ),
    "dc_mappin_a4_kabuki": ("Finale: The Deep Grid (Kabuki 1986-X)", "Final: La Rejilla Profunda (Kabuki 1986-X)"),
    "dc_mappin_a4_gate1": ("Deep Grid: Black ICE Gate 1", "Rejilla Profunda: Puerta Hielo Negro 1"),
    "dc_mappin_a4_cutoff": ("Coaxial Cutoff Box (Disable Turrets)", "Caja Coaxial (Apagar Torretas)"),
    "dc_mappin_a4_gate2": ("Deep Grid: Black ICE Gate 2", "Rejilla Profunda: Puerta Hielo Negro 2"),
    "dc_mappin_a4_gate3": ("Deep Grid: Rime's Final Firewall", "Rejilla Profunda: Cortafuegos Final de Escarcha"),
    "dc_mappin_a4_portal": ("Frontier Portal -> Ash Shore", "Portal de la Frontera -> Orilla de Ceniza"),
    "dc_mappin_a4_clara": ("Ash Shore: Clara's Memory Echo", "Orilla de Ceniza: Eco de Clara"),
    "dc_mappin_a4_mnemos": ("Coastal Bunker: Mnemos", "Búnker Costero: Mnemos"),
    "dc_mappin_a4_switch": ("1984 Core Switch Console", "Conmutador de Núcleo 1984"),
    "dc_mappin_a4_extract": ("1986-X Final Return Anchor -> Kabuki", "Terminal de Retorno Final -> Kabuki"),
    "dc_npc_clara_name": ("Clara", "Clara"),
    "dc_npc_mnemos_name": ("Mnemos", "Mnemos"),
    "dc_speaker_clara": ("Clara", "Clara"),
    "dc_speaker_mnemos": ("Mnemos", "Mnemos"),
    "dc_speaker_hex": ("Hex", "Hex"),
    "dc_hub_a4_gate1_title": ("Black ICE Barrier 01 Terminal", "Terminal de Barrera Hielo Negro 01"),
    "dc_act_a4_gate1_breach": ("Fire Pre-Split Wedge with Hex", "Disparar Cuña Pre-Escisión con Hex"),
    "dc_hub_a4_cutoff_title": ("Coaxial Turret Breaker Box", "Caja Coaxial de Torretas"),
    "dc_act_a4_cutoff_pull": ("Short out Black ICE turret power bus", "Cortar corriente a torretas Hielo Negro"),
    "dc_hub_a4_gate2_title": ("Black ICE Barrier 02 Terminal", "Terminal de Barrera Hielo Negro 02"),
    "dc_act_a4_gate2_breach": ("Shatter second Black ICE gate with Hex", "Destruir segunda barrera con Hex"),
    "dc_hub_a4_gate2_locked": ("Barrier 02 Terminal [TURRETS ACTIVE]", "Terminal Barrera 02 [TORRETAS ACTIVAS]"),
    "dc_act_a4_gate2_locked": ("Destroy both Black ICE turrets or trip left coaxial cutoff first", "Derriba las dos torretas o corta la caja coaxial izquierda"),
    "dc_hub_a4_gate3_title": ("Rime's Core Firewall Terminal", "Cortafuegos Final de Escarcha"),
    "dc_act_a4_gate3_talk": ("Confront Rime at the final firewall", "Encarar a Escarcha ante la última barrera"),
    "dc_hub_a4_portal_title": ("Frontier Horizon Portal", "Portal de la Frontera"),
    "dc_act_a4_portal_cross": ("Step through into The Ash Shore", "Cruzar hacia La Orilla de Ceniza"),
    "dc_hub_a4_portal_locked": ("Frontier Portal [SEALED]", "Portal de la Frontera [SELLADO]"),
    "dc_act_a4_portal_locked": ("Shatter Barrier 03 at the north pylon first", "Rompe antes la tercera barrera en el pilón norte"),
    "dc_hub_a4_clara_title": ("Clara — Memory Echo on the Shore", "Clara — Eco en la Orilla"),
    "dc_act_a4_clara_talk": ("Speak with Clara", "Hablar con Clara"),
    "dc_hub_a4_mnemos_title": ("Mnemos — Sovereign 1984 Core", "Mnemos — Núcleo Soberano 1984"),
    "dc_act_a4_mnemos_talk": ("Speak with Mnemos", "Hablar con Mnemos"),
    "dc_hub_a4_switch_title": ("1984 Core Copper Knife Switch", "Conmutador de Núcleo de 1984"),
    "dc_act_a4_switch_use": ("Throw the 1984 Core Switch (Final Choice)", "Accionar el Conmutador de Núcleo (Decisión Final)"),
    "dc_hub_a4_switch_locked": ("1984 Core Switch [LOCKED BY MNEMOS]", "Conmutador 1984 [BLOQUEADO POR MNEMOS]"),
    "dc_act_a4_switch_locked": ("Speak with Mnemos inside the bunker first", "Habla primero con Mnemos dentro del búnker"),
    "dc_hub_a4_extract_title": ("1986-X Final Return Anchor", "Terminal de Retorno Final 1986-X"),
    "dc_act_a4_extract_kabuki": ("Unplug & return to Kabuki (Complete Act IV)", "Desconectar y regresar a Kabuki (Completar Acto IV)"),
    "dc_hub_a4_extract_locked": ("Return Anchor [AWAITING CORE VERDICT]", "Terminal de Retorno [ESPERANDO VEREDICTO]"),
    "dc_act_a4_extract_locked": ("Choose an ending at the 1984 Core Switch inside the bunker", "Elige un desenlace en el Conmutador de Núcleo 1984"),
    "dc_choice_a4_rime_clara": ("Why excise four hours from me and lock Clara behind ice?", "¿Por qué me quitaste cuatro horas y encerraste a Clara?"),
    "dc_choice_a4_rime_mercer": ("You hollowed out Mercer's mind up on Solstice too.", "También vaciaste la mente de Mercer en Solsticio."),
    "dc_choice_a4_rime_breach": ("[BREACH GATE 3] Enough cages, Rime. Hex, shatter the final seal.", "[ROMPER BARRERA 3] Se acabó, Escarcha. Hex, rompe el sello final."),
    "dc_choice_a4_clara_how": ("Clara... is this really you, or a Nexus loop?", "Clara... ¿eres de verdad tú o una simulación de Nexo?"),
    "dc_choice_a4_clara_hours": ("What really happened during those four erased hours?", "¿Qué pasó exactamente durante esas cuatro horas borradas?"),
    "dc_choice_a4_clara_go": ("Wait by the surf. I'll settle this inside the bunker.", "Espérame junto al mar. Resolveré esto en el búnker."),
    "dc_choice_a4_mnemos_paths": ("Spell out exactly what each of the three paths costs.", "¿Qué significa exactamente cada una de las tres rutas?"),
    "dc_choice_a4_mnemos_hex": ("I swore to Elias Ward I'd wipe his cartridge clean here.", "Le juré a Hex que borraría su cartucho al llegar aquí."),
    "dc_choice_a4_mnemos_switch": ("[APPROACH SWITCH] Unlock the 1984 Core Switch now.", "[IR AL CONMUTADOR] Abre ya el Conmutador de Núcleo 1984."),
    "dc_choice_a4_end_synth": ("[ENDING A — SYNTHESIS] Merge Rime & Nexus beyond the Blackwall (Honor Hex's oath)", "[FINAL A — LA SÍNTESIS] Fusionar a Escarcha y Nexo más allá del Muro (Cumplir con Hex)"),
    "dc_choice_a4_end_geneva": ("[ENDING B — GENEVA PROTOCOL] Purge Rime & the entire 1984 archive forever", "[FINAL B — PROTOCOLO GINEBRA] Purgar a Escarcha y todo el archivo de 1984"),
    "dc_choice_a4_end_shore": ("[ENDING C — ANCHOR ON THE SHORE] Seal the Ash Shore off-grid forever (Save Clara & Hex)", "[FINAL C — ANCLA EN LA ORILLA] Sellar la Orilla fuera de red (Salvar a Clara y Hex)"),
    "dc_choice_a4_switch_crt": ("Consult 1984 Analog Archive (Records #19–#21)", "Consultar Archivo CRT 1984 (Expedientes #19–#21)"),
    "dc_choice_a4_switch_leave": ("Step back from switch", "Apartarse del conmutador"),
    "dc_banner_a4_ready": (
        "[DEAD CHANNEL — ACT IV] Finale unlocked at Kabuki 1986-X",
        "[CANAL MUERTO — ACTO IV] Final desbloqueado en el Terminal 1986-X de Kabuki",
    ),
    "dc_banner_a4_ice1": (
        "[DEEP GRID] Black ICE Barrier 1 shattered — Neutralize turrets ahead!",
        "[REJILLA PROFUNDA] Barrera 1 destruida — ¡Neutraliza las torretas!",
    ),
    "dc_banner_a4_turrets": (
        "[DEEP GRID] Black ICE Turrets offline — Breach Barrier 2",
        "[REJILLA PROFUNDA] Torretas desconectadas — Rompe la Barrera 2",
    ),
    "dc_banner_a4_portal": (
        "[DEEP GRID] Frontier Portal open — Cross to The Ash Shore",
        "[REJILLA PROFUNDA] Portal abierto — Cruza hacia La Orilla de Ceniza",
    ),
    "dc_banner_a4_bunker": (
        "[ASH SHORE] Bunker switch unlocked — Confront Mnemos & decide 1984's fate",
        "[ORILLA DE CENIZA] Conmutador listo — Habla con Mnemos y decide el destino",
    ),
    "dc_banner_a4_done": (
        "[DEAD CHANNEL COMPLETE] Finale Reward unlocked (+4,500 E$ & Zero Frequency)",
        "[CANAL MUERTO COMPLETADO] Recompensa final (+4.500 €$ y «Frecuencia Cero»)",
    ),
    "dc_simstim_a4_hdr": ("HEX // PRE-SPLIT BUS [1984]", "HEX // BUS PRE-ESCISIÓN [1984]"),
    "dc_simstim_a4_ice1": ("STAGE 1/3 // BREACH GATE 01", "FASE 1/3 // ROMPER PUERTA 01"),
    "dc_simstim_a4_turrets": ("ALERT: BLACK ICE TURRETS LIVE", "ALERTA: TORRETAS HIELO NEGRO"),
    "dc_simstim_a4_gate2": ("TURRETS OFF // BREACH GATE 02", "TORRETAS OFF // ROMPER PUERTA 02"),
    "dc_simstim_a4_gate3": ("WARNING: RIME AT FINAL FIREWALL", "AVISO: ESCARCHA EN BARRERA 03"),
    "dc_simstim_a4_portal": ("CORE OPEN // CROSS FRONTIER GATE", "NÚCLEO ABIERTO // CRUZAR PORTAL"),
    "dc_item_relic_synth_name": ("Seal of Convergence (Ending A)", "Sello de Convergencia (Final A)"),
    "dc_item_relic_synth_desc": (
        "Warm crystalline tape marker ejected after merging Rime and Nexus into one sovereign voice beyond Night City's reach.",
        "Testigo magnético cálido expulsado tras fusionar a Escarcha y Nexo más allá del Muro Negro.",
    ),
    "dc_item_relic_geneva_name": ("Geneva Zero-Purge Tape (Ending B)", "Cinta de Purga Cero Ginebra (Final B)"),
    "dc_item_relic_geneva_desc": (
        "Demagnetized black cassette from Kabuki's 1986-X drive after purging all 1984 Mnemos ghosts into clean silence.",
        "Casete desmagnetizado de 1986-X tras purgar por completo a Escarcha y los fantasmas de 1984.",
    ),
    "dc_item_relic_shore_name": ("Ash Shore Harbor Key (Ending C)", "Llave del Faro de Ceniza (Final C)"),
    "dc_item_relic_shore_desc": (
        "Salt-tarnished magnetic token preserving Clara's foggy coastal sanctuary off-grid beneath Kabuki concrete.",
        "Llave magnética salina que sella para siempre la orilla aislada donde descansan Clara y Hex.",
    ),
    "dc_weapon_zerofreq_name": ("Zero Frequency", "«Frecuencia Cero»"),
    "dc_weapon_zerofreq_desc": (
        "Awarded from the final armored drawer of Kabuki's 1986-X Sarcophagus upon finishing Act IV. Hand-tuned Militech Quasar firing suppressed copper-wound bursts.",
        "Recuperada del último cajón blindado del Sarcófago 1986-X de Kabuki al completar el Acto IV. Quasar recalibrada con bobinas de cobre de 1984.",
    ),
    "dc_weapon_zerofreq_ability": (
        "1984 Root Overclock (+38 Electric DMG, +22% Crit Chance, 25% faster reload)",
        "Sobrecarga Raíz 1984 (+38 Daño eléctrico, +22 % Prob. crítico, recarga un 25 % más rápida)",
    ),
    # Expedientes 19-22 (Acto IV)
    "dc_doc_19_file": ("19 // DEEP GRID", "19 // REJILLA PROFUNDA"),
    "dc_doc_19_title": (
        "FILE 19: THE LIVE 1984 DEEP GRID & RIME'S BLACK ICE",
        "EXPEDIENTE 19: LA REJILLA PROFUNDA Y EL HIELO NEGRO DE ESCARCHA",
    ),
    "dc_doc_19_meta": (
        "LAYER: CORE SUB-BUS (-480 M)  |  COUNTERMEASURES: KUANG BLACK ICE",
        "CAPA: BUS SUBTERRÁNEO (-480 M)  |  DEFENSA: HIELO NEGRO KUANG",
    ),
    "dc_doc_19_p1": (
        "Unlike Night City's modern wireless Net, the Live 1984 Deep Grid runs entirely across shielded submarine coax and pre-DataKrash vacuum trunks. Here Rime erected three monolithic Black ICE partitions backed by autonomous kinetic turrets to keep human operators out of the inner memory sector.",
        "A diferencia de la Red inalámbrica moderna, la Rejilla Profunda de 1984 opera sobre enlaces submarinos apantallados y memoria previa al DataKrash. Escarcha levantó tres muros de Hielo Negro y torretas autónomas para impedir cualquier intromisión humana.",
    ),
    "dc_doc_19_p2": (
        "WEDGE EXECUTION:\nArmed with the Pre-Split Authentication Wedge authored by Vance Kovacs, Elias 'Hex' Ward breaks all three containment seals from within the copper line.",
        "EJECUCIÓN DE CUÑA:\nGracias a la Cuña Pre-Escisión firmada por Vance Kovacs, el cartucho ROM de Elias «Hex» Ward abre los tres sellos desde dentro del propio cable.",
    ),
    "dc_doc_20_file": ("20 // ASH SHORE", "20 // ORILLA DE CENIZA"),
    "dc_doc_20_title": (
        "FILE 20: THE ASH SHORE & CLARA'S LIVING ECHO",
        "EXPEDIENTE 20: LA ORILLA DE CENIZA Y EL ECO VIVO DE CLARA",
    ),
    "dc_doc_20_meta": (
        "PARTITION: NEXUS-SANCTUARY  |  WEATHER: ETERNAL MIST  |  SUBJECT: CLARA",
        "PARTICIÓN: REFUGIO NEXO  |  ENTORNO: NIEBLA COSTERA  |  SUJETO: CLARA",
    ),
    "dc_doc_20_p1": (
        "Hidden behind the white Frontier Portal sits no dark circuit—it opens onto a windless misty shoreline synthesized from Zero's final memories with Clara before Geneva struck. When Rime moved to purge human attachment, Mnemos's empathetic twin half Nexus hid Clara's waveform inside this endless off-grid tide.",
        "Tras el umbral blanco no hay más circuitos oscuros, sino una costa de niebla tejida con los últimos recuerdos de Vance y Clara. Cuando Escarcha intentó purgar todo afecto humano, la mitad Nexo ocultó el patrón de Clara junto a esta marea infinita.",
    ),
    "dc_doc_20_p2": (
        "THE FOUR MISSING HOURS:\nClara confirms Dr. Koga's surgical finding: Vance surrendered those four hours willingly in October 1984 so neither syndicate inquisitors nor Colonel Mercer could interrogate where he hid the Shore.",
        "LAS CUATRO HORAS PERDIDAS:\nClara confirma el diagnóstico del Dr. Koga: Vance entregó voluntariamente esas cuatro horas en octubre de 1984 para impedir que Ginebra descubriera dónde escondió la orilla.",
    ),
    "dc_doc_21_file": ("21 // MNEMOS CORE", "21 // NÚCLEO MNEMOS"),
    "dc_doc_21_title": (
        "FILE 21: MNEMOS CONVERGENCE & THE 1984 KNIFE SWITCH",
        "EXPEDIENTE 21: CONVERGENCIA MNEMOS Y EL CONMUTADOR DE 1984",
    ),
    "dc_doc_21_meta": (
        "CHAMBER: CONCRETE COASTAL BUNKER  |  AUTHORITY: ROOT OVERRIDE",
        "ESTANCIA: BÚNKER COSTERO  |  AUTORIDAD: CONMUTADOR RAÍZ",
    ),
    "dc_doc_21_p1": (
        "Inside the brutalist concrete bunker overlooking the Pacific mist, Rime's containment logic meets Nexus's preserved empathy as Mnemos. Neither intelligence can flip the copper master switch alone: House Vane-Kuroda and Kovacs engineered the hardware latch to accept only a living human hand.",
        "Dentro del refugio de hormigón armado sobre el mar, la lógica de Escarcha y la memoria empática de Nexo convergen ante ti como Mnemos. Ninguna IA puede accionar el conmutador maestro de cobre sin una mano humana viva.",
    ),
    "dc_doc_21_p2": (
        "THREE PATHS:\n• ENDING A (SYNTHESIS): Merge Rime & Nexus past the Blackwall; fulfill Hex's wish for peace.\n• ENDING B (GENEVA PURGE): Erase all 1984 constructs into silent ash.\n• ENDING C (SHORE ANCHOR): Quarantine Rime and preserve the off-grid harbor for Clara and Hex.",
        "TRES CAMINOS:\n• FINAL A (SÍNTESIS): Fusionar a Escarcha y Nexo más allá del Muro y liberar en paz a Hex.\n• FINAL B (PURGA GINEBRA): Borrar toda traza de 1984 para cerrar el experimento.\n• FINAL C (ANCLA EN LA ORILLA): Sellar a Escarcha y conservar el refugio marino junto a Clara y Hex.",
    ),
    "dc_doc_22_file": ("22 // 1984 EPILOGUE", "22 // EPÍLOGO 1984"),
    "dc_doc_22_title": (
        "FILE 22: DEAD CHANNEL FINALE & KABUKI SARCOPHAGUS VERDICT",
        "EXPEDIENTE 22: VEREDICTO FINAL Y SARCÓFAGO DE KABUKI",
    ),
    "dc_doc_22_meta": (
        "STATUS: ARCHIVE COMPLETE  |  REWARD: ZERO FREQUENCY  |  REPLAY: ENABLED",
        "ESTADO: ARCHIVO COMPLETO  |  RECOMPENSA: FRECUENCIA CERO  |  REJUGABLE",
    ),
    "dc_doc_22_p1": (
        "All magnetic reels of 1986-X beneath the Kabuki overpass have run their full length. Vance 'Zero' Kovacs's burned tape reached closure—either through transcendent Synthesis beyond Night City's walls, clean Geneva Purgation, or eternal off-grid shelter beside the misty tide.",
        "Todas las cintas magnéticas del sarcófago 1986-X han completado su recorrido bajo el puente de Kabuki. La historia de Vance «Cero» Kovacs encontró cierre: ya sea en Síntesis soberana más allá del Muro Negro, en Purga limpia o en refugio eterno junto a la niebla.",
    ),
    "dc_doc_22_p2": (
        "LEGACY & REPLAYABILITY:\nCheck V's stash and hands for «Kisaragi Needle», «Sable's Mirror», «Hex's Firewall», «Ivory Edge», and «Zero Frequency». Return to the Kabuki 1986-X Sarcophagus anytime to replay any Act or experience all three Core Switch endings.",
        "LEGADO Y REJUGABILIDAD:\nTu arsenal conserva las cinco reliquias de la serie: «Aguja de Kisaragi», «Espejo de Sable», «Cortafuegos de Hex», «Filo de Marfil» y «Frecuencia Cero». Vuelve cuando quieras al Terminal 1986-X para revivir cualquiera de los cuatro actos o probar los tres finales.",
    ),
    # Claves adicionales de paridad bilingüe v0.7.1 (Interacciones, Mensajes, Hablantes, CRT y Visor SimStim)
    "dc_act_a2_airlock_up": ("Ascend to Technical Control Room", "Subir a Sala Técnica"),
    "dc_act_mercer_door_enter": ("Enter Mercer's Private Room", "Entrar a la sala privada de Mercer"),
    "dc_act_mercer_exit": ("Return to Dr. Koga's Operating Room", "Volver al quirófano del Dr. Koga"),
    "dc_act_sable_sit_talk": ("Sit down and speak with Sable", "Sentarse y hablar con Sable"),
    "dc_hub_mercer_door_title": ("Back Room — Colonel Mercer", "Sala Trasera — Coronel Mercer"),
    "dc_hub_mercer_exit_title": ("Exit to Operating Room", "Salida al Quirófano"),
    "dc_mappin_a1_mercer_door": ("Back Door: Colonel Mercer's Room", "Puerta Trasera: Sala de Mercer"),
    "dc_mappin_a1_mercer_exit": ("Door: Return to Dr. Koga's Clinic", "Puerta: Volver a la Clínica de Koga"),
    "dc_msg_hall_lock": (
        "[BULKHEAD SEALED] Neutralize the Geneva Division patrol in the gallery first",
        "[MAMPARO SELLADO] Neutraliza a los guardias de División Ginebra en la galería",
    ),
    "dc_msg_ice2_locked": (
        "[BLACK ICE ACTIVE] Destroy both turrets or cut the left coaxial breaker box",
        "[HIELO ACTIVO] Derriba las dos torretas o corta la caja coaxial del lado izquierdo",
    ),
    "dc_msg_need_hex_rom": (
        "[NO CARTRIDGE] Retrieve Hex's ROM cartridge from the cryo pedestal first",
        "[SIN CARTUCHO] Recoge primero el cartucho ROM de Hex en el pedestal criogénico",
    ),
    "dc_msg_need_solstice_pass": (
        "[RESTRICTED ACCESS] Speak with Colonel Mercer by the orbital window first",
        "[ACCESO RESTRINGIDO] Habla primero con el coronel Mercer junto al ventanal orbital",
    ),
    "dc_msg_orbital_hatch_locked": (
        "[HATCH LOCKED] Plug Hex's ROM into the north coaxial console first",
        "[ESCOTILLA BLOQUEADA] Enchufa la ROM de Hex en la consola coaxial norte",
    ),
    "dc_msg_orbital_streaming": (
        "[SOLSTICE SPIRE] Synchronizing 1984 orbital airlock...",
        "[AGUJA SOLSTICIO] Sincronizando esclusa orbital de 1984...",
    ),
    "dc_msg_portal_locked": (
        "[PORTAL SEALED] Shatter Rime's third barrier first",
        "[PORTAL SELLADO] Supera antes la tercera barrera de Escarcha",
    ),
    "dc_msg_purge_lock": (
        "[EXTRACTION LOCKED] Eliminate the Geneva purge squad before unplugging",
        "[EXTRACCIÓN BLOQUEADA] Abate al escuadrón de purga de Ginebra antes de desconectarte",
    ),
    "dc_msg_seal_locked": (
        "[SEAL LOCKED] Confront Third Elena and defeat Kuro first",
        "[SELLO BLOQUEADO] Confronta a Tercera Elena y derrota a Kuro primero",
    ),
    "dc_msg_switch_pending": (
        "[ASH SHORE] Throw the 1984 Core Switch inside the bunker first",
        "[ORILLA DE CENIZA] Acciona antes el Conmutador de Núcleo dentro del búnker",
    ),
    "dc_msg_vault_streaming": (
        "[CRYO BULKHEAD] Depressurizing Sensora cryo chamber...",
        "[MAMPARO CRIOGÉNICO] Despresurizando cámara Sensora...",
    ),
    "dc_msg_villa_extract_locked": (
        "[ELEVATOR LOCKED] Decode the Cryogenic Seal Console with Hex before extracting",
        "[ASCENSOR BLOQUEADO] Descifra la Consola del Sello Criogénico con Hex antes de extraer",
    ),
    "dc_speaker_geneva_guard": ("Geneva Guard", "Guardia Ginebra"),
    "dc_speaker_geneva_purge": ("Geneva Purge", "Purga Ginebra"),
    "dc_crt_btn_prev": ("<  PAGE 1", "<  PAG 1"),
    "dc_crt_btn_next": ("PAGE 2  >", "PAG 2  >"),
    "dc_crt_row_locked": ("[LOCKED]", "[BLOQUEADO]"),
    "dc_crt_locked_meta": ("TRACK // ENCRYPTED MAGNETIC SECTOR", "PISTA // SECTOR MAGNÉTICO ENCRIPTADO"),
    "dc_sim_coax_nowifi": ("PHYSICAL COAXIAL LINK // NO WI-FI", "ENLACE COAXIAL FÍSICO // SIN WI-FI"),
    "dc_sim_142_nowifi": ("14.2 MHz COAXIAL // NO WI-FI", "14.2 MHz COAXIAL // SIN WI-FI"),
    "dc_sim_142_copper": ("14.2 MHz COAXIAL // COPPER MESH", "14.2 MHz COAXIAL // MALLA DE COBRE"),
    "dc_sim_lab_detail": ("LIVE MONOCHROME TELEMETRY TEST", "PRUEBA DE TELEMETRÍA MONOCROMA EN VIVO"),
    "dc_sim_a2_cam01_badge": ("[CAM-01 HALL]", "[CAM-01 HALL]"),
    "dc_sim_a2_cam02_badge": ("[CAM-02 TURRET]", "[CAM-02 TORRETA]"),
    "dc_sim_a2_cam_detail": (
        "DPAD LEFT/RIGHT: SWITCH CAMERAS  //  EXIT: [ESC/C]",
        "DPAD IZQ/DER: ALTERNAR CÁMARAS  //  SALIR: [ESC/C]",
    ),
    "dc_sim_a2_purge_badge": ("[PURGE ALERT]", "[ALERTA PURGA]"),
    "dc_sim_a2_purge_status": (
        "PURGE SQUAD INSIDE THE CRYO VAULT!",
        "¡ESCUADRÓN DE PURGA EN LA BÓVEDA CRIOGÉNICA!",
    ),
    "dc_sim_a2_purge_detail": (
        "ELIMINATE THE ENFORCERS BEFORE EXTRACTING",
        "ELIMINA A LOS EJECUTORES ANTES DE EXTRAER",
    ),
    "dc_sim_a2_purge_sig": ("CRITICAL CARRIER // BREACH ACTIVE", "PORTADORA CRÍTICA // BRECHA ACTIVA"),
    "dc_sim_a2_vault_badge": ("[CRYO VAULT]", "[BÓVEDA CRIO]"),
    "dc_sim_a2_vault_plug": (
        "PLUG THE ROM CARTRIDGE INTO THE SOUTH DECK",
        "CONECTA EL CARTUCHO ROM EN LA CUBIERTA SUR",
    ),
    "dc_sim_a2_vault_take": (
        "PULL THE ROM CARTRIDGE FROM THE CENTER PEDESTAL",
        "EXTRAE EL CARTUCHO ROM DEL PEDESTAL CENTRAL",
    ),
    "dc_sim_a2_turret_badge": ("[TURRET OFF]", "[TORRETA OFF]"),
    "dc_sim_a2_hall_fight": (
        "NEUTRALIZE THE GENEVA PATROL IN THE GALLERY",
        "ABATE A LA PATRULLA DE GINEBRA EN LA GALERÍA",
    ),
    "dc_sim_a2_hall_enter": (
        "CROSS THE AIRLOCK INTO THE LOWER GALLERY",
        "CRUZA LA ESCLUSA HACIA LA GALERÍA INFERIOR",
    ),
    "dc_sim_a2_cam_sweep": (
        "SWEEP CAM-01/CAM-02 & SHUT DOWN KUANG-0 TURRET",
        "BARRE CAM-01/CAM-02 Y APAGA TORRETA KUANG-0",
    ),
    "dc_sim_a3_hatch_badge": ("[HATCH OPEN]", "[ESCOTILLA ON]"),
    "dc_sim_a3_orbit_badge": ("[ORBIT 1984]", "[ÓRBITA 1984]"),
    "dc_sim_a3_orbit_sig": ("PRESSURIZED COAX // NO WI-FI", "COAXIAL PRESURIZADO // SIN WI-FI"),
    "dc_sim_a3_duel_badge": ("[STEEL DUEL]", "[DUELO ACERO]"),
    "dc_sim_a3_duel_detail": (
        "DEFEAT KURO AND THE SENTINEL TO UNLOCK THE SEAL",
        "DERROTA A KURO Y AL CENTINELA PARA ABRIR EL SELLO",
    ),
    "dc_sim_a3_duel_sig": ("RED CARRIER // HOUSE VANE-KURODA", "PORTADORA ROJA // CASA VANE-KURODA"),
    "dc_sim_a3_t2_badge": ("[TWIST #2 OK]", "[GIRO #2 OK]"),
    "dc_sim_a3_t2_detail": (
        "MEET SABLE AT THE WEST EXECUTIVE ELEVATOR",
        "REÚNETE CON SABLE EN EL ASCENSOR EJECUTIVO OESTE",
    ),
    "dc_sim_a3_t2_sig": ("1984 ROOT WEDGE SECURED", "CUÑA RAÍZ 1984 ASEGURADA"),
    "dc_sim_a3_villa_badge": ("[IVORY VILLA]", "[VILLA MARFIL]"),
    "dc_sim_a3_villa_status": (
        "SABLE OVERWATCH // EXECUTIVE ELEVATOR",
        "COBERTURA SABLE // ASCENSOR EJECUTIVO",
    ),
    "dc_sim_a3_villa_elena": (
        "CONFRONT THIRD ELENA IN THE PANORAMIC LOUNGE",
        "CONFRONTA A TERCERA ELENA EN EL SALÓN PANORÁMICO",
    ),
    "dc_sim_a3_villa_sig": ("COAXIAL LINK // NO WI-FI", "ENLACE COAXIAL // SIN WI-FI"),
    "dc_sim_a4_ice1_badge": ("[ICE 1/3]", "[HIELO 1/3]"),
    "dc_sim_a4_ice1_detail": (
        "INJECT PRE-SPLIT WEDGE AT SOUTH PYLON",
        "INYECTAR CUÑA PRE-ESCISIÓN EN PILÓN SUR",
    ),
    "dc_sim_a4_portal_badge": ("[GATE OPEN]", "[UMBRAL OK]"),
    "dc_sim_a4_portal_detail": (
        "STEP THROUGH THE WHITE PORTAL TO THE SHORE",
        "CRUZA EL PORTAL BLANCO HACIA LA ORILLA",
    ),
    "dc_sim_a4_ice3_badge": ("[ICE 3/3]", "[HIELO 3/3]"),
    "dc_sim_a4_ice3_detail": (
        "OVERLOAD RIME'S FINAL FIREWALL PYLON",
        "SOBRECARGAR PILÓN FINAL DE ESCARCHA",
    ),
    "dc_sim_a4_turrets_badge": ("[TURRETS]", "[TORRETAS]"),
    "dc_sim_a4_turrets_detail": (
        "DESTROY TURRETS OR CUT LEFT COAXIAL BOX",
        "DERRIBAR TORRETAS O CAJA COAXIAL IZQUIERDA",
    ),
    "dc_sim_a4_ice2_badge": ("[ICE 2/3]", "[HIELO 2/3]"),
    "dc_sim_a4_ice2_detail": (
        "TRIGGER SECOND VIADUCT PYLON",
        "ACTIVAR SEGUNDO PILÓN DEL VIADUCTO",
    ),
    "dc_sim_a4_sig": ("WARD ROM + 1984 WEDGE // -480 M", "ROM WARD + CUÑA 1984 // -480 M"),
    "dc_area_loc_1": ("GREY DOCK — PAYPHONE ALLEY", "DÁRSENA GRIS — CALLEJÓN DE CABINAS"),
    "dc_area_loc_2": ("THE GRID — BUFFER NODE", "LA REJILLA — NODO DE PRUEBA"),
    "dc_area_loc_3": ("THE BROKEN BEACON", "EL FARO ROTO"),
    "dc_area_loc_4": ("GREY DOCK — FREIGHT YARD", "DÁRSENA GRIS — PATIO DE CARGA"),
    "dc_area_loc_5": ("DR. KOGA'S NERVE CLINIC", "CLÍNICA NERVIOSA DEL DR. KOGA"),
    "dc_area_loc_6": ("BACKROOM — COLONEL MERCER", "SALA PRIVADA — CORONEL MERCER"),
    "dc_area_loc_7": ("SENSORA PYRAMID: CONTROL ROOM", "PIRÁMIDE SENSORA: SALA TÉCNICA"),
    "dc_area_loc_8": ("SENSORA PYRAMID: SECURITY HALL", "PIRÁMIDE SENSORA: GALERÍA DE SEGURIDAD"),
    "dc_area_loc_9": ("SENSORA PYRAMID: CRYO VAULT", "PIRÁMIDE SENSORA: BÓVEDA CRIOGÉNICA"),
    "dc_area_loc_10": ("SOLSTICE ORBITAL SPIRE", "AGUJA ORBITAL SOLSTICIO"),
    "dc_area_loc_11": ("IVORY VILLA", "VILLA MARFIL"),
    "dc_area_loc_12": ("THE DEEP GRID", "LA REJILLA PROFUNDA"),
    "dc_area_loc_13": ("THE ASH SHORE", "LA ORILLA DE CENIZA"),
    # --- Transiciones BD / Empalme de Cinta Analógica 1986-X ---
    "dc_bd_header": (
        "1986-X ARCHIVE // ANALOG BD-SIMSTIM LINK",
        "ARCHIVO 1986-X // ENLACE BD-SIMSTIM ANALÓGICO",
    ),
    "dc_bd_sub_sync": (
        "NEURAL TAPE SPLICE · ZERO WIRELESS CARRIER · CALIBRATING OPTIC BUS",
        "EMPALME DE CINTA NEURONAL · CERO PORTADORA INALÁMBRICA · CALIBRANDO BUS ÓPTICO",
    ),
    "dc_bd_footer_left": (
        "CHANNEL: HARDWIRE COAX 14.2 MHz  ·  SYNCING RECORDED MEMORY",
        "CANAL: COAXIAL CABLEADO 14,2 MHz  ·  SINCRONIZANDO MEMORIA GRABADA",
    ),
    "dc_bd_footer_right": (
        "1986-X ARCHIVE  ·  [F / X] SKIP LINK",
        "ARCHIVO 1986-X  ·  [F / X] SALTAR ENLACE",
    ),
    "dc_speaker_archive": ("1986-X Archive", "Archivo 1986-X"),
    "dc_bd_title_p0_greydock": (
        "TRACK 00 // GREY DOCK (OCTOBER 1984)",
        "PISTA 00 // DÁRSENA GRIS (OCTUBRE 1984)",
    ),
    "dc_bd_narr_p0_greydock": (
        "Analog link engaged. Reel 1986-X, Track Zero. You wake inside Vance Kovacs' skin in October 1984. Barely a year ago you lived jacked into the Grid—a boundless digital universe of data and speed alongside Clara—until a mycotoxin burned out your pathways to the Net, erased your final night, and dumped you broke in Grey Dock.",
        "Enlace analógico activo. Bobina 1986-X, Pista Cero. Despiertas dentro de la piel de Vance Kovacs en octubre de 1984. Hace apenas un año vivías conectado a La Rejilla —un universo digital de datos y velocidad sin límites junto a Clara— hasta que una micotoxina te quemó las vías hacia la Red, borró tu última noche y te arrojó arruinado a Dársena Gris.",
    ),
    "dc_bd_title_a1_greydock": (
        "TRACK 01 // GREY DOCK COPPER LINE (1984)",
        "PISTA 01 // LÍNEA DE COBRE DE DÁRSENA GRIS (1984)",
    ),
    "dc_bd_narr_a1_greydock": (
        "Magnetic reel rolling: Track One online. You slip back into Vance Kovacs' weary skin beneath Grey Dock's rain. Having passed the Ice Node test, your mysterious patron has already booked Dr. Koga's underground table to rebuild your synapses... but demands closing the terms face to face before knocking you out.",
        "Bobina magnética en marcha: Pista Uno en línea. Regresas al pellejo cansado de Vance Kovacs bajo la lluvia de Dársena Gris. Tras superar la prueba del Nodo de Hielo, el misterioso cliente ha reservado ya la mesa clandestina del doctor Koga para reconstruir tus sinapsis... pero exige cerrar los términos frente a frente antes de anestesiarte.",
    ),
    "dc_bd_title_grid_zero": (
        "SECTOR ZERO // MONOCHROME LATTICE",
        "SECTOR CERO // RETÍCULA MONOCROMA",
    ),
    "dc_bd_narr_grid_zero": (
        "Kuang-0 pulse locked. For the first time since the poisoning, Vance Kovacs drops the weight of flesh and steps back onto the Grid: a monochrome horizon of pure geometry suspended outside time and free of all noise.",
        "Pulso Kuang-0 fijado. Por primera vez desde el envenenamiento, Vance Kovacs abandona el peso de la carne y vuelve a pisar La Rejilla: un horizonte monocromo de líneas puras suspendido fuera del tiempo y lejos de todo ruido.",
    ),
    "dc_bd_title_bar": (
        "SPLICE 01 // THE BROKEN BEACON",
        "EMPALME 01 // BAR EL FARO ROTO",
    ),
    "dc_bd_narr_bar": (
        "Tape splice zero-one. You step inside The Broken Beacon out of the alley downpour. Synthetic tobacco haze and scarred timber shield the dock's only neutral ground where runners close deals off camera.",
        "Empalme cero-uno. Cruzas el umbral de El Faro Roto dejando atrás el aguacero del callejón. Aquí el humo de tabaco sintético y los viejos tableros de madera protegen la única zona neutral del muelle donde nadie graba conversaciones.",
    ),
    "dc_bd_title_alley": (
        "SPLICE 02 // FREIGHT SERVICE YARD",
        "EMPALME 02 // PATIO DE CARGA TRASERO",
    ),
    "dc_bd_narr_alley": (
        "Tape splice zero-two. Stepping through the rear door into the rain-slicked freight yard. Goro and the old syndicate gunmen who poisoned you are waiting—knowing if Dr. Koga restores your nerves tonight, you'll remember who ordered your fall.",
        "Empalme cero-dos. Sales por la puerta trasera hacia el patio de mercancías bajo la lluvia. Allí aguardan Goro y los sicarios del viejo sindicato que te envenenó: saben que si el doctor Koga te devuelve los nervios esta noche, recordarás quién firmó tu caída.",
    ),
    "dc_bd_title_clinic": (
        "SPLICE 03 // DR. KOGA'S NERVE CLINIC",
        "EMPALME 03 // CLÍNICA NERVIOSA DEL DR. KOGA",
    ),
    "dc_bd_narr_clinic": (
        "Tape splice zero-three. Descending beneath the dock concrete into Dr. Koga's frozen basement. No wireless diagnostics or smart scalpels down here: just liquid nitrogen, pure graphene plates, and your last shot at walking the digital world again.",
        "Empalme cero-tres. Desciendes bajo el hormigón del muelle hacia el sótano helado del doctor Koga. Aquí no existen los diagnósticos por red ni los bisturíes conectados: solo nitrógeno líquido, placas de grafeno puro y la última oportunidad de volver a caminar por el mundo digital.",
    ),
    "dc_bd_title_mercer": (
        "SPLICE 04 // COLONEL MERCER'S BACKROOM",
        "EMPALME 04 // SALA PRIVADA DEL CORONEL MERCER",
    ),
    "dc_bd_narr_mercer": (
        "Tape splice zero-four. Behind the operating bay waits a windowless concrete chamber cut off from every signal. Colonel Mercer stands inside: the officer who bought your new nerves... though his real target inside the Sensora Pyramid will make you question why.",
        "Empalme cero-cuatro. Tras el quirófano aguarda una estancia ciega sin ventanas ni cobertura. Dentro espera el Coronel Mercer: el oficial que acaba de financiar tus nervios nuevos... pero cuyo auténtico objetivo dentro de la Pirámide Sensora pondrá en duda por qué quiso devolverte a La Rejilla.",
    ),
    "dc_bd_title_sensora_ctrl": (
        "TRACK 02 // SENSORA PYRAMID CONTROL ROOM",
        "PISTA 02 // PIRÁMIDE SENSORA: SALA TÉCNICA",
    ),
    "dc_bd_narr_sensora_ctrl": (
        "Analog link locked: Track Two of 1986-X. On nerves freshly grafted by Dr. Koga, Vance Kovacs and Sable drop through forgotten service shafts beneath the Sensora Pyramid. Zero radio waves pierce its copper skin... and Geneva Division patrols below are armed to drop any intruder on sight.",
        "Enlace analógico fijado: Pista Dos de 1986-X. Con las sinapsis recién reparadas por el doctor Koga, Vance Kovacs y Sable descienden por conductos de servicio olvidados bajo la Pirámide Sensora. Ninguna señal inalámbrica atraviesa sus muros de cobre... y abajo aguarda la División Ginebra dispuesta a disparar contra cualquier intruso.",
    ),
    "dc_bd_title_sensora_hall": (
        "SPLICE 05 // GENEVA SECURITY GALLERY",
        "EMPALME 05 // GALERÍA DE SEGURIDAD GINEBRA",
    ),
    "dc_bd_narr_sensora_hall": (
        "Tape splice zero-five. Cycling the heavy bulkhead down into Geneva Division's armed security gallery.",
        "Empalme cero-cinco. Ciclas la esclusa pesada y desciendes al subnivel de seguridad frente a las patrullas armadas de Ginebra.",
    ),
    "dc_bd_title_sensora_vault": (
        "SPLICE 06 // SENSORA CRYOGENIC VAULT",
        "EMPALME 06 // BÓVEDA CRIOGÉNICA DE SENSORA",
    ),
    "dc_bd_narr_sensora_vault": (
        "Tape splice zero-six. Columns of white vapor curl around the cryo-cradle holding the digitized mind of Elias 'Hex' Ward—the mentor who taught Zero how to conquer the Grid, reduced to read-only silicon.",
        "Empalme cero-seis. Columnas de vapor blanco envuelven la bóveda donde descansa la mente digitalizada de Elias «Hex» Ward: el mentor que enseñó a Cero a conquistar La Rejilla, reducido hoy a un casete de silicio de solo lectura.",
    ),
    "dc_bd_title_orbital": (
        "TRACK 03 // SOLSTICE ORBITAL SPIRE",
        "PISTA 03 // AGUJA ORBITAL SOLSTICIO",
    ),
    "dc_bd_narr_orbital": (
        "Analog relay locked: Track Three of 1986-X. The covert trust lifts Vance and Sable 200 kilometers above the Pacific to Solstice Spire. Behind the orbital glass waits Colonel Mercer... yet something inside his own skull is starting to crack.",
        "Relé analógico fijado: Pista Tres de 1986-X. El fideicomiso clandestino sube a Vance y a Sable hasta 200 kilómetros sobre el Pacífico: la Aguja Solsticio. Tras el mirador espacial espera el Coronel Mercer... pero algo en su propia cabeza empieza a fallar.",
    ),
    "dc_bd_title_villa": (
        "SPLICE 07 // IVORY VILLA PENTHOUSE",
        "EMPALME 07 // ÁTICO DE VILLA MARFIL",
    ),
    "dc_bd_narr_villa": (
        "Tape splice zero-seven. You cross the pressurized seal out of orbital steel into Ivory Villa's aristocratic hush: carved timber, cold gold leaf, and synthetic rain.",
        "Empalme cero-siete. Cruzas la esclusa presurizada desde el acero espacial hasta el silencio aristocrático de Villa Marfil: madera tallada, oro frío y lluvia artificial tras ventanales imposibles.",
    ),
    "dc_bd_title_deep_grid": (
        "TRACK 04 // THE DEEP GRID (1984 CORE)",
        "PISTA 04 // LA REJILLA PROFUNDA (NÚCLEO 1984)",
    ),
    "dc_bd_narr_deep_grid": (
        "Final analog breach: Track Four of 1986-X. Riding Koga's rebuilt nerves and your own pre-split master wedge, you plunge 480 meters beneath dead Night City servers into the Deep Grid's 1984 core. Three Black Ice pylons bar the causeway toward Clara.",
        "Brecha analógica final: Pista Cuatro de 1986-X. Gracias a los nervios reconstruidos por Koga y a tu vieja cuña maestra, desciendes 480 metros bajo Night City hasta el núcleo primitivo de La Rejilla Profunda. Allí Escarcha ha alzado tres muros de Hielo Negro para custodiar la frontera hacia Clara.",
    ),
    "dc_bd_title_ash_shore": (
        "FINAL SPLICE // THE ASH SHORE",
        "EMPALME FINAL // LA ORILLA DE CENIZA",
    ),
    "dc_bd_narr_ash_shore": (
        "Final splice beyond the Frontier Wall. Copper wires, steel towers, and Deep Grid darkness dissolve. Damp sand and grey surf whisper beneath mist under your boots... and beside the amber beacon waits Clara.",
        "Empalme final más allá del Muro Fronterizo. Desaparecen los cables, el acero y la oscuridad de La Rejilla Profunda. Bajo tus botas suenan arena húmeda y olas grises envueltas en niebla... y junto al faro ámbar aguarda Clara.",
    ),
    "dc_bd_title_return_kabuki": (
        "DISENGAGING REEL // KABUKI, NIGHT CITY (2077)",
        "DESACOPLANDO CINTA // KABUKI, NIGHT CITY (2077)",
    ),
    "dc_bd_narr_return_kabuki": (
        "Disengaging the 1986-X magnetic reel. Analog static folds back along copper conduits as you return beneath Kabuki's rain in 2077.",
        "Desacoplando la bobina magnética 1986-X. La estática analógica se repliega sobre los cables de cobre y regresas bajo la lluvia del viaducto de Kabuki en el año 2077.",
    ),
}

for _doc_id in ("01", "02", "03", "04", "06", "07", "08", "11", "12", "13", "14", "15", "16", "17", "18", "19", "20", "21", "22"):
    _en_t, _es_t = LOC_STRINGS[f"dc_doc_{_doc_id}_title"]
    _en_m, _es_m = LOC_STRINGS[f"dc_doc_{_doc_id}_meta"]
    _en_1, _es_1 = LOC_STRINGS[f"dc_doc_{_doc_id}_p1"]
    _en_2, _es_2 = LOC_STRINGS[f"dc_doc_{_doc_id}_p2"]
    LOC_STRINGS[f"dc_shard_doc_{_doc_id}_name"] = (_en_t, _es_t)
    LOC_STRINGS[f"dc_shard_doc_{_doc_id}_text"] = (
        f"{_en_m}\n\n{_en_1}\n\n{_en_2}",
        f"{_es_m}\n\n{_es_1}\n\n{_es_2}",
    )


class HandleCounter:
    def __init__(self, start: int = 0) -> None:
        self._val = start

    def next(self) -> str:
        s = str(self._val)
        self._val += 1
        return s


def _loc_val(key: str) -> dict[str, str]:
    return {"unk1": "0", "value": key}


def _tdb_uint0() -> dict[str, str]:
    return {"$type": "TweakDBID", "$storage": "uint64", "$value": "0"}


def _tdb_str(val: str) -> dict[str, str]:
    return {"$type": "TweakDBID", "$storage": "string", "$value": val}


def _noderef0() -> dict[str, str]:
    return {"$type": "NodeRef", "$storage": "uint64", "$value": "0"}


def _cname_str(val: str) -> dict[str, str]:
    return {"$type": "CName", "$storage": "string", "$value": val}


def build_journal_json() -> dict[str, Any]:
    hc = HandleCounter()
    root_handle = hc.next()
    quests_h = hc.next()
    side_quest_h = hc.next()

    def make_node(type_name: str, **kwargs: Any) -> dict[str, Any]:
        h = hc.next()
        obj: dict[str, Any] = {"$type": type_name}
        obj.update(kwargs)
        return {"HandleId": h, "Data": obj}

    def make_quest_mappin_node(pin_id: str, caption_key: str, x: float, y: float, z: float) -> dict[str, Any]:
        ANCHOR_NODEREF = "#q101_mp_to_elev_helper1"
        ANCHOR_X = -1402.38293
        ANCHOR_Y = 1289.48730
        ANCHOR_Z = 119.97745
        return make_node(
            "gameJournalQuestMapPin",
            enableGPS=1,
            entries=[],
            id=pin_id,
            journalEntryOverrideDataList=[],
            mappinData={
                "$type": "gamemappinsMappinData",
                "active": 1,
                "debugCaption": "",
                "localizedCaption": _loc_val(caption_key),
                "mappinType": _tdb_str("Mappins.QuestStaticMappinDefinition"),
                "scriptData": None,
                "variant": "ExclamationMarkVariant",
                "visibleThroughWalls": 1,
            },
            offset={
                "$type": "Vector3",
                "X": round(x - ANCHOR_X, 3),
                "Y": round(y - ANCHOR_Y, 3),
                "Z": round(z - ANCHOR_Z, 3),
            },
            reference={
                "$type": "gameEntityReference",
                "dynamicEntityUniqueName": _cname_str("None"),
                "names": [],
                "reference": {
                    "$type": "NodeRef",
                    "$storage": "string",
                    "$value": ANCHOR_NODEREF,
                },
                "sceneActorContextName": _cname_str("None"),
                "slotName": _cname_str("None"),
                "type": "EntityRef",
            },
            slotName=_cname_str("None"),
            uiAnimation=_tdb_uint0(),
        )

    objectives_spec: list[tuple[str, str, str, str, str, list[tuple[str, str, float, float, float]]]] = [
        (
            "01_p0_kabuki_bridge",
            "dc_obj_p0_01",
            "desc_p0_01",
            "dc_desc_p0_01",
            "Districts.Kabuki",
            [("mp_p0_kabuki", "dc_mappin_p0_kabuki", -1148.55, 1659.40, 24.25)],
        ),
        (
            "02_p0_grey_dock_phone",
            "dc_obj_p0_02",
            "desc_p0_02",
            "dc_desc_p0_02",
            "Districts.Kabuki",
            [],
        ),
        (
            "03_p0_ataud44_crt",
            "dc_obj_p0_03",
            "desc_p0_03",
            "dc_desc_p0_03",
            "Districts.Kabuki",
            [],
        ),
        (
            "04_p0_hardwire_jack",
            "dc_obj_p0_04",
            "desc_p0_04",
            "dc_desc_p0_04",
            "Districts.Kabuki",
            [],
        ),
        (
            "05_p0_grid_calibrate",
            "dc_obj_p0_05",
            "desc_p0_05",
            "dc_desc_p0_05",
            "Districts.Kabuki",
            [],
        ),
        (
            "06_p0_return_kabuki",
            "dc_obj_p0_06",
            "desc_p0_06",
            "dc_desc_p0_06",
            "Districts.Kabuki",
            [],
        ),
    ]

    def build_quest_node(
        quest_id: str,
        phase_id: str,
        title_key: str,
        done_desc_id: str,
        done_desc_key: str,
        specs: list[tuple[str, str, str, str, str, list[tuple[str, str, float, float, float]]]],
    ) -> dict[str, Any]:
        qh = hc.next()
        ph = hc.next()
        p_entries: list[dict[str, Any]] = []
        for oid, okey, did, dkey, obj_district, mappin_specs in specs:
            oh = hc.next()
            o_children: list[dict[str, Any]] = [
                make_node(
                    "gameJournalQuestDescription",
                    description=_loc_val(dkey),
                    id=did,
                    journalEntryOverrideDataList=[],
                )
            ]
            for mappin_spec in mappin_specs:
                o_children.append(make_quest_mappin_node(*mappin_spec))
            p_entries.append(
                {
                    "HandleId": oh,
                    "Data": {
                        "$type": "gameJournalQuestObjective",
                        "counter": 0,
                        "description": _loc_val(okey),
                        "districtID": obj_district,
                        "entries": o_children,
                        "id": oid,
                        "itemID": _tdb_uint0(),
                        "journalEntryOverrideDataList": [],
                        "locationPrefabRef": _noderef0(),
                        "optional": 0,
                    },
                }
            )
        p_entries.append(
            make_node(
                "gameJournalQuestDescription",
                description=_loc_val(done_desc_key),
                id=done_desc_id,
                journalEntryOverrideDataList=[],
            )
        )
        return {
            "HandleId": qh,
            "Data": {
                "$type": "gameJournalQuest",
                "districtID": "Districts.Kabuki",
                "id": quest_id,
                "journalEntryOverrideDataList": [],
                "recommendedLevelID": _tdb_str("DeviceContentAssignment.q001"),
                "title": _loc_val(title_key),
                "type": "SideQuest",
                "entries": [
                    {
                        "HandleId": ph,
                        "Data": {
                            "$type": "gameJournalQuestPhase",
                            "id": phase_id,
                            "journalEntryOverrideDataList": [],
                            "locationPrefabRef": _noderef0(),
                            "entries": p_entries,
                        },
                    }
                ],
            },
        }

    quest_p0 = build_quest_node(
        "dead_channel_p0_quest",
        "phase_p0",
        "dc_quest_p0_title",
        "desc_p0_done",
        "dc_desc_p0_done",
        objectives_spec,
    )

    act1_specs: list[tuple[str, str, str, str, str, list[tuple[str, str, float, float, float]]]] = [
        (
            "01_a1_kabuki_return",
            "dc_obj_a1_01",
            "desc_a1_01",
            "dc_desc_a1_01",
            "Districts.Kabuki",
            [("mp_a1_kabuki", "dc_mappin_a1_kabuki", -1148.55, 1659.40, 24.25)],
        ),
        (
            "02_a1_payphone_chain",
            "dc_obj_a1_02",
            "desc_a1_02",
            "dc_desc_a1_02",
            "Districts.Kabuki",
            [],
        ),
        (
            "03_a1_broken_beacon",
            "dc_obj_a1_03",
            "desc_a1_03",
            "dc_desc_a1_03",
            "Districts.Kabuki",
            [],
        ),
        (
            "04_a1_meet_sable",
            "dc_obj_a1_04",
            "desc_a1_04",
            "dc_desc_a1_04",
            "Districts.Kabuki",
            [],
        ),
        (
            "05_a1_back_alley",
            "dc_obj_a1_05",
            "desc_a1_05",
            "dc_desc_a1_05",
            "Districts.Kabuki",
            [],
        ),
        (
            "06_a1_nerve_clinic",
            "dc_obj_a1_06",
            "desc_a1_06",
            "dc_desc_a1_06",
            "Districts.Kabuki",
            [],
        ),
        (
            "07_a1_mercer_contract",
            "dc_obj_a1_07",
            "desc_a1_07",
            "dc_desc_a1_07",
            "Districts.Kabuki",
            [],
        ),
        (
            "08_a1_electrode_and_return",
            "dc_obj_a1_08",
            "desc_a1_08",
            "dc_desc_a1_08",
            "Districts.Kabuki",
            [],
        ),
    ]
    quest_act1 = build_quest_node(
        "dead_channel_act1_quest",
        "phase_act1",
        "dc_quest_a1_title",
        "desc_a1_done",
        "dc_desc_a1_done",
        act1_specs,
    )

    act2_specs: list[tuple[str, str, str, str, str, list[tuple[str, str, float, float, float]]]] = [
        (
            "01_a2_kabuki_sensora",
            "dc_obj_a2_01",
            "desc_a2_01",
            "dc_desc_a2_01",
            "Districts.Kabuki",
            [("mp_a2_kabuki", "dc_mappin_a2_kabuki", -1152.50, 1659.50, 24.25)],
        ),
        (
            "02_a2_control_brief",
            "dc_obj_a2_02",
            "desc_a2_02",
            "dc_desc_a2_02",
            "Districts.Kabuki",
            [],
        ),
        (
            "03_a2_simstim_cctv",
            "dc_obj_a2_03",
            "desc_a2_03",
            "dc_desc_a2_03",
            "Districts.Kabuki",
            [],
        ),
        (
            "04_a2_descend_hall",
            "dc_obj_a2_04",
            "desc_a2_04",
            "dc_desc_a2_04",
            "Districts.Kabuki",
            [],
        ),
        (
            "05_a2_security_patrol",
            "dc_obj_a2_05",
            "desc_a2_05",
            "dc_desc_a2_05",
            "Districts.Kabuki",
            [],
        ),
        (
            "06_a2_hex_rom_wire",
            "dc_obj_a2_06",
            "desc_a2_06",
            "dc_desc_a2_06",
            "Districts.Kabuki",
            [],
        ),
        (
            "07_a2_purge_squad",
            "dc_obj_a2_07",
            "desc_a2_07",
            "dc_desc_a2_07",
            "Districts.Kabuki",
            [],
        ),
        (
            "08_a2_extract_kabuki",
            "dc_obj_a2_08",
            "desc_a2_08",
            "dc_desc_a2_08",
            "Districts.Kabuki",
            [],
        ),
    ]
    quest_act2 = build_quest_node(
        "dead_channel_act2_quest",
        "phase_act2",
        "dc_quest_a2_title",
        "desc_a2_done",
        "dc_desc_a2_done",
        act2_specs,
    )

    act3_specs: list[tuple[str, str, str, str, str, list[tuple[str, str, float, float, float]]]] = [
        (
            "01_a3_kabuki_solstice",
            "dc_obj_a3_01",
            "desc_a3_01",
            "dc_desc_a3_01",
            "Districts.Kabuki",
            [("mp_a3_kabuki", "dc_mappin_a3_kabuki", -1148.55, 1659.40, 24.25)],
        ),
        (
            "02_a3_orbital_mercer",
            "dc_obj_a3_02",
            "desc_a3_02",
            "dc_desc_a3_02",
            "Districts.Kabuki",
            [],
        ),
        (
            "03_a3_orbital_rom_console",
            "dc_obj_a3_03",
            "desc_a3_03",
            "dc_desc_a3_03",
            "Districts.Kabuki",
            [],
        ),
        (
            "04_a3_cross_orbital_hatch",
            "dc_obj_a3_04",
            "desc_a3_04",
            "dc_desc_a3_04",
            "Districts.Kabuki",
            [],
        ),
        (
            "05_a3_confront_elena",
            "dc_obj_a3_05",
            "desc_a3_05",
            "dc_desc_a3_05",
            "Districts.Kabuki",
            [],
        ),
        (
            "06_a3_defeat_kuro",
            "dc_obj_a3_06",
            "desc_a3_06",
            "dc_desc_a3_06",
            "Districts.Kabuki",
            [],
        ),
        (
            "07_a3_ivory_seal_console",
            "dc_obj_a3_07",
            "desc_a3_07",
            "dc_desc_a3_07",
            "Districts.Kabuki",
            [],
        ),
        (
            "08_a3_extract_kabuki",
            "dc_obj_a3_08",
            "desc_a3_08",
            "dc_desc_a3_08",
            "Districts.Kabuki",
            [],
        ),
    ]
    quest_act3 = build_quest_node(
        "dead_channel_act3_quest",
        "phase_act3",
        "dc_quest_a3_title",
        "desc_a3_done",
        "dc_desc_a3_done",
        act3_specs,
    )

    act4_specs: list[tuple[str, str, str, str, str, list[tuple[str, str, float, float, float]]]] = [
        (
            "01_a4_kabuki_deep_grid",
            "dc_obj_a4_01",
            "desc_a4_01",
            "dc_desc_a4_01",
            "Districts.Kabuki",
            [("mp_a4_kabuki", "dc_mappin_a4_kabuki", -1148.55, 1659.40, 24.25)],
        ),
        (
            "02_a4_breach_ice_1",
            "dc_obj_a4_02",
            "desc_a4_02",
            "dc_desc_a4_02",
            "Districts.Kabuki",
            [],
        ),
        (
            "03_a4_neutralize_turrets",
            "dc_obj_a4_03",
            "desc_a4_03",
            "dc_desc_a4_03",
            "Districts.Kabuki",
            [],
        ),
        (
            "04_a4_confront_rime_portal",
            "dc_obj_a4_04",
            "desc_a4_04",
            "dc_desc_a4_04",
            "Districts.Kabuki",
            [],
        ),
        (
            "05_a4_meet_clara",
            "dc_obj_a4_05",
            "desc_a4_05",
            "dc_desc_a4_05",
            "Districts.Kabuki",
            [],
        ),
        (
            "06_a4_confront_mnemos",
            "dc_obj_a4_06",
            "desc_a4_06",
            "dc_desc_a4_06",
            "Districts.Kabuki",
            [],
        ),
        (
            "07_a4_core_switch_choice",
            "dc_obj_a4_07",
            "desc_a4_07",
            "dc_desc_a4_07",
            "Districts.Kabuki",
            [],
        ),
        (
            "08_a4_final_extract",
            "dc_obj_a4_08",
            "desc_a4_08",
            "dc_desc_a4_08",
            "Districts.Kabuki",
            [],
        ),
    ]
    quest_act4 = build_quest_node(
        "dead_channel_act4_quest",
        "phase_act4",
        "dc_quest_a4_title",
        "desc_a4_done",
        "dc_desc_a4_done",
        act4_specs,
    )

    quests_folder = {
        "HandleId": quests_h,
        "Data": {
            "$type": "gameJournalPrimaryFolderEntry",
            "id": "quests",
            "journalEntryOverrideDataList": [],
            "entries": [
                {
                    "HandleId": side_quest_h,
                    "Data": {
                        "$type": "gameJournalFolderEntry",
                        "entries": [quest_p0, quest_act1, quest_act2, quest_act3, quest_act4],
                        "id": "side_quest",
                        "journalEntryOverrideDataList": [],
                    },
                }
            ],
        },
    }

    onscreens_h = hc.next()
    group_h = hc.next()
    shard00 = make_node(
        "gameJournalOnscreen",
        description=_loc_val("dc_shard_p0_text"),
        iconID=_tdb_uint0(),
        id="dc_shard_p0_ataud44",
        journalEntryOverrideDataList=[],
        tag={"$type": "CName", "$storage": "string", "$value": "quests"},
        title=_loc_val("dc_shard_p0_title"),
    )
    shard_a1_koga = make_node(
        "gameJournalOnscreen",
        description=_loc_val("dc_shard_a1_koga_text"),
        iconID=_tdb_uint0(),
        id="dc_shard_a1_koga_report",
        journalEntryOverrideDataList=[],
        tag={"$type": "CName", "$storage": "string", "$value": "quests"},
        title=_loc_val("dc_shard_a1_koga_name"),
    )
    shard_a1_sensora = make_node(
        "gameJournalOnscreen",
        description=_loc_val("dc_shard_a1_sensora_text"),
        iconID=_tdb_uint0(),
        id="dc_shard_a1_sensora_brief",
        journalEntryOverrideDataList=[],
        tag={"$type": "CName", "$storage": "string", "$value": "quests"},
        title=_loc_val("dc_shard_a1_sensora_name"),
    )
    doc_shards = [
        make_node(
            "gameJournalOnscreen",
            description=_loc_val(f"dc_shard_doc_{doc_id}_text"),
            iconID=_tdb_uint0(),
            id=f"dc_shard_doc_{doc_id}",
            journalEntryOverrideDataList=[],
            tag={"$type": "CName", "$storage": "string", "$value": "quests"},
            title=_loc_val(f"dc_shard_doc_{doc_id}_name"),
        )
        for doc_id in ("01", "02", "03", "04", "06", "07", "08", "11", "12", "13", "14", "15", "16", "17", "18", "19", "20", "21", "22")
    ]
    onscreens_folder = {
        "HandleId": onscreens_h,
        "Data": {
            "$type": "gameJournalPrimaryFolderEntry",
            "id": "onscreens",
            "journalEntryOverrideDataList": [],
            "entries": [
                {
                    "HandleId": group_h,
                    "Data": {
                        "$type": "gameJournalOnscreenGroup",
                        "id": "dead_channel_shards",
                        "journalEntryOverrideDataList": [],
                        "entries": [shard00, shard_a1_koga, shard_a1_sensora, *doc_shards],
                    },
                }
            ],
        },
    }

    return {
        "Header": {
            "WolvenKitVersion": "9.1.1",
            "WKitJsonVersion": "0.0.9",
            "GameVersion": 2310,
            "ExportedDateTime": "2026-11-20T12:00:00.0000000Z",
            "DataType": "CR2W",
            "ArchiveFileName": "dead_channel\\journal\\dead_channel.journal",
        },
        "Data": {
            "Version": 195,
            "BuildVersion": 0,
            "RootChunk": {
                "$type": "gameJournalResource",
                "cookingPlatform": "PLATFORM_PC",
                "entry": {
                    "HandleId": root_handle,
                    "Data": {
                        "$type": "gameJournalRootFolderEntry",
                        "descriptor": {
                            "DepotPath": {
                                "$type": "ResourcePath",
                                "$storage": "string",
                                "$value": "base\\journal\\descriptor.journaldesc",
                            },
                            "Flags": "Soft",
                        },
                        "entries": [quests_folder, onscreens_folder],
                    },
                },
            },
        },
    }


def build_localization_json(lang: str) -> dict[str, Any]:
    idx = 0 if lang == "en-us" else 1
    entries = [
        {
            "$type": "localizationPersistenceOnScreenEntry",
            "femaleVariant": pair[idx],
            "maleVariant": "",
            "primaryKey": "0",
            "secondaryKey": key,
        }
        for key, pair in LOC_STRINGS.items()
    ]
    return {
        "Header": {
            "WolvenKitVersion": "9.1.1",
            "WKitJsonVersion": "0.0.9",
            "GameVersion": 2310,
            "ExportedDateTime": "2026-11-20T12:00:00.0000000Z",
            "DataType": "CR2W",
            "ArchiveFileName": f"dead_channel\\localization\\{lang}.json",
        },
        "Data": {
            "Version": 195,
            "BuildVersion": 0,
            "RootChunk": {
                "$type": "JsonResource",
                "cookingPlatform": "PLATFORM_PC",
                "root": {
                    "HandleId": "0",
                    "Data": {
                        "$type": "localizationPersistenceOnScreenEntries",
                        "entries": entries,
                    },
                },
            },
        },
    }


def main() -> None:
    journal_path = WK_ARCHIVE / "journal" / "dead_channel.journal.json"
    en_path = WK_ARCHIVE / "localization" / "en-us.json.json"
    es_path = WK_ARCHIVE / "localization" / "es-es.json.json"

    journal_path.parent.mkdir(parents=True, exist_ok=True)
    en_path.parent.mkdir(parents=True, exist_ok=True)

    journal_path.write_text(json.dumps(build_journal_json(), indent=2, ensure_ascii=False), encoding="utf-8")
    en_path.write_text(json.dumps(build_localization_json("en-us"), indent=2, ensure_ascii=False), encoding="utf-8")
    es_path.write_text(json.dumps(build_localization_json("es-es"), indent=2, ensure_ascii=False), encoding="utf-8")

    print(f"[OK] Journal -> {journal_path}")
    print(f"[OK] EN Loc  -> {en_path} ({len(LOC_STRINGS)} keys)")
    print(f"[OK] ES Loc  -> {es_path} ({len(LOC_STRINGS)} keys)")


if __name__ == "__main__":
    main()
