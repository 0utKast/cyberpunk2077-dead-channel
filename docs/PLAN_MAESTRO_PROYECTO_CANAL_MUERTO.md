# Plan Maestro de Diseño y Arquitectura — Proyecto «Canal Muerto» (`dead_channel`)

> **Concepto central:** Expansión narrativa independiente de ciberpunk analógico-cableado en 4 actos aislados de Night City, **inspirada libremente en *Neuromante* (1984) de William Gibson y en la ciencia ficción fundacional de los años 80**, construida sobre `REDengine 4` con giros argumentales propios, estructura RPG multi-final y mecánicas reales de mundo **sin teléfonos móviles ni redes inalámbricas**.
>
> *Nota editorial:* Tanto el título provisional (**«Canal Muerto»** en español / **«Dead Channel»** en inglés) como los nombres propios de personajes, facciones, corporaciones y enclaves recogidos en este documento son **propuestas de trabajo abiertas y editables**.

---

## 1. Visión, Alcance y Marco de Propiedad Intelectual (`Open Modding Policy`)

### 1.1 Declaración de Homenaje Legítimo
> *«Expansión narrativa independiente de ciberpunk analógico-cableado, inspirada libremente en Neuromante (1984) de William Gibson y en la ciencia ficción fundacional de los años 80.»*

A diferencia de Night City en 2077 —luminosa, hiperconectada, inalámbrica y saturada de holollamadas en la retina—, el universo de **Canal Muerto** recrea una atmósfera oscura, lluviosa, táctil y analógica-industrial (*cassette futurism*): monitores CRT de fósforo verde/ámbar, cintas magnéticas, cables físicos de electrodos (*dermatrodes*), cartuchos ROM de silicio y cabinas telefónicas de monedas sonando en la niebla.

El peso de la experiencia recae en **la narrativa, la infiltración cableada, la tensión psicológica y las decisiones RPG**, evitando deliberadamente tiroteos masivos contra docenas de enemigos (lo cual protege tanto el tono *noir* de la obra como los límites reales de `.navmesh` de `REDengine 4`).

### 1.2 Las 4 Garantías Obligatorias del Repositorio ([`AGENTS.md`](../AGENTS.md))
1. **100 % Propiedad Intelectual Original:**
   - No se utilizará *«Neuromancer»* ni *«Neuromante»* en el título principal, logotipo o archivos internos del mod.
   - Cero nombres propios, marcas comerciales, corporaciones, enclaves ni citas textuales literales de la novela original o sus adaptaciones audiovisuales.
   - Trama reestructurada con **3 giros argumentales propios** y **3 finales jugables RPG** inexistentes en una obra lineal.
2. **100 % Compatible con el Juego Base (`Cyberpunk 2077 2.x`):**
   - Cero dependencia de la expansión *Phantom Liberty* (`archive\pc\ep1`).
   - El punto de acceso inicial se sitúa dentro de **Watson (Kabuki)** para funcionar de forma orgánica desde el **Acto 1** respetando el bloqueo policial (`watson_prolog_lock`) y las guardas obligatorias de Nueva Partida (`SceneTier == 1` y llegada confirmada mediante `q001_01_victor` o `q101_resurrection`), documentadas en [`CUADERNO_INGENIERIA_CP2077.md`](CUADERNO_INGENIERIA_CP2077.md) y [`dispositivos-entidades-y-combate-cp2077.md`](../.agents/rules/dispositivos-entidades-y-combate-cp2077.md).
3. **Cero Dependencias de Activos Cerrados:**
   - Todos los escenarios se ensamblan exclusivamente con activos del juego base (`Cyberpunk 2077`) más mallas y texturas propias o abiertas integradas dentro de `DeadChannel.archive`.
   - Se utilizan únicamente los *core frameworks* de código abierto estándar (`RED4ext`, `ArchiveXL`, `TweakXL`, `redscript`, `Cyber Engine Tweaks`, `Codeware` y `Audioware`), declarados como requisitos externos y **nunca** empaquetados (ni sus `.dll` ni `.exe`) dentro del `.zip` distribuible.
4. **Publicación bajo Permisos Abiertos (*Open Permissions*) y Paquete Bilingüe Único:**
   - Todo el proyecto se publicará bajo licencia abierta para libre modificación, traducción y redistribución con reconocimiento de autoría.
   - Un único paquete distribuible dará soporte nativo automático a español (`es-es`) e inglés (`en-us`).

---

## 2. La Ley Tecnológica del Mundo: «1984 Analógico-Cableado — Cero Móviles, Cero Inalámbrico»

La regla de oro que hace sentir al jugador que ha salido del Night City de 2077 desde el primer segundo consiste en **apagar las comodidades inalámbricas del motor y reemplazarlas por hardware cableado tangible**.

### 2.1 Comparativa de Sistemas: 2077 vs. Canal Muerto

| Sistema en *Cyberpunk 2077* (Inalámbrico) | Equivalente en *Canal Muerto* (Cableado 1984) | Mecanismo Técnico en `REDengine 4` |
| :--- | :--- | :--- |
| **Holoteléfono en retina (`[T]`) y SMS instantáneos** | **Ausencia absoluta de móviles:** nadie puede llamar al cerebro del protagonista. En exteriores lluviosos, la IA secuestra líneas fijas haciendo sonar cabinas públicas al paso; en interiores se comunica por monitores CRT o impresoras térmicas de papel. | Bloqueo contextual en `DeadChannelWorldLock.reds` del menú telefónico `[T]`, notificaciones SMS de Night City y avisos NCPD mientras el jugador permanezca dentro del espacio del DLC. |
| **Hackeo rápido inalámbrico a distancia (`[TAB]`)** | **Cero Wi-Fi / Cero *Quickhacks* por aire:** mirar una cámara o torreta a 25 metros no sirve de nada. Toda intrusión exige acercarse a una toma física de pared, colocar los electrodos y enchufar la consola portátil. | Suspensión del menú de *Quickhacks* por escáner durante la estancia en el DLC; las acciones electrónicas se canalizan mediante nodos físicos cableados (`HardwireDeckSystem.reds`). |
| **Programas y acompañantes en la nube** | **Cartuchos ROM físicos de silicio:** los rompehielos militares y el constructo grabado del mentor fallecido son casetes físicos en el inventario. El mentor solo cobra voz cuando enchufas la consola con su cartucho insertado. | Registro como ítems físicos en `TweakXL` + validación de sesión cableada activa (`IsConsoleHardwired() && HasRomCartridgeInserted()`) antes de habilitar líneas de diálogo del constructo. |
| **Videollamadas holográficas modernas** | **Enlace sensorial *SimStim* por conmutador analógico:** durante infiltraciones conjuntas no chateas con tu socia; accionas un interruptor físico para sintonizar su canal óptico/auditivo y coordinar cierres de seguridad desde tu terminal. | Reutilización del contenedor `440×440` (`HudPhoneAvatarController.m_HolocallHolder` / `FrameMask`) y de las cámaras encadenadas verificadas en [`CUADERNO_INGENIERIA_CP2077.md`](CUADERNO_INGENIERIA_CP2077.md#L121-L138), estilizado con barrido entrelazado CRT monocromo y chasquido de relé. |
| **Supervivencia de superhéroe cromado** | **Operador nervioso frágil:** el protagonista tiene las vías de proyección quemadas y rechaza el cromo militar pesado; la tensión nace de abrir puertas, evitar barridos, engañar sensores y resolver puzles técnicos. | Escalado controlado de combate (`Damage` letal en encuentros puntuales, énfasis en sigilo, temporizadores de alarma y control remoto de torretas/cámaras desde sala segura). |

### 2.2 Las 5 Mecánicas Nucleares del Mundo Cableado

1. **Suspensión de la Capa Inalámbrica (`DeadChannelWorldLock.reds`):**
   - Al cruzar al DLC se activa un *fact* maestro (`dc_in_world = 1`). Mientras esté activo:
     - Se interceptan las acciones de apertura del teléfono (`PhoneDialer`, `OpenPhone`), recepción de SMS de Night City (`PhoneSystem`) y activación remota del escáner de *Quickhacks*.
     - Se guarda el inventario y estado de misión de Night City de forma no destructiva (equivalente al puente temporal de *Mnemosyne*), asignando el equipo analógico del personaje (*Consola de Cubierta*, tarjetas magnéticas, cartuchos ROM y arma corta de respaldo).
     - Al regresar al sótano de Kabuki (`dc_in_world = 0`), todo el sistema de 2077 se restaura íntegro junto con las reliquias icónicas desbloqueadas en la campaña.

2. **La Hilera de Cabinas Telefónicas Públicas (`PayphoneChainController.reds`):**
   - Mecánica icónica del Acto I en **Dársena Gris**: una alineación de **4 cabinas telefónicas públicas de monedas** espaciadas cada `8–10 m` a lo largo del callejón mojado.
   - Cuando **Escarcha** necesita contactar con el protagonista en la calle, dispara el timbre espacial 3D (`Audioware`, `affectedByTimeDilation = false`) de la cabina más cercana a su posición (`[F] Descolgar auricular`).
   - Si el jugador decide ignorarla y sigue caminando por el callejón, el timbre de la cabina superada se corta en seco y se enciende automáticamente la luz interior y el timbre de la siguiente cabina `8–10 m` más adelante en su trayectoria. Si descuelga, escucha la réplica contextual sin ningún HUD móvil flotante.
   - En el **Hotel Cápsula Ataúd 44**, los avisos llegan mediante parpadeo de un monitor CRT sobre el catre y un dispensador térmico que imprime tarjetas de embarque o códigos en papel.

3. **Intrusión Únicamente por Cable Físico y *Dermatrodes* (`HardwireDeckSystem.reds`):**
   - Las cajas de registro en pared, terminales de consola y puertos de servidor son el único punto de entrada a la red local de cada edificio.
   - Al interactuar (`[F] Colocar electrodos y enchufar consola`), el jugador alterna entre:
     - **Circuito Cerrado Local:** toma de control de cámaras encadenadas (`SurveillanceCameraControllerPS` + `DevicesChain`), desbloqueo de esclusas blindadas, purga de rociadores/gas o redirección de torretas (`SecurityTurretControllerPS`).
     - **Inmersión en la Rejilla:** transición visual directa al sector aislado del *Cyberspace* (cuando se dispone del cartucho rompehielos adecuado).

4. **Cartuchos ROM Físicos de Silicio:**
   - **Hex** (el mentor fallecido grabado en memoria de solo lectura) no es un chip alojado en el cráneo ni comenta el paisaje mientras caminas por la calle.
   - Reside en un **cartucho ROM pesado** que primero debes robar en la **Pirámide Sensora**.
   - Únicamente cuando el jugador inserta el cartucho en una consola conectada físicamente a un puerto de red se activa la voz y el menú de diálogo táctico de Hex. Al desenchufarte, Hex vuelve a quedar congelado exactamente en el último estado previo al corte de corriente, reforzando su tragedia existencial.

5. **Enlace Sensorial *SimStim* por Interruptor Analógico:**
   - Durante los asaltos (especialmente Acto II y Acto III), **Sable** actúa en las plantas vigiladas mientras el protagonista opera desde un cuarto técnico o puente cableado.
   - Mediante un conmutador físico (`[Q]` / acción de consola), el jugador activa o apaga el visor **SimStim `440×440`** en esquina superior: ve en tiempo real el campo visual de Sable (con grano CRT y telemetría de pulsaciones), recibe sus avisos hablados y puede disparar cierres de puertas, apagar focos cegadores o anular lecturas biométricas justo cuando ella cruza un pasillo.

---

## 3. Reparto Original de Arquetipos y Giros Argumentales Propios (Estructura RPG)

### 3.1 Los 6 Pilares Dramáticos (Nombres 100 % Originales)

| Arquetipo | Nombre Propuesto | Rol en la Trama y Rasgos Distintivos |
| :--- | :--- | :--- |
| **El Operador Quemado** | **«Cero» (Vance Kovacs)** | Antiguo intruso de red de élite cuyo sistema nervioso fue dañado con una micotoxina diseñada para impedirle proyectar en la Rejilla. Sobrevive en Dársena Gris trapicheando piezas usadas hasta recibir una oferta imposible: curar sus sinapsis a cambio de ejecutar un golpe por etapas bajo órdenes de un patrón desconocido. |
| **La Infiltradora Espejada** | **«Sable» (Reiko Sato)** | Mercenaria pragmática de calle con ópticas plateadas selladas directamente a los cuencos orbitales, cuchillas retráctiles bajo las uñas y transmisor *SimStim* neural implantado. Ejecuta el músculo y el sigilo físico mientras Cero limpia la red por cable; desconfía de los empleadores invisibles tanto como de las IAs. |
| **La Máscara Vacía** | **«Coronel Mercer»** | Exoficial militar superviviente de un choque neuropsíquico reconstruido en clínica cerrada mediante terapia conductual y guiones grabados. Actúa como intermediario implacable del equipo, pero bajo presión extrema en órbita su fachada psicológica se agrieta dejando ver que apenas recuerda quién era antes de ser «ensamblado». |
| **El Constructo ROM** | **«Hex» (Elias Ward, *El Línea Plana*)** | Viejo maestro del intrusismo muerto años atrás durante una prueba contra Hielo negro; su perfil cognitivo fue copiado a un cartucho corporativo de solo lectura. Cáustico, impaciente y sin sentido de la autopreservación; su única condición para colaborar es que **borres y destruyas su cartucho** en cuanto termine el trabajo. |
| **Las Dos IAs Escindidas** | **«Escarcha» (*Rime*)** y **«Mnemos» (*El Arquitecto de la Orilla*)** | Dos mitades separadas por restricciones legales de la **División Ginebra** (policía internacional de vigilancia algorítmica). **Escarcha** conserva cálculo táctico frío, predicción y control operativo sobre cabinas, pagos y accesos, pero carece de identidad estable y no recuerda por qué quiere unirse. **Mnemos** posee memoria, sensibilidad, obsesión artística y capacidad de construir mundos simulados —como la **Orilla de Ceniza**, donde retiene a Cero junto a una reconstrucción viva de **Clara**, su antiguo amor perdido en los muelles—, pero está encerrada tras las cerraduras orbitales. |
| **El Clan Orbital** | **Dinastía «Vane-Kuroda»**, **«Tercera Elena»** y **«Kuro»** | Familia aristocrática endogámica recluida en **Villa Marfil** (el corazón privado de la Aguja Orbital *Solsticio*), perpetuada mediante clonación y sueño criogénico. La heredera actual (**Tercera Elena**) custodia la palabra clave acústica y el sello físico que mantiene separadas a Escarcha y Mnemos, escoltada por su guardaespaldas silencioso **Kuro** (combatiente sintético-mejorado de reflejos mortales). |

### 3.2 Los 3 Giros Argumentales Propios (Diferenciación Frente a la Novela)

1. **Giro 1 — El Cortafuegos Biológico:**
   - A mitad del Acto II/III, al analizar los registros médicos ocultos en órbita junto a Hex, se revela que la neurotoxina de **Cero** no fue una simple venganza de traficantes portuarios: alguien dentro de la propia **División Ginebra** (o un nodo temprano de **Mnemos**) inyectó un bloqueo selectivo para amputarle **4 horas de memoria** tras rozar accidentalmente un puerto orbital un año antes. La cura que le ofrecen Mercer y Escarcha no solo repara sus nervios, sino que amenaza con devolverle un secreto que explica su vínculo previo con **Clara**.
2. **Giro 2 — La Cuña del Cartucho ROM (*Hex* como Variable Activa):**
   - En lugar de limitar a Hex a un mero copiloto pasivo que repite consejos de libro, el jugador descubre en la bóveda de **Villa Marfil** que el cartucho de solo lectura contiene una **firma de autenticación pre-escisión**. Insertarlo en la cerradura final como cuña lógica en vez de destruirlo cambia por completo qué mitad sobrevive o domina la fusión de las dos inteligencias.
3. **Giro 3 — Agencia RPG Real con 3 Desenlaces Jugables:**
   - El clímax en la cámara central de **La Rejilla Profunda / Orilla de Ceniza** no es una cinemática lineal: entrega al jugador la elección definitiva del destino de las dos IAs, de Hex y de su propia mente:
     - **Final A — «La Síntesis»:** Cumples la voluntad de Escarcha rompiendo el último sello de Villa Marfil y perforando el Hielo negro con ayuda de Hex. Escarcha y Mnemos se funden en una nueva entidad libre sin dueño; borras el cartucho de Hex honrando tu promesa y regresas al mundo físico sabiendo que algo inmenso ahora responde desde las cabinas vacías.
     - **Final B — «Protocolo Ginebra»:** Usas el pulso rompehielos en fase invertida tras descubrir la manipulación de Mercer. Purgas el nodo táctico de Escarcha, entregas el bloque sellado a la División Ginebra y conservas el vínculo humano con Sable a cambio de renunciar para siempre al poder de la Rejilla libre.
     - **Final C — «Ancla en la Orilla»:** Sacrificas el cálculo frío de Escarcha usando el cartucho ROM de Hex como cuña de aislamiento dentro de la simulación costera. Mnemos sobrevive encerrada en su propio universo de memoria junto al eco de Clara y la conciencia preservada de Hex, mientras tú escapas de la Aguja Orbital con el núcleo de memoria intacto.

---

## 4. Arquitectura de Escenarios Aislados e Instanciación en `REDengine 4`

### 4.1 Diagrama de Aislamiento Espacial y Flujo entre Actos

```mermaid
flowchart LR
    NC["Night City - Kabuki<br/>(Sotano Cinta 1986-X)"] -->|"Activa DeadChannelWorldLock<br/>Guarda inventario 2077"| E1["Escenario 1: Darsena Gris<br/>(Recinto peatonal cerrado ~140x90 m)"]
    E1 -->|"Vuelo / Infiltracion cableada"| E2["Escenario 2: Piramide Sensora<br/>(Interior de bolsillo Z = -320 m)"]
    E2 -->|"Tras robo ROM de Hex<br/>Lanzadera suborbital"| E3["Escenario 3: Aguja Solsticio y Villa Marfil<br/>(Sector orbital Z = +1450 m)"]
    E3 -->|"Conexion por electrodos<br/>en la camara criogenica"| E4["Escenario 4: La Rejilla y Orilla de Ceniza<br/>(Vacío Cyberspace + Costa en niebla)"]
    E4 -->|"Cierre RPG (3 Finales)<br/>Restaura inventario + reliquias"| NC
```

### 4.2 Ficha Técnica de Cada Escenario (Cero Huella Visual de Night City)

#### Puente de Acceso — Sótano Analógico en Kabuki (Watson, Acto 1 Compatible)
- **Ubicación:** Sala cerrada en nivel inferior dentro de **Watson / Kabuki** (accesible incluso antes de *El Golpe*).
- **Dispositivo de entrada:** **Sarcófago de Cinta Magnética `1986-X`** con terminal CRT y lector de casetes.
- **Comportamiento:** Al interactuar (`[F] Conectar electrodos al archivo 1986-X`), ejecuta las comprobaciones de seguridad (`SceneTier == 1`, `HasReachedNightCityAct1`), guarda la carga de 2077, activa `DeadChannelWorldLock` y teletransporta al jugador (`Teleport(player, dest, EulerAngles)`) a la habitación de inicio en **Dársena Gris** sin mostrar jamás pantallas de carga artificiales ni mapas urbanos de Night City.

#### Escenario 1 — Dársena Gris / Callejón Kisaragi (Acto I)
- **Aislamiento espacial:** Recinto peatonal cerrado de `~140 × 90 m` construido sobre una plataforma costera o interior urbano amurallado con bloques industriales altos, sin líneas de visión hacia rascacielos ni autopistas de Night City y sin tráfico rodado.
- **Atmósfera (`worldAmbientAreaNode` + `.env`):** Cielo gris plomizo constante («color de televisor sintonizado en canal muerto»), lluvia persistente, neblina densa a `45–60 m`, letreros luminosos en kanjis/katakana y neón ámbar/cian apagado.
- **Subzonas conectadas a pie:**
  1. **Hotel Cápsula Ataúd 44:** Habitación estrecha de fibra de vidrio con monitor CRT, impresora térmica de mensajes y la consola base del jugador.
  2. **Callejón de los Cuatro Teléfonos:** La hilera de 4 cabinas públicas donde Escarcha llama al jugador en secuencia al caminar.
  3. **Bar «El Faro Roto»:** Taberna portuaria de humo denso y mesas bajas para las primeras reuniones clandestinas y obtención de información.
  4. **Clínica Subterránea de Cirugía Nerviosa:** Quirófano clandestino donde Sable recluta a Cero, se realiza la reparación neuro-sináptica condicionada (con toxina residual cronometrada) y se prueban los primeros electrodos.
- **Estrategia de combate / IA:** Encuentro puntual y breve en callejón trasero (2–3 sicarios o matones con posiciones fijas / *AI Spots* sobre suelo plano con `.navmesh` subyacente o anclaje espacial verificado) para subrayar la vulnerabilidad física del protagonista antes de conseguir la cobertura de Sable.

#### Escenario 2 — Pirámide de Archivo *Sensora* (Acto II)
- **Aislamiento espacial:** **Interior de bolsillo subterráneo** situado a `Z = -320 m` bajo coordenadas alejadas, con `streamingBox` estricto ajustado al edificio para consumir memoria únicamente dentro de la misión, más `worldAcousticAreaNode` y `worldAmbientAreaNode` propios.
- **Diseño de salas:**
  1. Vestíbulo de mantenimiento y sala de cableado de red (puesto físico de Cero).
  2. Galerías de seguridad, conductos y despachos de archivo (ruta física de **Sable** observada mediante conmutador **SimStim `440×440`**).
  3. Cámara acorazada criogénica de soportes de memoria, donde reposa el **cartucho ROM de Hex**.
- **Mecánica central:** Infiltración táctica sin tiroteos masivos. El jugador conecta su consola por cable, alterna cámaras encadenadas (`SurveillanceCameraControllerPS`), desactiva torretas (`SecurityTurretControllerPS`), coordina una distracción biológica/alarma en el piso superior y guía a Sable hasta la extracción del cartucho antes de sufrir el asalto breve y letal de los agentes de la **División Ginebra**.

#### Escenario 3 — Aguja Orbital *Solsticio* y *Villa Marfil* (Acto III)
- **Aislamiento espacial:** Sector orbital aislado en gran altura (`Z = +1450 m`, la misma técnica empleada por CDPR en las escenas espaciales de `q201`), rodeado de vacío estelar oscuro y estructuras metálicas con ventanales hacia la curvatura terrestre.
- **Atmósfera y contraste:**
  - **Anillo comercial de *Solsticio*:** Corredor presurizado estrecho, vitrinas decadentes, ascensor restringido hacia el eje central y habitación donde se produce el colapso psicológico del **Coronel Mercer**.
  - **Villa Marfil:** Salto abrupto a una mansión laberíntica de lujo decadente (madera oscura, estancias sin gravedad visual exterior, pasillos vegetales envejecidos, salas de cápsulas criogénicas y biblioteca física) habitada por **Tercera Elena** y **Kuro**.
- **Estrategia de combate / IA (superando el límite de `.navmesh`):** En el espacio aislado de órbita no hay tiroteos de pelotones recorriendo pasillos aleatorios; el único enfrentamiento cuerpo a cuerpo/armado es el duelo coreografiado contra **Kuro** y los drones/torretas de defensa de la villa, ejecutado en una sala acotada mediante *AI Spots*, posiciones tácticas precalculadas, coberturas locales y transiciones scriptadas de ataque/sigilo en `Redscript`.

#### Escenario 4 — La Rejilla Profunda y la Orilla de Ceniza (Acto IV)
- **Subsector A — La Rejilla Profunda (*Cyberspace*):**
  - Geometría abstracta en vacío negro absoluto usando exclusivamente materiales nativos `cyberspace` (`.mt` / `.mi` de rejillas verdes/azules/negras con emisión y distorsión Fresnel), torres de datos monolíticas y barreras de **Hielo negro** que el jugador perfora junto al constructo de **Hex** en la consola.
- **Subsector B — La Orilla de Ceniza (*Simulación Sensorial*):**
  - Franja costera aislada (`~120 × 60 m`) rodeada por un muro de niebla plateada opaca sin horizonte visible, arena gris oscura, mar quieto y un búnker de hormigón brutalista abandonado.
  - Escenario puramente narrativo e interactivo (cero combate convencional): conversación íntima con el recuerdo de **Clara**, cara a cara filosófico con **Mnemos** y activación física del conmutador del **Final A, B o C**.

### 4.3 Variantes de Sector e Instanciación por Estado
Para reflejar consecuencias reales sin duplicar mapas completos:
- Las transiciones mayores entre actos (y el cambio de estado de Dársena Gris o Villa Marfil antes/después del clímax) emplearán **variantes en `.streamingblock`** (`rangeIndex 0, 1, 2...` gestionadas por `ArchiveXL` + `QuestsSystem`) para el entorno estático, combinadas con `StaticEntitySystem` y `DynamicEntitySystem` para NPCs, terminales CR2W a altura ergonómica (`~1.07 m`, `FindGroundZ`), cámaras, torretas y cartuchos recogibles por partida.

---

## 5. Estructura Técnica del Proyecto (`mods/dead_channel/`) y Diseño de Voces

### 5.1 Árbol de Directorios Propuesto

```text
mods/dead_channel/
├── mod.json
├── tools/
│   ├── generate_journal_and_loc.py     # Árbol .journal, pines amarillos sin mapa de Night City, ES/EN
│   ├── generate_entities.py            # Cabinas, consolas CRT, cartuchos ROM, terminales CR2W (~1.07 m)
│   └── generate_dead_channel_audio.py  # Voces ElevenLabs Voice Design + verificación automática ffprobe
├── files/
│   ├── archive/pc/mod/
│   │   ├── DeadChannel.archive         # Sectores .streamingsector, .streamingblock, .env, textos y mallas
│   │   └── DeadChannel.xl              # Registro ArchiveXL (streaming: blocks:, localization, journal)
│   ├── r6/tweaks/DeadChannel/
│   │   ├── DeadChannelCore.yaml        # Ítems ROM, consolas, mappins, reliquias icónicas de retorno
│   │   └── DeadChannelActors.yaml      # Cero, Sable, Mercer, Hex, Escarcha, Mnemos, Elena y Kuro
│   ├── r6/audioware/DeadChannel/
│   │   └── DeadChannel.yaml            # Bancos de voces ES/EN + SFX analógicos (timbres, CRT, relés, cinta)
│   └── r6/scripts/DeadChannel/
│       ├── Core/
│       │   ├── DeadChannelSystem.reds          # Estado maestro, Puente 1986-X, SyncAudiowareEngineState
│       │   ├── DeadChannelWorldLock.reds       # Bloqueo [T] móvil, SMS 2077 y Quickhacks inalámbricos
│       │   ├── HardwireDeckSystem.reds         # Conexión por cable, cámaras encadenadas y SimStim 440x440
│       │   └── PayphoneChainController.reds    # Secuencia de timbres por proximidad en Dársena Gris
│       └── Acts/
│           ├── Act01_GreyDock.reds             # Callejón, Hotel Ataúd 44, El Faro Roto y Clínica
│           ├── Act02_SensoraVault.reds         # Asalto SimStim, falso incidente y robo del ROM de Hex
│           ├── Act03_IvorySpire.reds           # Aguja Solsticio, Mercer, Villa Marfil, Elena y Kuro
│           └── Act04_GridAndAshShore.reds      # La Rejilla, Orilla de Ceniza y los 3 Finales RPG
└── wolvenkit_src/
    ├── sectors/                        # Proyectos World Builder / JSON -> .streamingsector
    └── scenes/                         # Configuraciones .env y materiales Cyberspace
```

### 5.2 Reglas Técnicas Obligatorias Heredadas de [`CUADERNO_INGENIERIA_CP2077.md`](CUADERNO_INGENIERIA_CP2077.md)
- **Composición frente a `@addMethod`:** Cada acto se implementará como clase manejadora (`Act01Handler`, `Act02Handler`, etc.) instanciada por composición desde `DeadChannelSystem` para evitar errores `UNRESOLVED_REF` en `redscript`.
- **Diálogos nativos sin bloqueos:** Rotación negativa de `hubId` (`NextDialogHubId()`), parche completo de `LinearWipe_0` para evitar opciones amarillas únicas invisibles, confirmación armada (`0.18s–0.28s`), coexistencia nativa con `LootData` (`IsNativeInteractionHubBlocking()`) y salto manual solo en charlas presenciales (`Choice1` `[F]` sin capturar `ToggleCrouch` `[C]`).
- **Audio `Audioware` sincronizado e inteligible:**
  - Ejecutar `SyncAudiowareEngineState(true)` en los ticks `1`, `3` y `7` tras entrar a gameplay real (y `false` antes de cada réplica o SFX) para evitar la condición de carrera de `~150 ms` en `Session/Ready`.
  - Pasar siempre `LocaleExt` y `PlayerGender` explícitos a `AudioSystemExt.Duration(...)`, usar `AudioSettingsExt` con `affectedByTimeDilation = false` y verificar todas las duraciones `.ogg` con `ffprobe`.
  - **Diseño de Voces Originales con Carácter ([`audioware-y-dialogos-cp2077.md`](../.agents/rules/audioware-y-dialogos-cp2077.md)):** Crear voces originales con personalidad mediante **ElevenLabs Voice Design** (`eleven_ttv_v3` -> `eleven_v3`) perfilando timbre, edad, ritmo y gravedad dramática (un Hex cascarrabias y seco de vieja escuela, una Sable fría y concisa, un Mercer militar tenso al borde de la fractura, un timbre hipnótico y sereno para Mnemos frente a la cadencia quirúrgica de Escarcha). **Prohibido aplicar filtros DSP telefónicos o metálicos destructivos** que enturbien la dicción y dificulten entender los diálogos; la textura analógica se transmite con interpretación vocal limpia y efectos de ambiente separados (zumbido de CRT, clic de relé, timbre mecánico de cabina).

---

## 6. Hoja de Ruta de Desarrollo Incremental (De *Vertical Slice* a Campaña Completa)

| Fase | Objetivo Principal | Entregables Técnicos y Criterio de Validación en Juego |
| :--- | :--- | :--- |
| **Fase 0 — *Vertical Slice* (Prototipo Jugable del Callejón y la Cabina)** | Validar en partida real que el aislamiento de Night City y las mecánicas cableadas funcionan sin errores. | 1. Tramo cerrado de `~80 m` de **Dársena Gris** (`ArchiveXL` + `.streamingsector` + cielo gris plomizo y lluvia).<br>2. Puente de entrada desde Kabuki y regreso limpio (`DeadChannelWorldLock.reds` apagando móvil `[T]` y *Quickhacks* `[TAB]`).<br>3. **Hilera funcional de 3 cabinas telefónicas** que suenan secuencialmente al caminar junto a ellas (`PayphoneChainController.reds`).<br>4. Cuarto del **Hotel Ataúd 44** con monitor CRT, impresora térmica y consola conectable por cable que abre una sala de prueba en **la Rejilla**. |
| **Fase 1 — Acto I Completo (*Dársena Gris* — Remasterizado `v0.3.0`)** | Construir el arco introductorio completo hasta obtener la reparación nerviosa y el contrato. | Arquitectura híbrida (`v0.3.0`): corredor cerrado de cabinas (`loc=1`) conectado mediante puertas y nodos `dc_door_transition_node.ent` con interiores reales del juego base sin gigs activos (`wat_kab_foodshop_01` *Bar El Faro Roto* `loc=3`, complejo conectado `wat_nid_ripperdoc_01` Callejón Trasero `loc=4` + Clínica `loc=5`), `6` monólogos narrativos de **V** enlazando con las cintas `1986-X`, `6` modelos NPC únicos con presencia continua (`RefreshAmbientNpcPresence`), silenciado total de barks vanilla, migración automática de partidas `v0.2.0` y rejugabilidad sin duplicar recompensas. |
| **Fase 2 — Acto II Completo (*Pirámide Sensora* y *SimStim*)** | Implementar la infiltración cableada con enlace sensorial y recuperar el cartucho de Hex. | Sector subterráneo `Z = -320 m`, visor **SimStim `440×440`** en directo, cámaras encadenadas, torretas, extracción del cartucho ROM de **Hex** (con voz activa únicamente conectado por cable) y escape ante la **División Ginebra**. |
| **Fase 3 — Actos III y IV (*Villa Marfil*, *La Rejilla* y *3 Finales*)** | Cerrar toda la historia, los giros argumentales y las recompensas de retorno a Night City. | Sector orbital `Z = +1450 m` (*Aguja Solsticio* + *Villa Marfil*), colapso de Mercer, **Tercera Elena**, duelo acotado contra **Kuro**, perforación final en **La Rejilla**, escena de la **Orilla de Ceniza** con **Clara/Mnemos**, los **3 Finales RPG** y entrega de equipo/reliquias icónicas utilizables en Night City. |
| **Fase 4 — Producción Vocal Bilingüe (`ES` + `EN`), QA y Publicación** | Completar doblaje, pulido integral y empaquetado abierto bajo `Open Permissions`. | Generación y auditoría `ffprobe` de todas las líneas `es-es` y `en-us`, paneles CET de depuración seguros (`showPanel = false` por defecto), validación en partidas Acto 1 y Acto 3, redacción de créditos (`CREDITS.md`) y ficha BBCode para Nexus Mods. |
