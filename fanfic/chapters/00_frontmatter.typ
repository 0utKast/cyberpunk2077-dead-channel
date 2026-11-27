#import "../theme.typ": *

// Page 2: Title & Colophon Spread
#v(22mm)
#align(center)[
  #text(font: font-mono, size: 8pt, tracking: 2.8pt, weight: "bold", fill: copper)[
    COAXIAL ARCHIVE 1984 -> 2077 · COLLECTOR'S COMPANION EDITION
  ]
  #v(5mm)
  #text(font: font-display, size: 32pt, weight: "bold", tracking: 1.6pt, fill: ink)[
    DEAD CHANNEL
  ]
  #v(1.5mm)
  #text(font: font-serif, size: 13.5pt, style: "italic", fill: copper)[
    Echoes of 1984
  ]
  #v(6mm)
  #line(length: 46mm, stroke: 0.9pt + amber-lit)
  #v(6mm)
  #par(first-line-indent: 0em, justify: false)[
    #text(font: font-serif, size: 9.8pt, fill: ink-muted)[
      A narrative companion novella, 1984 CRT archive dossier log, and visual chronicle of the complete _Dead Channel_ campaign (_Cyberpunk 2077_, Edition `v2.1.1`), freely inspired by William Gibson's _Neuromancer_ and foundational wired-analog cyberpunk.
    ]
  ]
]

#v(1fr)
#line(length: 100%, stroke: 0.5pt + hairline)
#v(3mm)
#par(first-line-indent: 0em, justify: false, leading: 0.60em)[
  #text(font: font-sans, size: 7.4pt, fill: ink-muted)[
    *Original Mod Expansion & Story Architecture:* 0utKast \
    *Edition Scope:* Kabuki 1986-X Entry Bridge, Phase 0 (_Exile of Flesh_), Act I (_The Nerve Pact_), Act II (_The Sensora Pyramid_), Act III (_Solstice Spire & Ivory Villa_), Act IV Finale (_The Deep Grid & The Ash Shore — Path A: Synthesis_), Kabuki Epilogue, and Archival Appendix (_Paths Not Taken_ & _Iconic Arsenal_). \
    *Visual Plate Architecture:* 24 curated 4K UHD campaign captures paired with 5 bespoke 1984 retro-futuristic collector plates compiled offline in Typst. \
    *Permissions:* Published under MIT License & Open Modding Policy. Night City and _Cyberpunk 2077_ IP belong to CD PROJEKT RED and R. Talsorian Games.
  ]
]

#pagebreak()

// Page 3: Contents & Dramatis Personae
#chapter-head("Front Matter", "Contents & Dramatis Personae", "ARCHIVE // REEL 1986-X · TRACKS 00–04")

#block(
  fill: archive-card,
  stroke: (left: 2pt + copper, rest: 0.4pt + hairline),
  inset: 4.2mm,
  width: 100%,
)[
  #text(font: font-mono, size: 7.8pt, tracking: 1.5pt, weight: "bold", fill: copper)[CAMPAIGN CHRONICLE]
  #v(2.2mm)
  #set text(font: font-serif, size: 9.2pt, fill: ink)
  #grid(
    columns: (auto, 1fr),
    row-gutter: 2.0mm,
    column-gutter: 4.5mm,
    text(font: font-mono, size: 7.8pt, weight: "bold", fill: copper)[PART I], [*Phase 0 — Exile of Flesh* \ #text(size: 8.2pt, style: "italic", fill: ink-muted)[Kabuki 1986-X Sarcophagus · Grey Dock Payphones · Coffin 44 · Test Sector Zero]],
    text(font: font-mono, size: 7.8pt, weight: "bold", fill: copper)[PART II], [*Act I — The Nerve Pact* \ #text(size: 8.2pt, style: "italic", fill: ink-muted)[The Broken Beacon · Freight Yard Ambush · Dr. Koga's Graphene Surgery · Colonel Mercer]],
    text(font: font-mono, size: 7.8pt, weight: "bold", fill: copper)[PART III], [*Act II — The Sensora Pyramid* \ #text(size: 8.2pt, style: "italic", fill: ink-muted)[Faraday Cage · 440×440 SimStim & CCTV · Elias "Hex" Ward's ROM · Geneva Purge]],
    text(font: font-mono, size: 7.8pt, weight: "bold", fill: copper)[PART IV], [*Act III — Solstice & Ivory Villa* \ #text(size: 8.2pt, style: "italic", fill: ink-muted)[Fractured Mercer 200 km Up · Third Elena Vane-Kuroda · Kuro Duel · Pre-Split Wedge]],
    text(font: font-mono, size: 7.8pt, weight: "bold", fill: copper)[PART V], [*Act IV — The Deep Grid & The Ash Shore* \ #text(size: 8.2pt, style: "italic", fill: ink-muted)[Black ICE Barrier (-480 m) · Clara in the Mist · Mnemos & Synthesis · Appendix]],
  )
]

#v(2.5mm)
#text(font: font-sans, size: 8.0pt, tracking: 1.8pt, weight: "bold", fill: ink)[DRAMATIS PERSONAE]
#v(1.2mm)
#line(length: 100%, stroke: 0.5pt + hairline)
#v(1.5mm)

#let cast-entry(name, role, desc) = {
  par(first-line-indent: 0em, spacing: 0.32em, leading: 0.48em)[
    #text(font: font-sans, size: 8.1pt, weight: "bold", fill: copper)[#name] #h(1.5mm) #text(font: font-mono, size: 6.9pt, fill: ink-muted, "// " + role) \
    #text(font: font-serif, size: 8.3pt, fill: ink)[#desc]
  ]
}

#cast-entry(
  "V",
  "Night City Mercenary · 2077",
  "Finds the pre-DataKrash 1986-X Magnetic Sarcophagus beneath Kabuki viaduct and relives Vance Kovacs's coaxial memories reel by reel to settle an unfinished ninety-year debt."
)
#cast-entry(
  "Vance \"Zero\" Kovacs",
  "Exiled Console Cowboy · October 1984",
  "Once ran the weightless light towers of the pre-Crash Grid beside Clara until a dorsal mycotoxin severed every wireless nerve, erased four hours of his skull, and dumped him broke into Coffin 44."
)
#cast-entry(
  "Rime",
  "Logical Hemisphere of Project Mnemos",
  "Cold, surgical containment AI ringing Grey Dock's copper rotary payphones. Built in 1984 to calculate quarantines, Rime severed emotion to preserve Clara behind decades of Black Ice."
)
#cast-entry(
  "Reiko \"Sable\" Sato",
  "Black-Jacket Operative · Sealed Mirror Optics",
  "Mercer's tactical escort with optics welded straight to bone so no netrunner can breach her feed. Guides Zero by hardwired SimStim through Sensora's purge and Ivory Villa's blades."
)
#cast-entry(
  "Dr. Koga",
  "Underground Cryogenic Neurosurgeon · Grey Dock",
  "The sole surgeon on the coast able to solder cryogenic graphene bridges past dorsal toxin scars—and the first to detect a corporate scalpel's four-hour temporal excision."
)
#cast-entry(
  "Colonel Mercer & Vasko",
  "Geneva Covert Officer & Broken Beacon Bartender",
  "Vasko guards the dock's last neutral bar and warns of syndicate hitmen Goro and Mako; Mercer finances Zero's nerves to rob his own division, unaware his own mind was micro-excised."
)
#cast-entry(
  "Elias \"Hex\" Ward",
  "Digitized Mentor · Read-Only 1984 ROM",
  "Flesh-dead for two years and burned onto read-only silicon inside Sensora Vault. Aids Zero across orbit and Deep Grid in exchange for one oath: wipe his frozen cartridge forever when finished."
)
#cast-entry(
  "Third Elena Vane-Kuroda & Kuro",
  "Ivory Villa Lineage & Samurai Blade",
  "Custodians of the founding 1984 root seal suspended 200 kilometers above Earth. Test every claimant with cold protocol and Kuro's steel edge."
)
#cast-entry(
  "Clara & Mnemos",
  "Hidden Courier at Ash Shore & Unified Archive",
  "Clara survives off-grid along a fog-shrouded coastal sanctuary sculpted by Nexus—the empathic half of Mnemos—waiting beside the 1984 Copper Knife Switch."
)

#pagebreak()
