// Dead Channel: Echoes of 1984 — 1984 Coaxial Noir & CRT Archive Theme (Typst 0.15)
// 100% offline self-contained design (uses local Windows system fonts only).

#let obsidian     = rgb("#090809")
#let obsidian-mid = rgb("#131115")
#let archive-bg   = rgb("#F6F2E9")
#let archive-card = rgb("#ECE5D6")
#let ink          = rgb("#17151A")
#let ink-muted    = rgb("#58525E")
#let copper       = rgb("#B4610A")
#let amber-lit    = rgb("#FF9E1B")
#let phosphor     = rgb("#166E4E")
#let phosphor-lit = rgb("#2EE89E")
#let crimson      = rgb("#B82339")
#let hairline     = rgb("#D5CCB9")

#let font-serif   = ("Palatino Linotype", "Georgia")
#let font-display = ("Oswald", "Montserrat")
#let font-sans    = ("Montserrat", "Segoe UI")
#let font-mono    = ("Consolas", "Segoe UI")

#let current-act  = state("dc-act", "DEAD CHANNEL")

#let apply-doc-typography(body) = {
  set page(
    width: 170mm,
    height: 240mm,
    margin: (inside: 21mm, outside: 18mm, top: 20mm, bottom: 20mm),
    fill: archive-bg,
    header-ascent: 7mm,
    footer-descent: 7mm,
    header: context {
      let pn = counter(page).get().first()
      if pn <= 2 { return none }
      let is-even = calc.even(pn)
      set text(font: font-sans, size: 7.2pt, tracking: 1.4pt, fill: ink-muted)
      set par(first-line-indent: 0em)
      if is-even {
        grid(
          columns: (1fr, auto),
          align(left, upper[#smallcaps[Dead Channel: Echoes of 1984]]),
          align(right, text(font: font-mono, fill: copper, weight: "bold", "CH-84 //")),
        )
      } else {
        let act-label = current-act.get()
        grid(
          columns: (auto, 1fr),
          align(left, text(font: font-mono, fill: copper, weight: "bold", "CH-84 //")),
          align(right, upper[#act-label]),
        )
      }
      v(-3.5pt)
      line(length: 100%, stroke: 0.4pt + hairline)
    },
    footer: context {
      let pn = counter(page).get().first()
      if pn <= 2 { return none }
      set text(font: font-sans, size: 8pt, tracking: 1pt, fill: ink-muted)
      set par(first-line-indent: 0em)
      line(length: 100%, stroke: 0.35pt + hairline)
      v(2pt)
      if calc.even(pn) {
        align(left, text(weight: "semibold", fill: ink)[#pn])
      } else {
        align(right, text(weight: "semibold", fill: ink)[#pn])
      }
    },
  )
  set text(
    font: font-serif,
    size: 10.0pt,
    fill: ink,
    lang: "en",
  )
  set par(
    leading: 0.65em,
    spacing: 0.72em,
    justify: true,
    first-line-indent: 1.1em,
  )
  body
}

#let full-bleed-cover(cover-image-path) = {
  page(
    width: 170mm,
    height: 240mm,
    margin: 0mm,
    fill: obsidian,
    header: none,
    footer: none,
  )[
    #set par(first-line-indent: 0em)
    #box(width: 170mm, height: 240mm, clip: true)[
      #place(top + left, image(cover-image-path, width: 170mm, height: 240mm, fit: "cover"))
      #place(
        top + left,
        rect(
          width: 170mm,
          height: 112mm,
          fill: gradient.linear(
            (obsidian.transparentize(6%), 0%),
            (obsidian.transparentize(24%), 64%),
            (obsidian.transparentize(100%), 100%),
            angle: 90deg,
          ),
        ),
      )
      #place(
        bottom + left,
        rect(
          width: 170mm,
          height: 46mm,
          fill: gradient.linear(
            (obsidian.transparentize(100%), 0%),
            (obsidian.transparentize(14%), 55%),
            (obsidian.transparentize(4%), 100%),
            angle: 90deg,
          ),
        ),
      )
      #place(top + left, dx: 12mm, dy: 12mm)[
        #rect(width: 146mm, height: 216mm, stroke: 0.7pt + amber-lit.transparentize(45%), fill: none)
      ]
      #place(top + left, dx: 13.5mm, dy: 13.5mm)[
        #rect(width: 143mm, height: 213mm, stroke: 0.35pt + phosphor-lit.transparentize(60%), fill: none)
      ]
      #place(top + center, dy: 24mm)[
        #block(width: 138mm)[
          #align(center)[
            #text(font: font-mono, size: 7.4pt, tracking: 2.3pt, weight: "bold", fill: phosphor-lit)[
              COAXIAL ARCHIVE 1984 -> 2077 // REEL 1986-X
            ]
            #v(5mm)
            #line(length: 52mm, stroke: 0.9pt + amber-lit)
            #v(5mm)
            #text(font: font-display, size: 42pt, weight: "bold", tracking: 2.5pt, fill: rgb("#FAF6F0"))[
              DEAD CHANNEL
            ]
            #v(1.5mm)
            #text(font: font-serif, size: 14.5pt, style: "italic", tracking: 0.8pt, fill: amber-lit)[
              Echoes of 1984
            ]
            #v(5mm)
            #line(length: 52mm, stroke: 0.9pt + amber-lit)
            #v(4.5mm)
            #text(font: font-sans, size: 7.6pt, tracking: 1.7pt, fill: rgb("#D9D4CE"))[
              GREY DOCK · THE NERVE PACT · SENSORA · SOLSTICE · ASH SHORE
            ]
          ]
        ]
      ]
      #place(bottom + center, dy: -15mm)[
        #align(center)[
          #text(font: font-sans, size: 8.2pt, tracking: 2pt, weight: "medium", fill: rgb("#EFE8DC"))[
            AN ILLUSTRATED CYBERPUNK 2077 COMPANION NOVELLA
          ]
          #v(2mm)
          #text(font: font-serif, size: 8.8pt, style: "italic", fill: amber-lit)[
            Based on Dead Channel v2.1.1 by 0utKast · 4K Collector Archive Edition
          ]
        ]
      ]
    ]
  ]
}

#let part-opener(numeral, title, subtitle, epigraph, plate-image) = {
  page(
    width: 170mm,
    height: 240mm,
    margin: 0mm,
    fill: obsidian,
    header: none,
    footer: none,
  )[
    #current-act.update(upper(title))
    #set par(first-line-indent: 0em)
    #box(width: 170mm, height: 240mm, clip: true)[
      #if plate-image != none {
        place(top + left, image(plate-image, width: 170mm, height: 240mm, fit: "cover"))
        place(
          top + left,
          rect(
            width: 170mm,
            height: 240mm,
            fill: gradient.linear(
              (obsidian.transparentize(18%), 0%),
              (obsidian.transparentize(12%), 52%),
              (obsidian.transparentize(4%), 100%),
              angle: 90deg,
            ),
          ),
        )
      }
      #place(top + left, dx: 13mm, dy: 13mm)[
        #rect(width: 144mm, height: 214mm, stroke: 0.6pt + amber-lit.transparentize(50%), fill: none)
      ]
      #place(center + horizon)[
        #block(width: 124mm)[
          #align(center)[
            #text(font: font-mono, size: 8.6pt, tracking: 3.2pt, weight: "bold", fill: phosphor-lit)[
              #upper(numeral)
            ]
            #v(4mm)
            #line(length: 44mm, stroke: 0.9pt + amber-lit)
            #v(6mm)
            #text(font: font-display, size: 28pt, weight: "bold", tracking: 2pt, fill: rgb("#FAF6F0"))[
              #upper(title)
            ]
            #v(3mm)
            #text(font: font-serif, size: 12pt, style: "italic", fill: amber-lit)[
              #subtitle
            ]
            #v(7mm)
            #line(length: 34mm, stroke: 0.6pt + phosphor-lit)
            #v(8mm)
            #text(font: font-serif, size: 9.8pt, style: "italic", fill: rgb("#E2DDD6"))[
              #epigraph
            ]
          ]
        ]
      ]
    ]
  ]
}

#let chapter-head(number-label, title, meta) = {
  v(2mm)
  block(breakable: false, width: 100%)[
    #set par(first-line-indent: 0em, justify: false)
    #block(below: 2.2mm)[#text(font: font-mono, size: 7.8pt, tracking: 2.0pt, weight: "bold", fill: copper)[
      #upper(number-label)
    ]]
    #text(font: font-display, size: 19.5pt, weight: "bold", tracking: 0.8pt, fill: ink)[
      #title
    ]
    #v(1.5mm)
    #grid(
      columns: (28mm, 1fr),
      gutter: 4mm,
      align(left + horizon, line(length: 28mm, stroke: 1.4pt + copper)),
      align(left + horizon, text(font: font-mono, size: 7.4pt, tracking: 0.5pt, fill: ink-muted)[#meta]),
    )
    #v(3.5mm)
  ]
}

#let prose-lead(first-char, rest) = {
  par(first-line-indent: 0em)[
    #text(font: font-display, size: 17pt, weight: "bold", fill: copper)[#first-char]#rest
  ]
}

#let dialogue-block(speaker, line-text) = {
  par(first-line-indent: 0em, leading: 0.64em, spacing: 0.62em)[
    #text(font: font-sans, size: 7.8pt, weight: "bold", tracking: 0.7pt, fill: copper)[#upper(speaker): ]#text(font: font-serif, size: 9.9pt)[“#line-text”]
  ]
}

#let narrator-splice(tape-code, body-text) = {
  v(1.8mm)
  block(
    breakable: false,
    width: 100%,
    fill: archive-card,
    stroke: (left: 2.4pt + amber-lit, rest: 0.4pt + hairline),
    inset: (x: 4.5mm, y: 3.2mm),
    radius: 1pt,
  )[
    #set par(first-line-indent: 0em, justify: true, leading: 0.60em)
    #text(font: font-mono, size: 7.0pt, weight: "bold", tracking: 1.2pt, fill: copper, "ARCHIVIST SPLICE // " + upper(tape-code)) \
    #v(0.8mm)
    #text(font: font-serif, size: 9.4pt, style: "italic", fill: ink)[“#body-text”]
  ]
  v(1.8mm)
}

#let pull-quote(quote-text, attribution) = {
  v(2.2mm)
  block(breakable: false, width: 100%, inset: (left: 8mm, right: 6mm, top: 2.5mm, bottom: 2.5mm), stroke: (left: 1.8pt + crimson))[
    #par(first-line-indent: 0em)[
      #text(font: font-serif, size: 10.3pt, style: "italic", fill: ink)[“#quote-text”]
    ]
    #if attribution != none {
      v(1.0mm)
      align(right, text(font: font-sans, size: 7.4pt, tracking: 1.2pt, weight: "semibold", fill: ink-muted)[— #upper(attribution)])
    }
  ]
  v(2.2mm)
}

#let cinema-plate(image-path, tag, caption, img-height: 66mm) = {
  v(2mm)
  block(breakable: false, width: 100%)[
    #set par(first-line-indent: 0em)
    #box(
      fill: obsidian,
      inset: 2mm,
      stroke: 0.6pt + amber-lit.transparentize(35%),
      radius: 1.2pt,
      width: 100%,
    )[
      #align(center, image(image-path, width: 100%, height: img-height, fit: "contain"))
      #v(1.4mm)
      #grid(
        columns: (auto, 1fr),
        gutter: 3.5mm,
        align(left + top, text(font: font-mono, size: 6.9pt, weight: "bold", fill: amber-lit)[#tag]),
        align(left + top, text(font: font-sans, size: 7.3pt, fill: rgb("#E6DFD6"))[#caption]),
      )
    ]
  ]
  v(2mm)
}

#let crt-dossier(code, title, body) = {
  v(2mm)
  block(
    breakable: false,
    width: 100%,
    fill: obsidian-mid,
    stroke: (left: 2.6pt + phosphor-lit, rest: 0.4pt + amber-lit.transparentize(45%)),
    inset: (x: 4.5mm, y: 3.5mm),
    radius: 1pt,
  )[
    #set par(first-line-indent: 0em)
    #grid(
      columns: (1fr, auto),
      align(left, text(font: font-mono, size: 7pt, tracking: 1.2pt, weight: "bold", fill: phosphor-lit)[#upper(code)]),
      align(right, text(font: font-mono, size: 6.8pt, fill: amber-lit, "1984 CRT // HARDWIRED ARCHIVE")),
    )
    #v(1.2mm)
    #text(font: font-sans, size: 9pt, weight: "bold", tracking: 0.5pt, fill: rgb("#FAF6F0"))[#title]
    #v(1.2mm)
    #line(length: 100%, stroke: 0.35pt + phosphor.transparentize(30%))
    #v(1.6mm)
    #set text(font: font-mono, size: 7.7pt, fill: rgb("#D6E4DC"))
    #set par(leading: 0.56em, spacing: 0.48em, justify: false, first-line-indent: 0em)
    #body
  ]
  v(2mm)
}

#let artifact-plate(numeral, title, tag, image-path, lore-note, tech-audit) = {
  page(
    width: 170mm,
    height: 240mm,
    margin: (inside: 16mm, outside: 16mm, top: 15mm, bottom: 15mm),
    fill: obsidian,
    header: none,
    footer: none,
  )[
    #set par(first-line-indent: 0em)
    #block(width: 100%, height: 100%)[
      #align(center)[
        #text(font: font-mono, size: 7.8pt, tracking: 3pt, weight: "bold", fill: amber-lit)[
          COLLECTOR ARCHIVE PLATE · #upper(numeral)
        ]
        #v(1.5mm)
        #text(font: font-display, size: 22pt, weight: "bold", tracking: 1.6pt, fill: rgb("#FAF6F0"))[
          #upper(title)
        ]
        #v(1mm)
        #text(font: font-mono, size: 7.5pt, tracking: 1.1pt, fill: phosphor-lit)[
          #upper(tag)
        ]
        #v(3mm)
        #box(stroke: 0.7pt + amber-lit.transparentize(40%), inset: 1.2mm, fill: obsidian)[
          #image(image-path, height: 118mm, fit: "contain")
        ]
      ]
      #v(3.5mm)
      #grid(
        columns: (1fr, 1fr),
        gutter: 5mm,
        box(
          fill: obsidian-mid,
          stroke: 0.45pt + amber-lit.transparentize(45%),
          inset: 3.5mm,
          width: 100%,
        )[
          #text(font: font-sans, size: 7.2pt, tracking: 1.2pt, weight: "bold", fill: amber-lit)[ARCHIVE NOTE]
          #v(1.5mm)
          #par(first-line-indent: 0em, justify: false, leading: 0.62em)[
            #text(font: font-serif, size: 8.6pt, style: "italic", fill: rgb("#EAE2D6"))[#lore-note]
          ]
        ],
        box(
          fill: obsidian-mid,
          stroke: 0.45pt + phosphor-lit.transparentize(45%),
          inset: 3.5mm,
          width: 100%,
        )[
          #text(font: font-mono, size: 7.2pt, tracking: 1.1pt, weight: "bold", fill: phosphor-lit)[COAXIAL SIGNAL AUDIT]
          #v(1.5mm)
          #par(first-line-indent: 0em, justify: false, leading: 0.60em)[
            #text(font: font-mono, size: 7.6pt, fill: rgb("#D4E4DC"))[#tech-audit]
          ]
        ],
      )
    ]
  ]
}

#let section-break() = {
  v(2mm)
  align(center)[
    #text(font: font-mono, size: 8pt, tracking: 4pt, fill: copper, "//  ·  //")
  ]
  v(2mm)
}
