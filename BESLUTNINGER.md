# Beslutninger og avvik

Avvik fra `KRISTIANIA_SPILLDESIGN_v1.md` noteres her.

## 29. november 2026: Kartet og kommunegrensen (lærer)

**Vedtatt**

- Aker og Kristiania behandles som én kommune i spillet. Alt på kartet styres av spilleren.
- Kartet får flere navngitte strøk, og noen av dem vokser fram i løpet av perioden.
- Ingen egne ytre soner. Kartet stopper omtrent ved Majorstuen, Torshov, Bjølsen og Vålerenga.

**Følger for spilldesignet**

- Avsnitt 6, punkt 3, og avsnitt 9: ytre bydeler utenfor kommunens myndighet og mekanikken for innlemming faller bort.
- Avsnitt 13: tiltaket "innlemming av ytre bydeler" under Demokrati må ut eller erstattes.
- Avsnitt 18: slutteksten bør også si at spillet slår sammen Aker og Kristiania, som historisk var egne kommuner til 1948.

**Forslag fra boten, ikke godkjent**

| Bydel (regneenhet) | Strøk ved start | Strøk som vokser fram |
|---|---|---|
| Vest | Homansbyen | Frogner, Majorstuen, Fagerborg, St. Hanshaugen |
| Sentrum | Kvadraturen, Vika, Hammersborg | |
| Akerselva | Grünerløkka, Sagene | Torshov, Bjølsen |
| Indre øst | Vaterland, Grønland | |
| Øst | Rodeløkka, Kampen, Vålerenga | Tøyen |

- "Ytre vest" og "Ytre øst" heter "Vest" og "Øst" siden de ytre sonene er borte.
- Fordelingen mellom start og vekst er VERIFISER. Bjølsen hadde trehus alt fra 1870-årene, og Frogner, Majorstuen og St. Hanshaugen hadde noe bebyggelse i 1887.

## 29. november 2026: Karttesten

- Byen tegnes som semidetaljerte kvartaler i kode (lærer godkjente). Sju typer: mur, leiegård, trehus, villa, fabrikk, byggetomt og ubebygd.
- Kartet tegnes til et ferdig bilde og tegnes bare på nytt ved zoom, ny periode eller endret vindu. Røyk og navn ligger i et eget lag med 30 oppdateringer i sekundet.
- Veksten i `scripts/bymodell.gd` er en plassholder: rask til periode 6 (1899), treg etterpå. Startandel og sluttandel per strøk i `data/kart.json` er gjettet og VERIFISER.
- Plassering av strøk, parker og landemerker er satt etter øyemål.
- Egne skrifter er ikke lagt inn ennå. Godots standardskrift brukes (avviker fra avsnitt 5.2).
- Webeksport uten tråder, som i Høvdingen. Arbeidsflyten for GitHub Pages er ikke lagt inn ennå.

Slik testes den lokalt: eksporter forhåndsinnstillingen "Web", kjør `powershell -ExecutionPolicy Bypass -File tools\server.ps1` og åpne http://localhost:8087.

## 29. november 2026: Bygging, penger og utseende

**Vedtatt av lærer**

- Spilleren velger selv hvor det bygges, og ser at det reises.
- En enkel pengemekanisme med 1000 kr ved start.

**Valg tatt av boten (kan endres i `data/oppsett.json`)**

- Priser: trehus 80, leiegård 200, fabrikk 300, park 100.
- Inntekt per periode: 150 fast, 40 per fabrikk og 15 per bolig spilleren har bygget. Alle tall er plassholdere.
- Det bygges på ledige tomter, ett kvartal om gangen. Byggingen tar 7 sekunder i sanntid og ingen perioder. Går spilleren til neste periode, står bygget ferdig.
- Bare kroner. Politisk kapital og arbeidskraft (avsnitt 8) er ikke laget, og dette er ikke teknologitreet i avsnitt 13.
- "To år tilbake" er fjernet, siden pengene ikke kan spoles tilbake.
- Gater, torg og tre kirker er lagt til etter øyemål. Gatenes løp og kirkenes plass og utseende er VERIFISER.
- Målingen av ytelse vises med F3.

**Test:** `godot --headless --path . --script tools/selvtest.gd` sjekker penger, bygging og perioder.

## 29. november 2026: Livskvalitet, tilflytting og slum

**Vedtatt av lærer**

- Livskvalitet erstatter helsetallet. Sju forhold veies ulikt av hver samfunnsgruppe.
- Strøkene med tilflytting har en begrenset kapasitet. Bygges det for lite, vokser det fram slum.
- Slum må ryddes for penger før det kan bygges nytt i kvartalet. Det kan skje i samme periode.

**Regler laget av boten** (tallene ligger i `data/`)

- Livskvalitet er et veid geometrisk snitt: 100 x (forhold/100) opphøyd i vekten, ganget sammen.
- Gruppene får tallet de ville hatt om de bodde i strøket. Hvor mange av hver gruppe som bor hvor, er ikke modellert ennå.
- Stemning: lojaliteten følger forskjellen mellom livskvaliteten nå og det gruppen er blitt vant til. Politisk bevissthet, radikalisme og velstand er ikke laget.
- Slum: bor det mer enn 110 prosent av det det er plass til, tar folk de ytterste ledige tomtene. Finnes det ingen, forfaller trehuskvartaler.
- Rydding koster 60 kr. Folkene blir boende i strøket, så plassen må erstattes.
- Private byggherrer dekker 65 til 70 prosent av tilflyttingen fram til krakket og 40 til 50 prosent etter.
- Inntekt: 1 kr per 300 innbyggere utenfor slummen og 40 kr per fabrikk spilleren har bygget. Dette erstatter satsene over.
- Tiltak per strøk: vann og kloakk, sporvei og møtelokale.

**Avvik fra spilldesignet**

- Avsnitt 9 og 12 nevner helse. Den er erstattet. Den skjulte variabelen `mistrivsel` er ikke laget.
- Avsnitt 6, punkt 2: fabrikktilsyn er nasjonalt og derfor ikke et valg. Arbeidsforhold påvirkes av arbeidsmarkedet og møtelokalet.
- Avsnitt 10: kvinner er ikke egen gruppe.

**VERIFISER**

- Alle vekter, grunntall for vann og transport, hvilke strøk som får tilflyttere, tilflyttingstallene og sporveienes løp.
- Folketallet er bare grovt tilpasset: spillet gir rundt 230 000 i 1899 og 250 000 i 1909, mot 227 626 i 1900 og 241 834 i 1910.

**Testboten** (`tools/selvtest.gd`), tilstand i 1911:

| Spiller | Slumkvartaler | Livskvalitet, arbeidere i tilflytterstrøk | Ubrukte kroner |
|---|---|---|---|
| Gjør ingenting | 32 | 34 | 8696 |
| Bygger bare boliger | 5 | 36 | 825 |
| Blander fabrikker, vann og boliger | 11 | 48 | 1309 |

**Kjent svakhet:** I mange strøk skiller det bare noen få poeng mellom gruppene.

## Godlia, Oppsal og Lambertseter

Tas ikke med. De var gårder og landområder i spillperioden. Boligutbyggingen kom senere: Godlia fra omkring første verdenskrig ([Lokalhistoriewiki](https://lokalhistoriewiki.no/wiki/Godlia_(str%C3%B8k))), Lambertseter som drabantby etter 1948 ([SNL](https://snl.no/Lambertseter)). For Oppsal er bare banen i 1926 funnet. Alt er lest som søkesammendrag.
