"""Placeholder vector art for milestone 1, in the style of the mockups (Josh will replace foes and
card pictures with his own engravings later). Each entry: (viewBox, inner SVG). Hatching uses
the patterns #hatch and #xhatch that make_sprites.py defines; all hatching is at an angle."""

G = '<g fill="#fff" stroke="#000" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round">%s</g>'

ART = {
 'hedge_knight': ('0 0 100 100', G % (2.4,
   '<path d="M28 96L30 56Q50 46 70 56L72 96Z" fill="url(#hatch)"></path><path d="M36 54Q34 22 50 20Q66 22 64 54Z"></path>'
   '<path d="M40 38H60M50 38V54" fill="none"></path><path d="M44 20L50 6L56 20" fill="none"></path>'
   '<path d="M78 90L86 20L90 22L84 92Z"></path><path d="M74 62H92" fill="none"></path>'
   '<path d="M14 54L30 50L30 76Q22 84 14 76Z" fill="url(#xhatch)"></path>')),
 'snail_squire': ('0 0 100 100', G % (2.4,
   '<path d="M6 86Q8 76 22 74L82 72Q96 72 96 82Q96 90 84 90L10 92Q4 92 6 86Z"></path>'
   '<circle cx="60" cy="50" r="24"></circle><path d="M60 26A24 24 0 0 1 60 74A18 24 0 0 0 60 26Z" fill="url(#hatch)" stroke="none"></path>'
   '<path d="M16 76Q10 58 18 48Q26 42 30 52Q32 62 30 74"></path><path d="M16 46L12 34M24 46L26 36" fill="none"></path>'
   '<path d="M84 40L84 18L94 28L84 40Z"></path>')),
 'green_man': ('0 0 100 100', G % (2.4,
   '<path d="M50 10Q78 6 86 34Q94 60 76 80Q62 94 50 90Q38 94 24 80Q6 60 14 34Q22 6 50 10Z" fill="url(#hatch)"></path>'
   '<ellipse cx="50" cy="52" rx="22" ry="26"></ellipse><path d="M38 46Q42 42 46 46M54 46Q58 42 62 46" fill="none"></path>'
   '<path d="M50 50V60M42 68Q50 74 58 68" fill="none"></path>'
   '<path d="M18 28Q28 16 34 28Q26 34 18 28ZM66 22Q76 10 84 22Q74 30 66 22ZM14 62Q22 54 30 64Q20 70 14 62ZM72 66Q80 58 88 66Q80 74 72 66Z"></path>')),
 'sapling': ('0 0 100 100', G % (2.4,
   '<path d="M46 96Q48 70 50 50Q52 70 54 96Z"></path><path d="M50 62Q30 60 22 40Q42 38 50 62ZM50 50Q70 48 78 28Q58 26 50 50Z" fill="url(#hatch)"></path>'
   '<path d="M36 96Q50 90 64 96" fill="none"></path>')),
 'gargoyle': ('0 0 100 60', G % (2.2,
   '<path d="M30 56L34 28Q50 18 66 28L70 56Z" fill="url(#hatch)"></path><path d="M34 30L20 10L40 22M66 30L80 10L60 22" fill="none"></path>'
   '<path d="M42 36L46 40M58 36L54 40M44 48Q50 44 56 48" fill="none"></path><path d="M30 44L10 38L16 52M70 44L90 38L84 52" fill="none"></path>')),
 'drake': ('0 0 100 60', G % (2.2,
   '<path d="M8 50Q24 26 44 34L64 24L80 30L70 38Q60 36 52 44Q36 56 8 50Z" fill="url(#hatch)"></path>'
   '<path d="M64 24L74 12L70 28" fill="none"></path><circle cx="72" cy="30" r="1.6" fill="#000"></circle>'
   '<path d="M30 34L38 14L46 34" fill="none"></path><path d="M80 30L92 32L82 36" fill="none"></path>')),
 'redraft': ('0 0 100 60', G % (2.2,
   '<path d="M20 8H64L80 24V54H20Z"></path><path d="M64 8V24H80" fill="none"></path>'
   '<path d="M28 24H54M28 32H70M28 40H60" fill="none" stroke-dasharray="4 3"></path><path d="M26 20L74 50" fill="none" stroke-width="3.4"></path>')),
 'regret': ('0 0 100 60', G % (2.2,
   '<path d="M30 6Q22 30 34 54L52 54Q42 30 50 6Z" fill="url(#hatch)"></path><path d="M60 14Q70 26 62 40Q58 48 66 54" fill="none"></path>'
   '<circle cx="72" cy="22" r="3"></circle><circle cx="78" cy="38" r="2" fill="#000"></circle>')),
 'margin_snail': ('0 0 100 100', G % (2.6,
   '<path d="M6 84Q8 74 22 72L80 70Q96 70 96 80Q96 88 84 88L10 90Q4 90 6 84Z"></path>'
   '<path d="M18 44L12 30M26 42L28 28" fill="none"></path><circle cx="12" cy="28" r="3.5"></circle><circle cx="28" cy="26" r="3.5"></circle>'
   '<circle cx="12" cy="28" r="1.4" fill="#000"></circle><circle cx="28" cy="26" r="1.4" fill="#000"></circle>'
   '<path d="M14 74Q8 56 16 44Q24 36 30 46Q32 60 30 72"></path><path d="M15 60Q20 57 25 61" fill="none"></path>'
   '<path d="M44 28L38 18L50 24M62 22L62 10L70 22M80 28L90 20L85 32M88 48L98 46L88 55" fill="none"></path>'
   '<circle cx="62" cy="48" r="26"></circle><path d="M62 22A26 26 0 0 1 62 74A20 26 0 0 0 62 22Z" fill="url(#hatch)" stroke="none"></path>'
   '<path d="M62 48m-5 0a5 5 0 1 1 5 5a10 10 0 1 1 10 -10a15 15 0 1 1 -15 15a20 20 0 1 1 20 -20" fill="none"></path>')),
 'hooded_hare': ('0 0 100 100', G % (2.6,
   '<path d="M38 30Q30 4 38 2Q46 6 44 28Z"></path><path d="M56 28Q60 4 68 4Q70 12 62 30Z"></path>'
   '<path d="M30 58Q22 80 28 96L72 96Q78 80 70 58Q60 64 50 64Q40 64 30 58Z" fill="url(#hatch)"></path>'
   '<path d="M30 58Q26 26 50 24Q74 26 70 58Q60 52 50 52Q40 52 30 58Z" fill="url(#hatch)"></path>'
   '<ellipse cx="50" cy="44" rx="12" ry="11"></ellipse><path d="M42 41L47 44M58 41L53 44" fill="none"></path><circle cx="50" cy="48" r="1.6" fill="#000"></circle>'
   '<path d="M74 66L92 46L96 50L78 70Z"></path><path d="M70 61L80 71" fill="none"></path><circle cx="72" cy="68" r="4.5"></circle>')),
 'paper_wasp': ('0 -20 100 100', G % (2.4,
   '<path d="M44 30Q28 4 14 14Q12 28 42 32Z" fill="url(#hatch)"></path><path d="M56 30Q72 4 86 14Q88 28 58 32Z" fill="url(#hatch)"></path>'
   '<ellipse cx="50" cy="40" rx="9" ry="18"></ellipse><path d="M42 34H58M41 42H59M43 50H57" fill="none"></path>'
   '<circle cx="50" cy="20" r="6.5"></circle><path d="M46 15L40 6M54 15L60 6M50 58V66" fill="none"></path>')),
 'gilt_lion': ('0 0 100 100', G % (2.4,
   '<path d="M50 8L58 16L70 10L72 24L86 24L80 36L92 46L80 54L86 68L72 68L70 82L58 76L50 88L42 76L30 82L28 68L14 68L20 54L8 46L20 36L14 24L28 24L30 10L42 16Z" fill="url(#hatch)"></path>'
   '<ellipse cx="50" cy="50" rx="20" ry="22"></ellipse><path d="M40 44Q43 41 46 44M54 44Q57 41 60 44" fill="none"></path>'
   '<path d="M45 55H55L50 61Z" fill="#000"></path><path d="M50 61V64M42 66Q50 72 58 66" fill="none"></path>'
   '<path d="M36 28V16L43 22L50 12L57 22L64 16V28Z"></path>')),
 'old_oak': ('0 0 100 100', G % (2.4,
   '<path d="M38 96Q42 74 40 54H60Q58 74 62 96Z"></path><path d="M38 96Q30 91 20 96M62 96Q70 91 80 96" fill="none"></path>'
   '<path d="M50 6Q66 4 72 16Q88 18 88 34Q94 48 80 54Q74 64 60 58Q50 66 40 58Q26 64 20 54Q6 48 12 34Q12 18 28 16Q34 4 50 6Z" fill="url(#hatch)"></path>'
   '<path d="M43 68L48 71M57 68L52 71" fill="none"></path><path d="M45 82Q50 78 55 82" fill="none"></path>')),
 'kit': ('0 0 100 100', G % (2.6,
   '<path d="M40 42Q30 12 40 10Q48 16 47 40Z"></path><path d="M52 40Q56 12 66 13Q68 20 59 42Z"></path>'
   '<ellipse cx="56" cy="72" rx="25" ry="18" fill="url(#hatch)"></ellipse><circle cx="81" cy="68" r="5"></circle>'
   '<circle cx="46" cy="52" r="14"></circle><circle cx="41" cy="50" r="2" fill="#000"></circle><circle cx="33" cy="55" r="1.6" fill="#000"></circle>'
   '<path d="M38 89H50M62 89H74" fill="none"></path>')),
 'candle': ('0 0 100 60', G % (2.2,
   '<path d="M36 10Q50 -2 64 10" fill="none" stroke-dasharray="3 3"></path><path d="M44 22H56V56H44Z"></path>'
   '<path d="M50 5Q57 12 50 20Q43 12 50 5Z" fill="url(#hatch)"></path><path d="M50 20V22M44 28Q41 32 44 35M56 30Q59 34 56 37" fill="none"></path>'
   '<path d="M34 56H66" fill="none" stroke-width="3"></path>')),
 'heraldry': ('0 0 100 60', G % (2.2,
   '<path d="M30 3V58" fill="none" stroke-width="3"></path><path d="M30 6H76L67 20L76 34H30Z"></path>'
   '<circle cx="49" cy="20" r="6" fill="url(#hatch)"></circle><path d="M49 9V12M49 28V31M38 20H41M57 20H60" fill="none"></path>')),
 'bulwark': ('0 0 100 60', G % (2.2,
   '<path d="M10 58V24H20V16H30V24H40V16H50V24H60V16H70V24H80V16H90V24V58Z" fill="url(#hatch)"></path>'
   '<path d="M41 58V43Q50 32 59 43V58Z"></path>')),
 'warren': ('0 0 100 60', G % (2.2,
   '<path d="M4 58Q50 14 96 58Z" fill="url(#hatch)"></path>'
   '<ellipse cx="30" cy="49" rx="8" ry="5"></ellipse><ellipse cx="50" cy="38" rx="8" ry="5"></ellipse><ellipse cx="70" cy="49" rx="8" ry="5"></ellipse>'
   '<path d="M27 47Q24 34 28 33Q31 37 30 47ZM33 47Q35 34 39 35Q38 40 34 47Z"></path>'
   '<path d="M47 36Q44 23 48 22Q51 26 50 36ZM53 36Q55 23 59 24Q58 29 54 36Z"></path>'
   '<path d="M67 47Q64 34 68 33Q71 37 70 47ZM73 47Q75 34 79 35Q78 40 74 47Z"></path>')),
 'burrow': ('0 0 100 60', G % (2.2,
   '<path d="M4 46H22M78 46H96" fill="none"></path><ellipse cx="50" cy="46" rx="27" ry="10" fill="url(#xhatch)"></ellipse>'
   '<path d="M50 4V32M39 22L50 33L61 22" fill="none" stroke-width="3.2"></path>')),
 'greening': ('0 0 100 60', G % (2.2,
   '<path d="M4 58H96" fill="none"></path>'
   '<path d="M26 58V36M50 58V24M74 58V36" fill="none"></path>'
   '<path d="M26 44Q14 38 16 30Q28 32 26 44Z" fill="url(#hatch)"></path><path d="M26 40Q38 32 36 26Q26 28 26 40Z"></path>'
   '<path d="M50 34Q36 26 40 16Q52 20 50 34Z" fill="url(#hatch)"></path><path d="M50 30Q64 20 60 12Q48 16 50 30Z"></path>'
   '<path d="M74 44Q62 38 64 30Q76 32 74 44Z"></path><path d="M74 40Q86 32 84 26Q74 28 74 40Z" fill="url(#hatch)"></path>')),
 'stampede': ('0 0 100 60', G % (2.2,
   '<path d="M4 16H30M0 28H22M6 40H26" fill="none" stroke-dasharray="6 4"></path>'
   '<path d="M38 48Q34 38 40 36Q44 40 42 48ZM46 48Q50 38 44 36" fill="url(#hatch)"></path>'
   '<path d="M58 34Q54 24 60 22Q64 26 62 34ZM66 34Q70 24 64 22" fill="url(#hatch)"></path>'
   '<path d="M78 50Q74 40 80 38Q84 42 82 50ZM86 50Q90 40 84 38" fill="url(#hatch)"></path>'
   '<path d="M84 20Q80 10 86 8Q90 12 88 20ZM92 20Q96 10 90 8" fill="url(#hatch)"></path>')),
 'stain': ('0 0 100 60', G % (2.2,
   '<path d="M50 6Q60 16 70 12Q74 26 86 30Q74 38 78 50Q62 46 50 54Q40 44 24 50Q28 36 14 28Q28 24 30 12Q40 16 50 6Z" fill="url(#xhatch)"></path>'
   '<path d="M84 52q-3 5 0 7q3 -2 0 -7z" fill="#000"></path>')),
}
