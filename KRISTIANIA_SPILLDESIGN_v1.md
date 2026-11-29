# Kristiania 1887 til 1911: spilldesign for kodebot

Spill for historie Vg3, modulen "Samfunn og ideologier", Vika videregående skole. Godot 4, 2D med isometrisk (2.5D) bydelsvisning, eksport til nettleser. Spilletid cirka 40 minutter per runde. Elevene spiller en borgermester i Kristiania under industrialiseringen.

Dette dokumentet er et utkast. Lærer (Aras) legger til og endrer underveis. Når dokumentet og koden er uenige, gjelder dokumentet, og avviket noteres i `BESLUTNINGER.md`.

---

## 0. Hvordan boten skal bruke dokumentet

**Boten bygger mekanikk, struktur og grensesnitt. Boten er ikke kilde til historiske fakta.**

- Alle årstall, navn, tall og hendelser i dette dokumentet er arbeidsutkast, ikke verifisert. Det som er merket **VERIFISER** må lærer sjekke før det står i spillet.
- Historisk innhold som boten skriver (hendelsestekster, kildeutdrag, avisomtaler) legges inn med feltet `"verifisert": false`. Spillet skal ha en utviklermodus som viser alle uverifiserte tekster, så lærer kan gå gjennom dem.
- Boten skal aldri finne opp kilder og presentere dem som ekte. Konstruerte tekster (for eksempel et fiktivt brev fra en fabrikkarbeider) merkes tydelig som konstruert i selve spillet, og forklares i kildeboksen.
- Når noe er uklart, velg den enkleste løsningen og skriv valget i `BESLUTNINGER.md`. Ikke bygg ekstra systemer for å være på den sikre siden.

**Om lærerens egne prosjekter.** Det finnes to spill lærer har vært med på å utvikle: *Høvdingen* (vikingtid, Vg2, GitHub: `atur98st-blip/vikingspillAT`) og *Norge 1807 til 1814* (lokalt, `F:\Doks\historie-spill`). Det er lærerens egne prosjekter, og boten har lov til å kopiere kode, datastruktur og designløsninger derfra så mye som den vil. Lærer mener begge har god filosofi og god UX, og vil at dette spillet skal oppleves som i samme familie. Se avsnitt 3.

---

## 1. Spillet i korte trekk

Eleven er byens borgermester med absolutt makt over lokale vedtak (avsnitt 6). Byen vokser raskt fordi arbeidere flytter inn hele tiden. Eleven bestemmer hva kommunen skal bruke penger og kapital på, svarer på hendelser, og står til slutt overfor tre valg i bystyret.

Spillet skal ikke fortelle eleven hva som var "riktig". Det skal la elevene oppleve at samme by ser ulik ut for ulike grupper, at ideologier er svar på konkrete problemer, og at radikalisering kan vokse fram av tilstander uten at noen har valgt den. Stoffet de har gjennomgått: industrialisering og hvorfor Storbritannia, urbanisering, migrasjon, klassesamfunn, psykisk helse, ideologier, radikalisering, nasjonalisme.

**Ingen skoleoppgaver i første fase.** Spillet skal fungere alene. Se avsnitt 19 for det som forberedes til senere.

---

## 2. Rammer og tekniske krav

| Punkt | Krav |
|---|---|
| Motor | Godot 4.7.x, GL Compatibility (som i Høvdingen) |
| Mål | Nettleser (GitHub Pages), kjøres på skolens bærbare med integrert grafikk. Ytelse har prioritet over effekter. |
| Eksport | Samme GitHub Actions-oppsett som i Høvdingen (`.github/workflows/web.yml`). Ta det over uendret, bytt bare navn. |
| Oppløsning | Tegnes for 1600 x 900, `canvas_items`-skalering |
| Språk | Norsk bokmål i alt som vises |
| Innhold | Alt innhold i JSON under `data/`. Lærer skal kunne skrive saker, kilder og grupper uten å røre koden. |
| Konfigurasjon | `ANTALL_PERIODER`, `SAKER_PER_PERIODE`, valgperioder og startverdier ligger i `data/oppsett.json`, ikke som konstanter i kode |
| Lagring | Autolagring ved slutten av hver periode (`user://`). Spillet varer 40 minutter, og en elev som lukker fanen skal kunne fortsette. VERIFISER at `user://` virker i nettleseren på skolens maskiner. |
| Spillogg | Hver periode og hver sak logger tidsbruk, valg og tilstand til en lokal fil. Brukes til å måle om 40 minutter holder (avsnitt 7), og som grunnlag for senere arbeid. |
| Testbot | Høvdingen har en bot som spiller selv (`_bot_spill`, `_autotest`, `_balanse` i `main.gd`). Lag en tilsvarende i en egen fil. Den skal kunne spille 1000 runder og skrive ut fordeling av sluttutfall og hvor ofte ressurser går i null. |

**Kodestruktur.** Høvdingens `main.gd` er én fil på over 3000 linjer. Ikke kopier den som helhet. Løft ut delene du trenger til egne filer, én per vindustype eller system (hendelsesvindu, teknologitre, bystyrevalg, bydelsvisning, topplinje, slutt). Dette spillet har flere systemer enn Høvdingen, og en monolitt blir uhåndterlig.

---

## 3. Gjenbruk fra lærerens egne prosjekter

Les koden i begge prosjektene før du bygger. Tabellen er laget fra dokumentasjon og filoversikt, ikke fra full gjennomlesing av koden.

### Fra Høvdingen (`vikingspillAT`)

| Det som finnes | Bruk her |
|---|---|
| Strukturen med vintre og saker per vinter (`ANTALL_VINTRE`, `SAKER_PER_VINTER`) | Perioder og saker per periode, men som JSON-oppsett |
| Tinget: spillerens støtte mot sakens `motstand`, støtte kan kjøpes med ressurser, en rival kan reise seg (`_vis_tinget`, `_ting_stotte`, `_paavirk`, `_stemmebar`) | Grunnlag for bystyrevalg og for hvordan politisk kapital brukes. Tilpass, ikke kopier. |
| Innovasjonstreet (`data/innovasjoner.json`, `_vis_innovasjoner`, `_inno_node`, `_inno_hindring`, `_inno_paa_vei`, `_inno_tips`) med krav, kostnad, ventetid og forklaring på hvorfor noe er sperret | **Teknologitreet i avsnitt 13.** Lærer ønsker uttrykkelig dette. |
| Hendelser i JSON med `valg`, `resultat`, `effekter`, `flagg` og et `fakta`-felt med kilde og lenker | Samme format som utgangspunkt, utvidet i avsnitt 15 |
| Kart tegnet i kode fra koordinater (`kart.gd`) | Bydelene kan tegnes på samme måte, uten ferdig grafikk |
| Sagaen på slutten, der spilleren får spørsmålet om hvordan fiendene hennes ville fortalt historien | Avisene i avsnitt 18 |
| Verktøytips med utregning (`_make_custom_tooltip`) | Brukes gjennomgående, se avsnitt 5 |
| `samling.cfg` som husker på tvers av spill | Samle sluttutfall fra flere runder |

### Fra Norge 1807 til 1814 (`F:\Doks\historie-spill`)

| Det som finnes | Bruk her |
|---|---|
| `data/samfunn.json`: grupper med bevissthet, `maktvekt`, krav, `preferanser` per tiltak og `velstandsreferanse` | Samfunnsgruppene i avsnitt 10. `preferanser` blir grunnlaget for rådgivernes holdninger i avsnitt 11. |
| `scripts/society_state.gd`: fire tilstander per gruppe (lojalitet, politisk bevissthet, radikalisme, velstand). Radikalisme er kampvilje og regnes ikke som motstand før lojaliteten er under 50. | **Radikaliseringsmotoren.** Dette skillet skal bevares. |
| Flagg i `samfunn.json` med tabell over hvem som vinner og taper, og `automatiske` flagg som slås på av tilstand | Kristianiakrakket, streiker og andre forhold som rammer gruppene ulikt |
| `scripts/triggered_events.gd` og `samfunnskrav.json`: hendelser som utløses av tilstand, med MTTH og betingelser (`all`, `any`, `not`) | Grupper som holdes utenfor kommer til ordføreren av seg selv |
| `scripts/situation_state.gd`: saksforløp i kapitler, fortellermotor som trekker nye saker | Vurder for hovedsakene. Kan bli for tungt. |
| `scripts/consequences.gd`: enkle årsakskjeder fra tilstand til følge | Mønster for at trangboddhet gir sykdom, og så videre |
| Staten ser bare et intervall av virkeligheten (`control_range`) | Rapportert uro vises med usikkerhet. Se avsnitt 17. |
| Hendelsesvindu med konsekvensboks som vises før valget bekreftes (`event_window.gd`), signeringsanimasjon (`document_signature.gd`) | Vurder. Se avsnitt 5. |
| Vedtaksjournalen (`decision_journal.gd`) | Lagres per spill. Forberedelse til fase 2. |
| Utregningene er synlige i verktøytips | Ramma skal være angripelig. Samme prinsipp her. |

**Viktig om tempo.** 1814-spillet har en tur lik én måned, og alle endringstakter (for eksempel at lojalitet nærmer seg målet med 8 prosent av avviket per tur, begrenset til 0,96 poeng) er innstilt for det. Her er en periode to år. Alle takter må regnes om og testes på nytt.

### Det som ikke skal med

- Kartmotoren fra 1814 (shader, høydedata, `map_hud.gd`). Alt for tungt, og ikke testet på skolemaskiner.
- Statskapasitetene (fem stykker), utlandssystemet, hærkvalitet, forsvar og den fulle turrapporten.
- Ikonet "historisk valg". Det signaliserer hva som er riktig svar og gjør spillet til en gjettelek. Se avsnitt 15.
- Alt som har med militær å gjøre.

---

## 4. Slik skal elevene oppleve det

- De skal ha noe å gjøre hele tiden, men ikke bli jaget av tidsfrister.
- De skal oppleve at mange valg er vanskelige uten at spillet sier hva som er riktig.
- Etterpå skal de kunne si at "jeg valgte aldri radikalisme, men den kom likevel".
- Absurde og lekne valg skal få reelle konsekvenser, ikke "game over". En borgermester som bruker alt på ett prosjekt eller nekter å gjøre noe skal få en egen skjebne og en egen omtale i avisene.

---

## 5. UX og UI: ingen KI-preg

Dette er et hardt krav. Elevene kjenner igjen spill som er laget av KI på to sekunder, og da slutter de å ta spillet på alvor. Det gjelder grensesnitt, tekst og kode.

### 5.1 Forbudt

**Tekst i spillet**

- Prikk mellom ord eller ledd (`·`, `•` som skilletegn i en linje, for eksempel "Kristiania · 1889 · Streik"). Bruk komma eller ny linje.
- Tankestrek og lang bindestrek (`—`, `–`) som setningsrytme. Bruk punktum eller komma.
- Undertittel eller slagord under hver overskrift.
- Formuleringer som "Dette er ikke bare X, men Y", tre ledd i rekke, "La oss utforske", "Din reise begynner her", "Velkommen til", utropstegn, og alt som høres ut som en reklametekst.
- Emojier og ikoner som erstatter ord i løpende tekst.
- Forklaring av spillmekanikk inne i fiksjonen ("Dette vil påvirke din politiske kapital"). Det hører hjemme i verktøytips.
- Tekst med nøyaktig samme lengde og oppbygning i hver sak. Noen saker er korte, noen lange.
- Rette anførselstegn skal brukes ("slik"), ikke «slik». (Lærerens standard i undervisningsmateriell.)

**Visuelt**

- Samme avrundede kort (rektangel med skygge, ikon, tittel og én linje tekst) gjentatt i rutenett. Dette er det tydeligste KI-preget.
- Statistikkfliser av lik størrelse på en rad med store tall og små etiketter.
- Fargegradienter, lilla og blå neon, glød, glassmorfisme, runde "piller" på alt, fremdriftsringer.
- Ensartet avstand og lik skriftstørrelse overalt. Varier etter betydning.
- Standard Godot-tema uten egen tilpasning.
- Store tomrom med få elementer midt i. Byen skal være tett.

### 5.2 Retning

Hent inspirasjon fra spill som har dokumentert god informasjonsdesign:

- **Victoria 2 og 3.** Tett topplinje med tall og verktøytips som går flere nivåer dypt. Hendelsesvinduer med egen grafikk rundt. Lister til siden i stedet for kort. Tabeller for tall.
- **Lærerens eget 1814-spill.** Papirflater, ramme av mørkt tre og messing rundt rapporter, hver del med egen ramme, dokumenter som signeres. Les `art/ui/LES_MEG.md` og `scripts/turn_frame.gd`.
- **Høvdingens eget uttrykk.** Varme papirfarger og mørk bakgrunn (`C_BG`, `C_PANEL` i `main.gd`). Tilpass til periodens palett (sot, murstein, gasslys).
- **Tropico.** Borgermesterrollen og en tydelig stemme fra rådgivere, uten at spillet selv blir komisk.
- **Gamle brettspill og kart.** Kartet er et kart, ikke et dashbord.

Prinsipper:

1. **Ulike vinduer for ulike jobber.** Hendelse, tabell, brev, avisside, teknologitre og kart skal se forskjellige ut fordi de er forskjellige ting. Hendelsen er et dokument, ikke et kort.
2. **Tall bor i tabeller og verktøytips**, ikke i store fliser. Skjermen skal først vise det en person ville forstått uten tall: byen, folk, hus, røyk. Tallene er ett lag under.
3. **Verktøytips med utregning.** Alle tall kan holdes over for å se hva som bidrar og hvor mye. Dette er også det som gjør ramma angripelig for elevene.
4. **Egen skrift.** Bruk en serif til brødtekst og en annen til titler og avisutklipp. Skrifttyper bunnes inn i prosjektet (ikke lastes fra nett), med fri lisens.
5. **Dokumenter ser ut som dokumenter.** Et brev er et brev med dato og avsender. En avisomtale har avishode. Konsekvensboks ser ut som en notis.
6. **Lyd og animasjon i små doser.** Pennestrøk ved vedtak, papir som folder seg ut. Ingen partikler, ingen bounce.
7. **Ingen forklarende tekst om hva spillet er.** Startskjermen er rolleinnføringen og kartet.

### 5.3 Test

Før hver milepæl: se på et skjermbilde og spør om det kunne vært et hvilket som helst KI-generert spill. Hvis ja, bygg om. Bytt ut alt som ser ut som en standardmal.

---

## 6. Borgermesteren og absolutt makt

Lærer vil at spilleren skal ha absolutt makt, og at dette balanseres mot realisme. Historisk hadde ordføreren i Kristiania langt mindre alenemakt enn dette (formannskap og bystyre avgjorde mye). VERIFISER nøyaktig hvem som hadde hvilken myndighet i perioden, og om tittelen "borgermester" er riktig. Jeg antar at "ordfører" er den korrekte tittelen, og at "borgermester" er en fiksjonsrolle i spillet. Dette er en bevisst forenkling, og spillet skal si det til slutt (avsnitt 18).

**Foreslått løsning: makt som alltid har en pris.**

- Spilleren avgjør alt lokalt. Ingen avstemning kan nedlegge veto mot et vedtak.
- Vedtak koster **politisk kapital**. Kapitalen kommer fra valgene (avsnitt 14) og fra hendelser.
- Går kapitalen tom, kan spilleren bruke **fullmakt**. Vedtaket går gjennom, men gruppene som taper på det mister lojalitet hardere, og det blir en egen sak i avisene.
- Spilleren kan også velge å ikke gjøre noe. Det koster ingenting direkte, men tilstanden i byen går sin gang.

**Realismen ligger i grensene:**

1. Penger kommer fra skatt, og skatt kommer fra gruppene som har inntekt og stemmerett. Spilleren kan ikke trylle fram penger.
2. Det som er nasjonalt (stemmerettslover, fabrikktilsyn og lignende) kommer som hendelser spilleren må forholde seg til, ikke som valg.
3. Byens grenser er ikke spillerens. Ytre bydeler er delvis utenfor kommunens myndighet (avsnitt 9).
4. Effekten av vedtak er forsinket og kan slå ut ulikt for ulike grupper.

---

## 7. Tid og struktur

| Parameter | Utkast |
|---|---|
| Periode | 12 perioder, to år hver, fra 1887 til 1911. Gir 24 år. VERIFISER at start- og sluttår gir de hendelsene lærer vil ha med (blant annet 1905). |
| Hovedsaker | 4 per periode, til sammen 48 |
| Valg | 3 valg, etter periode 4, 8 og 12 |
| Annet | Teknologitre, lesing av kilder i bydelene, undersøke en bydel, møte rådgiverne |

**Risiko: tiden.** 48 saker på 40 minutter betyr under ett minutt per sak, og da er ikke teknologitre, kilder og kart regnet med. En elev som leser en sak, vurderer tre valg og ser konsekvensen bruker lett 60 til 90 sekunder. Tidsbudsjettet er derfor sannsynligvis for stramt, og det må måles med ekte elever tidlig. Konsekvens for kodingen:

- Spillogg fra første spillbare versjon (avsnitt 2).
- Saker skal ha kort tekst (hovedteksten under cirka 70 ord).
- `SAKER_PER_PERIODE` og `ANTALL_PERIODER` kan justeres uten kodeendring.
- Det kan bli aktuelt å gå ned til 3 hovedsaker per periode, eller å la noen saker være "kjappe" (to valg, ingen rådgivere).

**Sammensetning av de fire sakene.** En periode har 4 hovedsaker, og de trekkes fra tre kilder:

| Type | Hva | Markering |
|---|---|---|
| Historisk | Fast dato, skjer uansett (streik, krakk, stemmerettsendring, unionsoppløsning) | Egen ramme, se avsnitt 15 |
| Utløst | Kommer av tilstanden i byen (trangboddhet, sult, radikalisering, krav fra en gruppe) | Vanlig ramme, med en linje om hva som utløste den |
| Fra rådgiverne | En rådgiver ber om et vedtak som passer hans sak | Vanlig ramme |

En periode har normalt 1 til 2 historiske saker. Resten fylles fra de to andre.

---

## 8. Ressurser

Ikke noe ordentlig budsjett. Ingen utgiftsposter, ingen regnskapsvindu. Spilleren har noen få ressurser og bruker dem på ting.

| Ressurs | Hva det er | Kilde |
|---|---|---|
| Kroner | Kommunens penger. Brukes på tiltak i teknologitreet og på noen saker. | Fast inntekt hver periode, regnet fra skattegrunnlaget (hvor mange i hver gruppe, hvor velstående, hvor mange som har stemmerett). Ikke en simulert økonomi. |
| Politisk kapital | Støtte og velvilje. Brukes til å gå mot flertallet og få ting gjennom uten fullmakt. | Valg, vellykkede saker, noen hendelser |
| Arbeidskraft | Kommunens egne folk og kapasitet. Binder opp prosjekter som tar tid. | Vokser sakte, øker med byen og med noen tiltak |

Antall ressurser holdes lavt med vilje. Hvis det blir flere enn tre, må noe annet fjernes.

---

## 9. Kartet og bydelene

2.5D, isometrisk. Byen er et diorama med bydeler som kan klikkes. Tegnes i kode som i `kart.gd` i Høvdingen (polygoner og blokker), uten ferdig grafikk i første versjon. Når et tiltak bygges, skal det synes: nye hus, vannposter, røyk fra skorsteiner, trikkeskinner. Ikke bruk tid på detaljert grafikk før mekanikken er testet med en klasse.

**Fem bydeler** (utkast, VERIFISER navn og grenser):

| Bydel | Kort karakteristikk | Hovedgrupper |
|---|---|---|
| Sentrum og Vika | Embetsverk, handel, bedre bolig. Vika var også et fattigere strøk som senere ble revet for Rådhuset. VERIFISER. | Embetsmenn, kjøpmenn |
| Indre øst (Grønland og Vaterland) | Billige leiegårder, tett, innflyttere og dagarbeidere | Arbeidere, dagarbeidere |
| Akerselva (Grünerløkka og Sagene) | Fabrikker, arbeiderboliger, vann som energi og kloakk | Industriarbeidere |
| Ytre vest | Nyere villastrøk og leiegårder, borgerskap | Borgerskap, embetsmenn |
| Ytre øst | Utkanten. Rimelig tomt, få tjenester, vokser raskt | Arbeidere, tilflyttere |

**Ytre bydeler og kommunegrensen.** Deler av dem lå utenfor Kristiania (Aker var egen kommune til 1948, og Kristiania innlemmet deler i 1878). VERIFISER. Spillmekanikk: ytre bydeler starter med få tjenester og lav kontroll. Spilleren kan bruke ressurser på å trekke dem inn (innlemming), noe som gir tjenester og skatt, men også ansvar.

Hver bydel har tall for: folketall, boligkapasitet, trangboddhet, vann og kloakk, arbeidsplasser, helse. Hver bydel har egne grupper med egen lojalitet, og egne kilder (avsnitt 16).

---

## 10. Samfunnsgruppene

**Fire til seks grupper, skjevfordelt.** Skjevheten er poenget: hvem som er mange og hvem som har stemmerett er ikke det samme. Utkastet har seks (juster):

| Gruppe | Andel av befolkningen (utkast) | Andel med stemmerett (utkast) |
|---|---|---|
| Arbeidere (fabrikk, industri) | stor | liten |
| Dagarbeidere og tjenestefolk | stor | nesten ingen |
| Håndverkere og småhandlende | middels | middels |
| Kjøpmenn og fabrikkeiere | liten | stor |
| Embetsmenn og akademikere | liten | stor |
| Kvinner på tvers av klasse (valgfri) | halvparten av alle | ingen til 1901 og 1910. VERIFISER. |

Tallene er plassholdere. Lærer leverer reelle tall fra folketellingene (1885, 1900, 1910, VERIFISER tilgjengelighet) og valgstatistikk. Boten skal ikke gjette.

Hver gruppe har fire tilstander fra 1814-spillet: **lojalitet, politisk bevissthet, radikalisme, velstand**, per bydel. Se `society_state.gd`.

**Kanal inn i politikken.** Gruppens stemmeandel sammenlignet med folketall er en egen verdi. Jo større gapet, desto raskere vokser radikalisme når lojaliteten er lav. Gruppene som er utelatt organiserer seg utenfor bystyret (fagforening, avholdslag, aviser, politiske foreninger).

**Stemmerettsendringer** kommer som nasjonale hendelser (avsnitt 6, punkt 2). Utkast til tidspunkt, VERIFISER alle: menn kommunalt 1896 eller 1901, kvinner kommunalt med skattegrense 1901 og uten 1910.

---

## 11. Rådgiverne

Fire rådgivere. Hver tolker en sak ut fra sin ideologi og skriver hva han mener er best for gruppene.

| Rådgiver | Ideologi (utkast) | Naturlig nærmest |
|---|---|---|
| Konservativ | Orden, eiendom, gradvis endring | Embetsmenn, kjøpmenn |
| Liberal | Frihet, folkeopplysning, reformer innenfor systemet | Håndverkere, borgerskap |
| Sosialist | Arbeiderklassens kår, kollektiv handling | Arbeidere, dagarbeidere |
| Kirkelig og moralsk | Avhold, familie, sosial hjelp, moralsk oppdragelse | Spredt, viktig blant tjenestefolk og småborgerskap |

Den fjerde er et åpent spørsmål. Alternativ: en teknisk fagmann (stadsingeniør eller lege) som snakker om forhold, ikke ideologi. Lærer avgjør.

**Slik virker det:**

- For hver hovedsak gir hver rådgiver en kort anbefaling med begrunnelse, og sier hvilke grupper han mener vinner.
- **Rådgiveren har en egen ideologisk vekting av gruppene.** Bygg på `preferanser` i `samfunn.json` fra 1814, men la det være per rådgiver, ikke per gruppe.
- **Rådgiverne kan ta feil etter sine egne mål.** Det virkelige utfallet beregnes av simuleringen, ikke av rådgiverens påstand. Spilleren kan se forskjellen i verktøytipset og i etterpåklokskapen i avisene. Dette er det som gjør rammen angripelig.
- Tekstene skrives for hånd og med personlighet. Ikke bruk malbaserte setninger. Boten kan beregne hvem som anbefaler hvilket valg, men teksten skal være skrevet.
- Rådgivernes innflytelse følger bystyrevalget (avsnitt 14). Den som er sterkest i bystyret har lavere kostnad i politisk kapital når spilleren følger ham.

**Tekstmengde.** 48 saker ganger 4 rådgivere er cirka 190 korte tekster. Boten lager strukturen og plassholdere. Lærer eller en fagkollega skriver teksten til de viktigste sakene først. Rådgivere kommenterer ikke alle sakene.

---

## 12. Migrasjon

Folk strømmer inn hele tiden. Spilleren bestemmer ikke om de kommer, men hvor, og hva de møter.

```
tilstrømning_totalt = grunnnivå(periode) x konjunktur (fra hendelser, f.eks. lavere etter krakk)

for hver bydel:
    tiltrekning = arbeidsplasser_nær
                + ledig_boligkapasitet x vekt
                - leienivå x vekt
                + (tjenester ikke tiltrekker ytre bydeler like mye)

folk fordeles i forhold til tiltrekning (myk fordeling, ikke alt til én)
```

- Når en bydel er full, vokser trangboddheten, og det slår ut i helse, lojalitet og mistrivsel.
- Tiltak flytter folk: arbeiderboliger, vann og kloakk, trikk til ytre øst, ny fabrikk.
- Når arbeidsløsheten er høy og tilstanden dårlig, kan folk også reise ut ("Amerika"). Det er en utgang, ikke et nederlag. Vises som tall og som en hendelse.
- Hvor folk bosetter seg gir ulikhet mellom bydeler (østkant og vestkant). Det skal vises i kart og tall, ikke forklares.
- **Psykisk helse** vises ikke som egen måler. Bruk en skjult variabel (`mistrivsel`) som bare viser seg i hendelser, kilder og tekst (drikk, asyl, selvmord kan nevnes forsiktig og saklig, ikke grafisk). Dette er et bevisst valg om hvordan stoffet skal behandles. Lærer kan endre det.

---

## 13. Teknologitreet (kommunale tiltak)

Tatt fra Høvdingens innovasjonstre. Spilleren velger en node, kommunen bruker kroner, politisk kapital og arbeidskraft, og tiltaket tar et antall perioder. Noder har krav (andre noder, bydel, nivå på noe), og spillet forklarer hvorfor en node er sperret.

Kostnadene er av alle tre slag, med ulik tyngde per node. Eksempel:

| Node | Kroner | Politisk kapital | Arbeidskraft | Perioder |
|---|---|---|---|---|
| Oppgrader vann og kloakk, indre by | høy | lav | høy | 2 |
| Kloakk i indre øst | middels | middels | høy | 2 |
| Byggeforskrifter | lav | høy | lav | 1 |
| Kommunale arbeiderboliger | høy | høy | middels | 3 |

Tallene er plassholdere. Boten balanserer med testboten.

**Områder og eksempler** (VERIFISER alle institusjoner og årstall før de står i spillet):

| Område | Eksempler |
|---|---|
| Vann og kloakk | Vannledninger, kloakknett, renseløsninger, offentlige brønner og vaskehus |
| Bolig | Byggeforskrifter, tomtekjøp, arbeiderboliger, reguleringsplan for ytre øst |
| Helse | Offentlig lege og vaksine, badeanstalt, hjelp til tuberkuløse, sykehus |
| Sosial og skole | Folkeskole, fattigvesen, arbeidsformidling, barnehjem |
| Samferdsel | Hesteskyssporvei til elektrisk trikk, nye broer, gass og elektrisitet |
| Arbeid | Tilsyn med fabrikker, arbeidstid, forsamlingslokale |
| Demokrati | Åpne bystyremøter, pressetribune, innlemming av ytre bydeler |

Noder skal slå forskjellig ut for ulike grupper. Verktøytipset viser hvem som vinner og hvem som taper, med samme tabellformat som flaggene i 1814-spillet.

---

## 14. Bystyret og valget

Tre valg: etter periode 4, 8 og 12. Dette er en forenkling. Historisk var det kommunevalg hvert tredje år. VERIFISER.

- Gruppene har stemmerett i ulik grad (avsnitt 10). Valgresultatet kommer fra stemmeandel, oppslutning, valgdeltakelse (følger bevissthet og radikalisme) og hvordan gruppene har det.
- Partiene tilsvarer rådgivernes ideologier. VERIFISER partilandskapet i Kristiania i hvert valgår.
- Resultatet gir **politisk kapital** for de neste fire periodene, og avgjør hvilken rådgiver som er sterkest.
- Valget er ikke en avstemning om borgermesteren. Det er et speil som viser hva dine vedtak har gjort med oppslutningen.
- Valgvinduet skal vise et resultat spilleren kan lese som et partikart, med fordeling av stemmer og mandater. Bruk stemmebaren fra Høvdingens ting som utgangspunkt.

---

## 15. Saker og hendelser

**Format.** Utvid Høvdingens `hendelser.json`.

```json
{
  "id": "fyrstikkstreik_1889",
  "type": "historisk",
  "dato": "1889-06",
  "tittel": "...",
  "tekst": "...",
  "bydel": "akerselva",
  "valg": [
    {
      "tekst": "...",
      "kost": {"kroner": 0, "kapital": 5, "arbeidskraft": 0},
      "gruppe_effekter": [{"gruppe": "arbeidere", "lojalitet": -8, "radikalisme": 6}],
      "flagg": [],
      "raadgivere": {
        "konservativ": {"tekst": "...", "gagner": ["kjopmenn"]}
      },
      "resultat": "..."
    }
  ],
  "fakta": {"tittel": "...", "tekst": "...", "kilde": "...", "lenker": []},
  "etterpaa": "Hva som faktisk skjedde, vist ETTER at valget er tatt",
  "verifisert": false
}
```

Felt for utløste saker: `trigger` og `mtth` etter mønster fra `samfunnskrav.json` i 1814.

**Historisk markør.** Historiske hendelser skal være umiddelbart gjenkjennelige, som i Victoria 2 der hendelser fra virkeligheten har en egen grafisk ramme.

- Egen ramme rundt vinduet: avishode eller offisielt brevhode med sted og dato ("Kristiania, juni 1889"), et mørkere papir og en synlig stempling.
- Utløste saker har en vanlig, enklere ramme og en linje som sier hva som utløste dem ("Kom av uro i Akerselva").
- Eleven skal alltid kunne se om en hendelse skjedde i historien eller kom av hennes egen by.

**Ikke merk det historiske valget.** Ikke noe ikon eller tegn ved det valget som historien tok. Hvis eleven får vite det, skal det komme etter valget, i feltet `etterpaa`, uten å kalle noe "riktig" eller "galt". Hvorfor: elevene slutter å investere når de merker at det finnes et fasitsvar læreren allerede kjenner.

**Valg i hendelser skal være uavklarte.** Der kildene tillater flere forsvarlige valg, skal alle valg ha reelle fordeler og kostnader. Ingen valg skal være åpenbart dårligst.

**Konsekvenser.** Etter at et valg er klikket, vis følgene i en boks før det bekreftes (som i `event_window.gd` i 1814). Vedtak bekreftes med en liten signeringsanimasjon. Vurder om det gir verdi eller bare tid. 40 minutter er knapt.

**Kandidater til historiske hendelser** (alt VERIFISER, boten skal ikke skrive dem uten lærers godkjenning):

- Arbeiderpartiet stiftes (1887, Arendal) og LO (1899)
- Fyrstikkarbeiderskenes streik (1889)
- Lov om tilsyn med fabrikker (1892)
- Elektrisk trikk (1894)
- Kristianiakrakket og eiendomskrisen (1899)
- Arbeidsgiverforening og store konflikter (rundt 1900)
- Stemmerettsendringer (avsnitt 10)
- Unionsoppløsningen og nasjonal stemning (1905)
- Tuberkulose og boligforhold, og bevegelser for avhold og for hygiene
- Kunst og litteratur som viser byen (for eksempel Krohg og Hamsun)

---

## 16. Kilder i hver bydel

Hver bydel har 4 til 6 kilder som spilleren kan lese. De er frivillige, gir ingen poeng, og er ikke knyttet til oppgaver i første fase.

- Kildene åpnes ved å "oppsøke" bydelen eller ved at noe i bydelen er bygget eller har skjedd.
- Variasjon: folketellinger, avisomtaler, skjønnlitteratur, fotografier, brev, offentlige rapporter, statistikk.
- Hver kilde har kilde, dato, type og en kort kommentar om hva den er (og hva den ikke viser). Samme format som `fakta` i Høvdingen.
- Kildene skal være ekte, og lærer leverer eller godkjenner dem. Boten bygger visningen og lager plassholdere.
- Rettigheter: sjekk at bilder og tekst er fri bruk. Eksempler på mulig fritt materiale (VERIFISER alt): fotografier av Anders Beer Wilse, tekster av forfattere døde for mer enn 70 år siden, folketellinger fra Digitalarkivet, kommunale rapporter. Bruk korte utdrag, ikke hele tekster.
- Konstruerte kilder (for eksempel et brev fra en fiktiv fabrikkarbeider) er lov, men skal merkes "konstruert av spillutvikleren, bygger på ..." i selve kildeboksen.

Én kilde i spillet bør handle om hvordan ordførerens makt egentlig var (avsnitt 6), slik at eleven kan lese seg til hva spillet har forenklet.

---

## 17. Radikalisering som utfall

Ingen måler heter "radikalisering". Den vokser av tilstand, slik i 1814-spillet:

- Lav lojalitet, høy politisk bevissthet og stort gap mellom befolkningsandel og stemmeandel gir økt radikalisme i en gruppe i en bydel.
- Radikalisme er kampvilje. Den blir først "motstand" når lojaliteten også er lav. Dette skillet skal bevares.
- Utløst av tilstand kommer saker som krav fra grupper, organisering, streik, demonstrasjon, nye aviser og foreninger.
- Rapportert uro vises som et intervall (som kontrollintervallet i 1814), fordi borgermesteren bare kjenner til det han får vite. Dashbordet måler det som kommunen oppfatter som uro, og det er en posisjon: en streik er "uro" for noen og "organisering" for andre.
- Spilleren kan møte krav med innrømmelse, tiltak, utsettelse eller avvisning. Ingen av dem er riktig.
- Nasjonalisme kommer inn som en felles stemning rundt 1905, som gruppene og rådgiverne tolker ulikt. Lag den som et flagg, ikke et eget system.
- Spillet viser aldri "du ble radikalisert" eller "du løste radikalisering". Epilogen viser forløpet.

---

## 18. Slutten

Etter periode 12 følger en epilog, ikke en poengsum.

- **Tre aviser** (utkast: konservativ, liberal og arbeiderbevegelsens avis, VERIFISER hvilke som er best å bruke og deres linje) gir hver sin vurdering av borgermesterens periode. Samme periode, tre dommer. Idé hentet fra sagaen i Høvdingen.
- En tidslinje over viktige valg og hva som skjedde i bydelene: over streken hendelsen, under streken hvem som tapte og hvem som fikk stemme. Dette passer til tidslinjeprosjektet i faget.
- En setning som sier rett ut at spillet ga borgermesteren mer makt enn en ordfører hadde, og hvorfor.
- Spillerens spesielle utfall (leken eller absurd spilling) får egne tekster.
- Resultatet lagres i `samling.cfg` så eleven kan se tidligere runder.

Tekstene i epilogen skrives for hånd. Boten bygger valgfunksjon og tilstandsavhengige fragmenter etter lærers manus.

---

## 19. Fase 2 (ikke bygg nå)

Ikke implementer skoleoppgaver eller vurdering. Men forbered dette ved å gjøre følgende:

- Spillog og vedtaksjournal (avsnitt 2) skal ha et rent format som senere kan brukes som grunnlag for en sammenligning i klassen.
- Reglene (utregninger, vekter, rådgiveres preferanser) skal ligge i JSON og kunne vises i klartekst, slik at elevene senere kan kritisere modellen.
- Lag en skjult "lærerside" som viser hva spillet regnet som uro og hvorfor.

---

## 20. Åpne spørsmål (lærer avgjør)

1. Tidsbudsjettet: 12 x 4 saker på 40 minutter er sannsynligvis for stramt. Test før mer innhold skrives.
2. Tittelen "borgermester" eller "ordfører".
3. Fjerde rådgiver.
4. Skal kvinner være egen gruppe?
5. Stemmeretts-årstall, valgperiodenes lengde og partiene (alt VERIFISER).
6. Hvor langt skal historiske kilder på nett lenkes, versus bare vises i spillet?
7. Hvem på kollegiet fagfellevurderer innholdet før elevene får det?

---

## 21. Byggerekkefølge

1. **Skjelett.** Nytt prosjekt fra Høvdingens oppsett (web-eksport, tema, JSON-lasting). Kartet med fem bydeler som klikkbare flater. Topplinje med tre ressurser og verktøytips. Én periode, to saker. Spillogg.
2. **Samfunnsmodellen.** Seks grupper, fire tilstander, én flaggtabell, én utløst sak (krav fra en gruppe). Testbot.
3. **Migrasjon og bydelstall.** Tilstrømning, trangboddhet, helse.
4. **Teknologitreet.** Ti noder, krav, sperrer, tid, forklaring.
5. **Rådgivere og saker.** Format, visning, 12 plassholder-saker med riktig struktur.
6. **Bystyret og valget.** Ett valg, resultat, kapital, rådgiverstyrke.
7. **Historisk ramme og kilder.** Egen visning, kilder per bydel.
8. **Slutt og aviser.**
9. **Tidstest med elever.** Mål, kutt, juster.
10. **Utseende.** Først nå. Gå gjennom avsnitt 5.3 for hver skjerm.

**Akseptkriterier første spillbare versjon:** én hel periode kan spilles fra start til slutt i nettleser på en skolemaskin, uten feilmeldinger, med spillogg, og uten at et eneste vindu ser ut som en KI-mal.
