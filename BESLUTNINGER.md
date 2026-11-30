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

## 29. november 2026: Flyt, konsekvenser og samfunnsoversikt

**Ønsket av lærer**

- Jevn zoom og flytting av kartet.
- Spillet skal ha konsekvenser, og det skal gå an å tape.
- En oversikt over samfunnsgruppene med god brukervennlighet, mye visualisering og bilder.

**Kartet**

- Byen tegnes nå som ferdige trekantnett delt i belter. Zoom og flytting endrer bare kameraet.
- Målt på utviklingsmaskinen (RX 7800 XT): 0,5 ms per bilde i snitt og 4,6 ms på det tregeste under zoom og flytting. Periodeskifte bygger om på 22 til 24 ms, mot 170 til 310 ms per ny tegning før. Flyten i nettleser og på svakere maskiner er ikke målt.
- Mål selv med `godot -- --maaling=1`.

**Konsekvenser** (tall i `data/samfunn.json`)

- Hver gruppe har lojalitet, politisk bevissthet og radikalisme for hele byen. Dette erstatter stemningen per strøk.
- Hendelser: streik, sykdom, formuer som flytter og utreise til Amerika.
- Tap: uro minst 45 eller bystyrets tillit under 34 to periodeskifter på rad. Første gang gis et varsel.
- Uroen vises som et intervall (spilldesignet avsnitt 17).

**Avvik fra spilldesignet**

- Avsnitt 4 sier at valg skal få konsekvenser, ikke "game over". Lærer har bedt om at det skal gå an å tape. Tapet vises som en egen side med forløpet, men spillet avsluttes.
- Valgene i avsnitt 14 er ikke bygget. Mistillit kommer fra tilliten, ikke fra et valg.
- Avsnitt 10: andelene og stemmerettsandelene er plassholdere laget ut fra ordene stor, middels og liten. De MÅ erstattes.
- Avsnitt 18: tekstene på sluttsiden er foreløpige og skal skrives av lærer. De tre avisene er ikke laget.

**Bilder**

- Fem egne tegninger i `art/grupper/`. De er ikke kontrollert mot kilder om klesdrakt.
- Bildene fra 1814-spillet er ikke brukt, siden de viser 1807. Ledetekster for 1890 ligger i `art/grupper/LES_MEG.md`.

**Testboten** (`tools/selvtest.gd`)

| Spiller | Utfall |
|---|---|
| Gjør ingenting | Opprør 1903 |
| Bygger bare boliger | Opprør 1905 |
| Pynter bare i vest | Opprør 1903 |
| Bygger bare fabrikker | Klarer seg til 1911, men med mange slumkvartaler |
| Blander tiltak | Klarer seg til 1911 |

## 29. november 2026: Innovasjonstreet

**Ønsket av lærer**

- Et tre som i Høvdingen med Bygg, Transport, Infrastruktur og to kategorier til, med krav på tvers.
- Hver innovasjon har et ekte bilde fra nett.
- Det som krever en innovasjon, kan ikke bygges før den er tatt i bruk.

**Valg tatt av boten** (alt ligger i `data/innovasjoner.json`)

- De to andre kategoriene er Helse og Skole og samfunn. Fem kategorier med fire trinn hver.
- Prisen er bare kroner. Trinn 1 virker straks, resten fra neste periode.
- Krav på tvers: forstadsbane krever elektrisk sporvei og arbeiderboliger. Moderne leiegårder krever vann og avløp. Hagebyer krever elektrisk sporvei. Elektrisk sporvei krever elektrisitetsverk. Badeanstalter krever vann og avløp. Kamp mot tuberkulose krever byggeforskrifter. Sykehus krever elektrisitetsverk.
- Låst fra start: vann og kloakk, sporvei, møtelokale, arbeiderbolig og hageby.
- Ny hendelse: bybrann i tette trehusstrøk så lenge byen ikke har brannvesen.
- Utbygd politivesen demper uroen, men senker lojaliteten hos arbeidere og dagarbeidere.

**Bildene**

- Hentet fra Wikimedia Commons med fri lisens. Opphav og lisens står i `art/innovasjoner/KREDITERING.md` og under bildet i spillet.
- Flere er nyere fotografier av gamle bygninger, to er malerier av Christian Krohg, og noen bilder er fra etter spillperioden. Bildetekstene sier dette.

**Avvik fra spilldesignet**

- Avsnitt 13: politisk kapital og arbeidskraft brukes ikke. Kostnaden er bare kroner.

**VERIFISER**

- Alle tekster, priser, virkninger og krav. Rekkefølgen er ikke historisk.
- At bildene viser det bildeteksten sier. Opplysningene er hentet fra Commons.

**Testboten:** gjør ingenting gir opprør 1903, bare pynt i vest 1905, bare boliger 1909. Bare fabrikker og en blandet spiller klarer seg til 1911.

## 30. november 2026: Faktavindu, byggepanel, lapp på kartet og Codex-arbeidet

**Ønsket av lærer**

- Når en innovasjon tas i bruk, åpnes et vindu med overskrift, bilde og tekst om hva, hvorfor, hvordan og når.
- Byggepanelet fyller høyre side med ruter: bilde, navn og pris.
- Opplysningene om strøket står i en lapp festet til strøket på kartet.
- Det som er relevant fra Codex (`codex-isolert`) flettes inn.

**Faktatekstene** (`data/innovasjonsfakta.json`)

- Skrevet av boten ut fra SNL, Store medisinske leksikon, Wikipedia, Lokalhistoriewiki og Oslo byleksikon, uten direkte sitater. Kildene står nederst i teksten. VERIFISER alle.
- Svakest belagt: brolegging, brannvesen, leger i strøkene og arbeidsformidling.
- Flere ting fantes før 1887 (hestesporvei fra 1875, brannvesen fra 1861, vannverk og bygningslov). Tekstene sier det. I spillet står innovasjonen for en utbygging.

**Realisme og balanse**

- Teknikk som ikke fantes ennå, har et tidligste år: elektrisitetsverk 1891 (Norges første vannkraftverk) og hagebyer 1899 (Howards bok 1898). Elektrisk sporvei og forstadsbane følger av kravene.
- Fabrikker ga for mye: testspilleren som bare bygde fabrikker, klarte seg til 1911 med 36 slumkvartaler. Endret: inntekt per fabrikk 40 til 25, arbeidsforholdene blir dårligere med mange fabrikker i nærheten, slum teller mer for dem som bor der (65 til 110), og all slum i byen gir nå et trekk for alle grupper (smittefare).
- Testboten etter endringen: gjør ingenting gir opprør 1903, bare boliger opprør 1905, bare pynt i vest opprør 1903, bare fabrikker mistillit 1911, blandet spiller klarer seg.

**Fra Codex**

- Tatt inn: ikonmenyen til venstre, kartlagsknappene under kartet, saksregisteret med saker, vedtak og kilder, signaturen ved vedtak og de to hendelseslistene.
- Codex sitt sidefelt er erstattet av byggepanelet og lappen. Saken i strøket vises nå i lappen.
- Menyvalget Codex kalte Tiltak heter Innovasjoner.
- Mappa `codex-isolert` er ikke slettet. Godot hopper over den.

## 30. november 2026: Balanse og QA før første klasse

Se `QA_BALANSE.md` for funn, alle tallendringer og målinger.

- Lærer ba om balansetesting med mange agenter. Spillet kunne vinnes for 350 kr uten å bruke kartet. Nå virker innovasjonenes byomfattende bonuser bare fullt i strøk der kommunen har bygget eller innført tiltak.
- Ett felles varsel for opprør og mistillit. Ingen taper ved overgangen til 1911. Det er lagt til et forvarsel.
- Valg i saker kan nå ha `effekt` (kroner, lojalitet, bevissthet). Tallene for de 11 sakene er satt av boten for spillets skyld og er ikke historiske. VERIFISER at fortegnene gir mening.
- Sluttsiden har tre aviser og egne titler for spillestiler. Avisnavnene er VERIFISER.
- Avvik fra spilldesignet: avsnitt 2 krever autolagring. Den er fortsatt ikke laget. Nettleseren advarer før fanen lukkes.

## 30. november 2026: Hvem bor hvor, valg og politisk kapital

**Ønsket av lærer**

- Mer dybde. Lærer valgte to forslag fra boten: at gruppene bor i bestemte strøk og flytter, og valg med politisk kapital.
- En kort visning av årstallet når en periode er over.

**Hvem bor hvor** (`scripts/bosetting.gd`, `data/bosetting.json`)

- Hvert strøk har et antall av hver gruppe. Startfordelingen er den gamle fordelingen per bydel i `samfunn.json`.
- Husleien i strøket stiger med boligstandard, luft, grønt, transport og andelen rike naboer. Kommunale arbeiderboliger teller som lav standard i husleien.
- Hver periode flytter 30 prosent av hver gruppe etter hvor de har det best og har råd til å bo. Summene holdes ved like, så ingen forsvinner. Tilflyttere er mest arbeidsfolk.
- Følger: pynt med parker og sporvei i vest presser arbeidsfolk østover. Gruppenes livskvalitet, slum og arbeidsreiser regnes nå etter hvor de faktisk bor.
- Synlig i spillet: husleie og endring i andel i lappen, kartlaget Husleie, andelen i gruppekartlagene og en setning i notisen når mange arbeidsfolk flytter ut.

**Valg og politisk kapital** (`scripts/politikk.gd`, `data/valg.json`)

- Tre partier: Høyre, Venstre og Arbeiderpartiet. Valg i 1895, 1903 og 1911. Bystyret har 84 mandater.
- Gruppene stemmer etter fast støtte, men radikalisme flytter stemmer til Arbeiderpartiet. Valgdeltakelsen følger bevisstheten.
- Stemmeretten utvides i 1901 og 1911. Lojaliteten til arbeiderne teller da mye mer i bystyrets tillit.
- Politisk kapital: 8 ved start, 1 per periode og 0 til 14 etter valg, avhengig av tilliten. Taket er 30.
- Ti vedtak er omstridt, blant dem byggeforskrifter, arbeiderboliger, forsamlingshus, åpne bystyremøter og politi. De koster kapital etter hvor stor del av bystyret som er imot. Mangler kapitalen, går vedtaket gjennom med fullmakt, og velgerne til partiene som var imot, blir mindre lojale.
- Synlig i spillet: kapital i topplinjen med bystyret i verktøytipset, kostnad og fullmakt på knapper og ruter, valgresultat med mandatstripe i notisen, bystyret og fullmakter på sluttsiden, og en ny tittel, "Fullmaktsborgermesteren".

**Årstall**

- Når en periode er over, vises det nye året stort over kartet i under ett sekund. Deretter kommer notisen.

**Avvik fra spilldesignet**

- Avsnitt 14: partiene er ikke knyttet til rådgivere, fordi rådgiverne ikke er laget. Valgene er hvert åttende år, ikke hvert tredje.
- Avsnitt 6: fullmakt gir ingen egen avisomtale ennå, bare lojalitetstap og en tittel på sluttsiden.

**VERIFISER**

- Alt i `valg.json`: mandater, partienes støtte, hvem som var imot hva, og årene og omfanget for stemmerettsendringene.
- Alt i `bosetting.json`: betalingsevne, husleievekter og flyttetakt er spilltall.

**Test:** `godot --headless --path . --script tools/bosetting_test.gd`

## Godlia, Oppsal og Lambertseter

Tas ikke med. De var gårder og landområder i spillperioden. Boligutbyggingen kom senere: Godlia fra omkring første verdenskrig ([Lokalhistoriewiki](https://lokalhistoriewiki.no/wiki/Godlia_(str%C3%B8k))), Lambertseter som drabantby etter 1948 ([SNL](https://snl.no/Lambertseter)). For Oppsal er bare banen i 1926 funnet. Alt er lest som søkesammendrag.
