# QA og balanse, 30. november 2026

Natt til 30. november testet åtte agenter spillet parallelt, med hver sin oppgave: exploit, elevprofiler, økonomi, innovasjoner, kode, saker, UX og statistikk. Statistikkagenten ble stoppet av brukergrensen før den rakk å levere en rapport. Til sammen ble det spilt flere tusen runder med balanseboten. Her står det de fant, hva som er endret, og hva som gjenstår. De fullstendige rapportene fra agentene lå i en midlertidig mappe og er ikke tatt vare på. Det viktigste fra dem står her.

## Verktøy

| Fil | Bruk |
|---|---|
| `tools/balanse.gd` | Balanseboten. 16 faste strategier og 5 typer tilfeldige elever. Skriver én JSON-linje per runde. `--overstyr=fil.json` endrer tall uten å røre datafilene (se `Bymodell.overstyring`). |
| `tools/balanse_rapport.py` | Oppsummerer utdataene: vinn%, tapsår, maks uro, min. tillit, slum og ubrukte penger. |
| `tools/agenter/*.gd` | Agentenes egne roboter: exploit-søk, elevprofiler og redningsforsøk, marginalanalyse og saksflyt. De tas ikke med i webeksporten. |
| `tools/selvtest.gd` | Sjekker nå også at billige sett uten kart taper, og at ingen taper ved overgangen til 1911. |

```
godot --headless --path . --script tools/balanse.gd -- --strategi=alle --antall=25 --ut=ut.jsonl
python tools/balanse_rapport.py ut.jsonl
```

## Hovedfunn før endringene

1. **Spillet kunne vinnes for 350 kr og uten kartet.** Med byggeforskrifter og folkeskole i 1887, og ellers ingenting, holdt spilleren ut til 1911. Grunnen er at innovasjonenes bonuser virket fullt i hele byen, mens bygg og tiltak i ett strøk ga lite per krone.
2. **Å bare kjøpe innovasjoner slo godt spill.** Strategien endte med uro 0 og tillit 66, mot 55 for den gjennomtenkte spilleren.
3. **Tilfeldig klikking vant 90–100 %.** Bare elever som sparte mye, tapte.
4. **Varselet kunne danses rundt.** Fikk spilleren først varsel for mistillit og så for opprør, telte det ikke som to på rad. Spilleren kunne også tape ved overgangen til 1911 etter å ha spilt nesten hele timen.
5. **Varselet kom for sent.** Når det kom, var uroen allerede over grensen og steg 16–20 per periode. Bare de som hadde over 2 000 kr igjen, klarte å redde seg.
6. **Valgene i sakene virket ikke.** Ingen kode leste hva eleven valgte. 1905 kom som 15 kort på rad, rundt 1 250 ord. To perioder hadde ingen saker, fordi saker i partallsår kom en periode for sent.
7. **Synlige feil:** årstall som "1889.0", "Foreløpig tekst." på sluttsiden og prikk som skilletegn. Det fantes ingen innføring, ingen vei tilbake til sluttsiden og ingen beskyttelse mot F5 eller lukket fane.
8. **Politiet økte ofte uroen** fordi arbeiderne ble sintere, men verktøytipset viste ikke lojalitetsendringene.

Selve simuleringen hadde ingen regnefeil. 30 tilfeldige runder ga ingen verdier utenfor 0–100, ingen negative kroner og ingen NaN. De tre eksisterende testene gikk uten feil.

## Endringer i koden

| Hva | Fil |
|---|---|
| Innovasjonenes bonuser til hele byen virker fullt bare i strøk der kommunen har bygget eller innført tiltak. Ellers virker 40 %. Styres av `innovasjonsrekkevidde` i `livskvalitet.json`. | `livskvalitet.gd` |
| Ett felles varsel. Er byen i fare to periodeskifter på rad, er det slutt, også om faren har byttet. | `samfunn.gd` `sjekk_tap` |
| Ingen taper ved overgangen til 1911. Sluttsiden viser i stedet "1911, i siste liten". | `samfunn.gd`, `sluttvindu.gd`, `bymodell.gd` `paa_randen` |
| Forvarsel når uroen er minst 35 eller tilliten under 39 (`forvarsel` i `samfunn.json`). | `samfunn.gd` |
| Varselteksten sier hva eleven kan gjøre, og hvilken gruppe som trekker ned. | `samfunn.gd` |
| Valgene i sakene får et `effekt`-felt med kroner, lojalitet per gruppe og bevissthet. Lojaliteten legges i et vedtaksminne som blekner 40 % per periode og vises i utregningen av lojaliteten. 22 valg i 11 saker har fått effekt. | `hendelsesregister.gd`, `samfunn.gd`, `hendelser_*.json` |
| Sakene kommer i perioden året hører til, så ingen periode er tom. | `hendelsesregister.gd` |
| Kort med bare ett valg arkiveres med ett klikk. Har en sak bare én oppfølging, åpnes den med en gang, så 1905 går raskere. | `saksmappe.gd` |
| Innføringsbrev før første periode. | `main.gd` `_vis_innforing` |
| Notisen viser endringen i tillit og meldt uro. Den sier også fra om ubrukte penger når byen er i fare. | `main.gd` `_vis_notis` |
| Sperre mot dobbeltklikk på Neste periode. Når spillet er slutt, blir knappen "Se slutten". | `main.gd` |
| Sluttsiden har tre avisdommer, egne titler for spillestiler ("Gnieren i rådhuset", "Fabrikkbyen", "Parkbyen", "Borgermesteren uten murskje", "Den trygge hånd") og setningen om ordførermakt og Aker. Den passer nå på 1600 x 900. | `sluttvindu.gd` |
| Årstall uten ".0". Prikk, utropstegn, ellipse og tankestrek er fjernet. | `hendelsesregister.gd`, `saksmappe.gd`, `faremaaler.gd`, `innovasjonsfakta.json` |
| Lojalitetsendringer vises i virkningslisten for innovasjonene. Teksten sier hvor bonusene virker. | `innovasjon.gd` |
| Ryddet tomt bygges før andre tomter. Modellen sjekker om spillet er slutt før tiltak og rydding. | `bymodell.gd` |
| Advarsel i nettleseren før fanen lukkes eller lastes på nytt (`html/head_include`). `tools/` og `codex-isolert/` er utelatt fra eksporten. | `export_presets.cfg` |
| Snarveiene står i menyen. Merketallet på saksmenyen er større. | `main.gd`, `ikonmenyknapp.gd` |

## Endringer i tall

| Fil | Nøkkel | Gammel | Ny | Hvorfor |
|---|---|---|---|---|
| samfunn.json | tap.tillit_grense | 34 | 37 | Billige sett uten kart overlevde på 35–37. |
| samfunn.json | stemning.radikal_vekst | 0.55 | 0.40 | Spiralen gikk for fort til at varselet ga en sjanse. |
| samfunn.json | stemning.radikal_fall | 0.3 | 0.6 | Radikalismen kan synke igjen etter en redning. |
| oppsett.json | tiltak vann | 250, +30 | 175, +40 | Tiltak i strøkene var 3–9 ganger svakere per krone enn innovasjonene. |
| oppsett.json | tiltak sporvei | 200, +25 | 140, +30 | Samme grunn |
| oppsett.json | tiltak møtelokale | 120, +20 | 90, +25 | Samme grunn |
| oppsett.json | arbeiderbolig | 180 | 230 | Den var bedre og billigere enn leiegård. |
| oppsett.json | hageby (bygg) | 260 | 200 | Den kom for sent til å bli brukt. |
| innovasjoner.json | byggeforskrifter | 150, bolig +3 | 200, bolig +2, kjøpmenn −2 | Det eneste rene må-ha-kjøpet. Nå med en kostnad. |
| innovasjoner.json | brolegging | 150, transport +6 | 200, +3, sporvei +5 | Virkningen flyttes til tiltak. |
| innovasjoner.json | vann og avløp | vann +4 i hele byen | vann +6 der tiltaket er innført | Samme grunn |
| innovasjoner.json | badeanstalter | 200, vann +7 | 300, +3, vanntiltak +6 | Beste kjøp per krone |
| innovasjoner.json | folkeskole | forhold +4, lojalitet +2 | +2, møtelokale +4, lojalitet +1 | Del av 750-kronersettet |
| innovasjoner.json | arbeidsformidling | arbeid +6 | +2, møtelokale +6 | Samme grunn |
| innovasjoner.json | åpne bystyremøter | radikal 0.7, lojalitet +3 alle | 0.85, kjøpmenn −3, embetsmenn −2 | Det var et rent kjøp. Nå er det et dilemma. |
| innovasjoner.json | politi | uro 0.8, arbeidere −4 | 0.7, −3 | Hjelper i en by som styres greit, og slår tilbake i en by som er i ferd med å kollapse. |
| innovasjoner.json | sykehus | lojalitet +3 alle | +1 | Flat velgerlojalitet bar spill uten bygging. |
| innovasjoner.json | leiegårder, tuberkulose, elektrisitetsverk, elektrisk sporvei, forstadsbane | | lavere bonuser for hele byen | Trinn 3–4 skal ikke bære alene. |
| innovasjoner.json | hageby | krever elektrisk sporvei, 400 kr | krever hestesporvei, 300 kr | Ble kjøpt i 0–1 % av rundene. |
| livskvalitet.json | innovasjonsrekkevidde | (fantes ikke) | grunn 0.4, full ved 3 | Kartet skal bety noe. |

## Resultat etter endringene

`balanse.gd`, 16 faste strategier og 25 runder per tilfeldig type (125 tilfeldige runder):

| Strategi | Før | Etter |
|---|---|---|
| ingenting | tap 1903 | tap 1903 |
| bare pynt i vest | tap 1905 | tap 1903 |
| 350 kr i innovasjoner, så ingenting (`billig_inno`) | vinner | **tap 1903** |
| skole- og samfunnskjeden (`samfunn_kjede`) | vinner | **tap 1903** |
| ingenting før varselet (`reaktiv_inno`) | vinner | **tap 1903** |
| bare innovasjoner, alle 20 | vinner, tillit 55–66 | vinner, tillit 41 (får tittelen "Borgermesteren uten murskje") |
| blandet, boliger, fabrikker, rydder, sparsom | vinner | vinner |
| tilfeldig / ivrig / bygger | 100 / 100 / 100 % | 96 / 100 / 100 % |
| tilfeldig forsiktig (sparer mye) | 80 % | 60 % |
| vektet tilfeldig | 93 % | 92 % |

Ingen tap før 1903, så klassen får minst 8 perioder å spille.

En strengere rekkevidde (grunn 0.25) fikk heller ikke `bare_innovasjoner` til å tape, men senket vektet tilfeldig til 80 %. Den ble derfor forkastet. Den som bruker alle pengene på reformer og ikke bygger, kan klare seg, men får en egen sluttekst.

## Gjenstår (lærer avgjør)

- **Lagring finnes ikke.** Nettleseren advarer før fanen lukkes, men en Chromebook som går i dvale, eller en krasj, gjør at eleven må starte i 1887. Si fra til elevene. Ekte lagring tar 1–2 timer.
- **Tempo:** Alle sakene tar trolig over 40 minutter. 1905-kjeden er raskere nå, men er fortsatt 15 kort. Den bør slås sammen til 5–6 kort med tekst skrevet av lærer.
- **`rogstad_1911` kan aldri leses**, fordi sluttsiden kommer først.
- **Sakstekstene:** "I ditt spill" står 27 ganger, og flere steder forklarer teksten mekanikken. 8 hovedtekster er over 70 ord. Det brukes ulike navn på det samme (vann og kloakk eller vann og avløp, møtelokale eller forsamlingshus).
- **VERIFISER:** avisnavnene og avisenes linje på sluttsiden (Morgenbladet, Dagbladet, Social-Demokraten). Tallene i sakenes `effekt` er spilltall, ikke historie.
- **Systemskrifter** i saksdokumentene finnes trolig ikke på web. Dokumentpreget blir svakere. Ikke sjekket i nettleser på skolemaskin.
- Statistikkagentens følsomhetsanalyse (hvilke av de 15 knottene som betyr mest) ble ikke fullført.
