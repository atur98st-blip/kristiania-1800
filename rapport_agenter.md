Det er 9 elevprofiler, 40–100 frø hver. I tillegg er det to måter å redde på fra tilstanden rett etter første varsel: en grådig redningsspiller som ser 1–2 perioder fram, og en enkel redning som bruker alle pengene på fabrikker og så på slumrydding. Kjør med --redning=1|billig, --forvarsel=35 og --overstyr.

Forbehold: Andre endret samfunn.gd (01:30 og 02:10), innovasjon.gd (02:02) og hendelser_*.json mens jeg testet. Hver tabell i rapporten er kjørt med samme kode samtidig. En delvis omkjøring med 02:10-koden ga samme bilde.

(1) Ødelegger i morgen

Man kan tape i siste periode. 1911 kan bli tapsår når varselet kom i 1909: 14 av 450 runder (3 %), 7 av 50 for "favoritt". Alle tallendringer som gjør spiralen tregere, flytter flere tap til 1911 (opptil 23 av 450). Det må løses i koden. Forslag: ikke tap ved skiftet til 1911, vis heller "fullført, men på randen".
Varselet kommer for sent til å gi en reell sjanse. Ved varselet er uroen allerede 47–53 (grensen er 45), og den stiger 16–20 per periode (opptil 30).
Gjør eleven ingenting, overlever 0 av 74.
Enkel redning lykkes 51 av 74, men bare hos dem som har 2 000 kr eller mer igjen.
Eleven som har brukt pengene underveis (pynt, ~640 kr), reddes 1 av 18 ganger.
Med 5 000 kr ekstra kunne alle 28 testede tilstander reddes. Spiralen er altså ikke umulig å snu, men den er dyr.

(2) Viktig balanse og glede

Ingen taper før 1897. Tidligste tap er 1903, så klasserommet får nok spilletid.
Nesten umulig å tape hvis man sprer pengene. "Bruker alt straks", "følger lappen", "kjøper innovasjoner i trerekkefølge" og "sparer" vinner 96–100 %.
Å bare kjøpe innovasjoner og aldri røre kartet vinner 17 av 17, med uro rundt 2. Det er dominant og kjedelig.
Lappen ("Det største problemet") virker: 100 % seier, men med 3 600 kr ubrukt.
De som taper, taper forutsigbart:
Bygger bare i favorittstrøket: 84 % tap.
Bygger bare parker: 0 av 48 seire.
Bare 1 handling per periode: 0 av 11 seire.
Én spak redder alt: fabrikker, gjerne i Frogner og Majorstuen. De var 132 av rundt 200 kjøp hos den grådige redningsspilleren. Arbeidsledighet virker tre steder i modellen samtidig.
Hva som gjør spiralen seig (samfunn.gd:190–195):
Radikalismen vokser 10–20 per periode når lojaliteten er under 50, men faller bare 2–5 per periode, og bare når lojaliteten er over 50.
Bevisstheten bare øker.
Forventningen spiser opp forbedringer med 25 % per periode.
Streik gir kjøpmennene −7 i lojalitet hver periode, og det fører til mistillit.
Krakket i 1901 får sysselsettingen ned fra 0,93 til 0,87.
Ingen perioder uten noe å gjøre: alle hadde alltid minst 8 ting de hadde råd til. Men favoritt, rask og lappen samler opp 3 000–4 000 kr, og spillet sier ikke fra.

(3) Forslag med tall (7 profiler × 40 frø, --overstyr)

vD: samfunn.json stemning.radikal_vekst 0.55 → 0.40 og stemning.radikal_fall 0.3 → 0.6.
Seier for alle profiler: 74 → 82 %. Favoritt: 8 → 42 %.
Økningen ved varselet går ned fra rundt 20 til rundt 14 per periode, og radikalismen kan synke etter en redning.
Profilene som sprer pengene, vinner fortsatt 100 %.
Tap i 1911: 9 → 11. Ta den derfor bare inn sammen med 1911-endringen over.
Prøvd og ikke anbefalt:
tempo 0.5 → 0.4: ingen virkning.
bevissthet_per_periode 1.5 → 0.75 og bevissthet_slum 20 → 10: ingen virkning, og flere tap i 1911.
radikal_vekst 0.40 alene: flere tap i 1911 (17).
Kodeforslag med størst virkning: et forvarsel når uroen er minst 35 eller tilliten under 39. Testet med --forvarsel=35: enkel redning lykkes da 81 % (mot 71 %), og uroen stiger 11 per periode i stedet for 20. Med vD i tillegg: 87 %.
Også: si fra om ubrukte penger når kassa er over 1 500 kr og uroen stiger.