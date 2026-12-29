# Nõuded: Mustangimaa
Status: SIGNED_OFF · Version: 7 · Sign-off decision ID: 48E2A556-CA7A-4A5A-99F5-C62F26B390F9
Web interface: no

Muudatus nõuete versioonis 7: menüünupud töötavad tavalise hiireklõpsuga, mängus on juhtimise leht ja lapsevanem saab valida resolutsiooni ning muud graafika osad ise (otsused 2EC0C0D0 ja 3BCCB4F2). Uued on FR-037, FR-038 ja FR-039; täpsustatud on FR-026 AC-3, FR-029 AC-1, FR-032 AC-5, FR-034 (sissejuhatus ja AC-4), FR-036 (ekraanide loetelu) ja NFR-008. Kolm valmis graafikataset, lapsevanema värav, mängu reeglid, helifailid, salvestatud mängijad ja kinnitamise pildid (NFR-015) ei muutu.

Muudatus nõuete versioonis 6: kõndides keerab vaade sujuvalt tegelaskuju selja taha ja hobuste mälumine kostab lähedal valjemini kui kaugel (otsus 15D43604). Uued on FR-004 AC-4 kuni AC-8 ning FR-020 AC-8 ja AC-9; täpsustatud on FR-020 AC-2. Mängu reeglid, tekstid, ettelugemise hääled, helifailid, ratsutamise vaade, salvestused ja kinnitamise pildid (NFR-015) ei muutu. FR-032 AC-7 ja NFR-008 kehtivad muutmata ka pöörduva vaatega.

Muudatus nõuete versioonis 5: kasutajaliides saab kinnitatud näidise 1 („õhuline“) välimuse ja sünteesitud helid asendatakse päris salvestistega (otsused 6D28A27E, 22C737C4 ja A167B358). Uued on FR-036, FR-020 AC-5 kuni AC-7 ja FR-026 AC-6; täpsustatud on NFR-015 (kolm menüüpilti juures, helide kuulamine). Mängu reeglid, tekstid, ettelugemise hääled ja salvestused ei muutu.
Kinnitatud liidese näidis: `.factory/requirements/naidis/liides.png`; selle värvid, ümarused ja mõõdud on failis `naidis/liides.html` (klass „a“; klassid „b“ ja „c“ on tagasi lükatud näidised).

Muudatus nõuete versioonis 4: FR-020 AC-3 ütleb nüüd, millal hobune on närviline: siis, kui ta keeldub tõkke ees (otsus B0A096A6). Muu ei muutu.

Muudatus nõuete versioonis 3: mängumootori väikesed uuendused avaldatakse automaatselt ja kasutaja kontrollib välimust ja kiirust pärast (otsus FAAFEA1A); parandatakse lamava hobuse tagajalad, blondid juuksed ja ratsaniku asend hüppes (otsus 70E6C204). Uued on FR-030 AC-8, FR-031 AC-6 ja FR-031 AC-7; täpsustatud on NFR-001, NFR-008 ja NFR-015. Muu ei muutu.

Muudatus nõuete versioonis 2: mängu kastidest tehtud graafika asendatakse kinnitatud näidise välimusega (otsused E21AF9A8, 9F71269A ja C0EBC65D). Uued nõuded on FR-030 kuni FR-035, NFR-015 ja SEC-008; täpsustatud on A-06, A-07, A-11, A-12, FR-026 AC-3, NFR-001, NFR-008 ja NFR-011. Mängu reeglid, tekstid, hääled ja salvestused ei muutu. „Esimene versioon“ tähendab allpool mängu esimest väljalaset, mida ei ole veel avaldatud.
Kinnitatud näidise pildid: `.factory/requirements/naidis/` (talu, sadul, hype, portree, karvad).

Mustangimaa esimene versioon (etapp 1 „Mängitav tuum“ mängu koondkirjeldusest). Allikas: `.factory/requirements/SOURCE-koondkirjeldus.md` (koondkirjeldus rev 20).
Nõuete märksõnad (Priority, Persona, Area, Given/When/Then) on inglise keeles, sest testid ja tööriistad loevad neid; sisu on eesti keeles.

## 1. Probleem ja eesmärgid (Problem & goals)
Lapsed tahavad mängida hobusemängu, kus saab hobuste eest hoolitseda ja nendega tõkkeid hüpata. Vanem tahab, et mäng oleks lapsesõbralik, eestikeelne, ilma interneti, reklaami ja ostudeta ning õpetaks mängu sees vanusele sobivat arvutamist. Mäng peab töötama Windowsi arvutis ilma paigalduseta ja olema koos salvestustega teise arvutisse viidav.

- G-1: 3–6-aastane laps saab mängida ilma lugemisoskuseta: kõik on piltidega ja ette loetud.
- G-2: Arvutamine on mängu osa (aediku uks avaneb õige vastusega) ja raskus kohandub lapse edenemisele.
- G-3: Laps ei kaota kunagi päriselt: vead annavad uue katse ja julgustuse, mitte karistuse.
- G-4: Mäng on üks kaasaskantav exe-fail; mängu kausta saab koos edenemisega teise arvutisse kopeerida.
- G-5: Esimene versioon on mängitav tuum, millele hilisemad etapid (taltsutamine, turg, suur maailm, vanemate rühmade majandus) lisanduvad.
- G-6: Mäng näeb välja loomulähedane nagu kinnitatud näidis: hobune, ratsanik, talu ja loodus on päris mudelid, mitte kastid.

## 2. Kasutajad (Users / personas)
- **Väike laps (3–6 a)**: põhirühm. Ei loe või alles õpib lugema. Kasutab hiirt ja mõnda klahvi, vajab ettelugemist, suuri nuppe ja palju abi.
- **Koolilaps (7–12 a)**: loeb, tahab rohkem ise juhtida ja raskemaid ülesandeid. Kasutab klaviatuuri või mängupulti.
- **Noor (13+)**: tahab täpset juhtimist ja keerulisemaid arvutusi (protsendid, kasum, võrrandid).
- **Lapsevanem**: käivitab mängu esimest korda, loob vajadusel profiilid, muudab seadeid, kustutab profiile, viib mängu teise arvutisse.

## 3. Eeldused (Assumptions)
| ID | Eeldus | Kindlus | Mõju | Kinnitanud |
|---|---|---|---|---|
| A-01 | Linnukesed koondkirjelduse jaotises „Sinu otsust vajavad küsimused“ tähendavad, et kasutaja nõustub dokumendis pakutud vastustega (Mustangimaa nimi, mitmikmäng ühes arvutis hiljem, Android hiljem, võluhobused lõpus, vanim rühm 13+). | keskmine | kõrge | „Sinu eest otsustatud“, ülevaatusel |
| A-02 | Esimene versioon katab koondkirjelduse etapi 1 („Mängitav tuum“); etapid 2–4 tulevad hilisemates versioonides. | keskmine | kõrge | „Sinu eest otsustatud“, ülevaatusel |
| A-03 | Mängu mängitakse ühes Windows 10/11 x64 kodu- või sülearvutis; võrguühendust pole vaja ega kasutata. | kõrge | kõrge | idee ja vestlus |
| A-04 | Mäng tehakse Godot 4 mootoriga (GDScript), mis ekspordib 3D-mängu üheks exe-failiks; koondkirjeldus soovitab seda. | kõrge | kõrge | koondkirjeldus |
| A-05 | Profiili nimi on lapse eesnimi või hüüdnimi ehk lapse isikuandmed; need jäävad ainult sellesse arvutisse. | kõrge | keskmine | koondkirjeldus („mäng ei kogu andmeid“) |
| A-06 | Vabalitsentsiga (CC0) 3D-hobusemudel on olemas ja selle välimus on kasutaja kinnitatud. Mudelil on sammu, galopi, galopihüppe, seismise ja söömise animatsioonid. Traavi ja lamamise animatsiooni ei ole: need tehakse projektis sama mudeli luustikuga. Hobune on lähedalt nurgeline ning lakk ja saba on lihtsad. Ratsanik on vähendatud täiskasvanu mudel, sest lapse mudelit ei ole. Tasulisi varusid ei osteta. | kõrge | kõrge | kasutaja, näidise kinnitamisel (C0EBC65D) |
| A-07 | Eestikeelne kõnesüntees (TartuNLP) annab ettelugemiseks piisava kvaliteedi. Häälte litsents on CC BY-NC-SA 4.0 (mitteäriline), mäng jääb tasuta ja kasutaja on võtnud riski, et ükski leht ei kinnita kirjalikult loodud heli levitamise õigust. | kõrge | keskmine | kasutaja (389EC9B3) |
| A-08 | Avatud litsentsiga kirjatähtede (käekirja) font, milles on õ, ä, ö, ü, š, ž, on olemas. | keskmine | madal | arhitektuuri otsus (ADR) |
| A-09 | Valmis exe avaldatakse projekti GitHubi Releases lehel, kust vanem selle alla laadib. | keskmine | keskmine | ülevaatusel |
| A-10 | Mängijaid on korraga üks; ühes arvutis on kuni 4 profiili. | kõrge | keskmine | koondkirjeldus |
| A-11 | Kasutaja kinnitas välimuse viie seisva pildi järgi. Liikumist (samm, traav, galopp, hüpe) ta veel hinnanud ei ole; seda hindab ta välimuse kinnitamisel (NFR-015). | kõrge | kõrge | kasutaja otsuse sisu (C0EBC65D) |
| A-12 | Näidis andis kasutaja arvutis (Ryzen 5 5500U, integreeritud Radeon, 1920 × 1080) talus 41, sõidul 41, lähivaates 46 ja hüppel 26 kaadrit sekundis. Hüppe vaade vajab kiirendamist; tase „madal“ joonistab vähem, seega eeldatakse, et 30 on sellel tasemel saavutatav. | keskmine | kõrge | mõõdetakse NFR-008 võrdlusstseeniga |
| A-13 | Vaate pööramise kiirus (FR-004 AC-4) ja mälumise kaugused (FR-020 AC-8) on lapsele meeldivad. Arvud on valitud talu mõõtude järgi (talli ees on hobused 5 m, aedikus 15 m, väljakul üle 40 m kaugusel) ja neid ei ole veel lapsega proovitud. | keskmine | keskmine | kasutaja, mängu proovimisel |
| A-14 | Mängumootori kasutatav joonistusviis (gl_compatibility) oskab 3D-pilti joonistada ka ekraanist suuremana (FR-039, 125 % ja 150 %). Kasutaja arvutis on tase „kõrge“ mõõdetud 64–80 kaadrit sekundis, seega on paremaks pildiks varu. | keskmine | madal | arendaja, esimese asjana; kui ei oska, jäävad need kaks valikut ära ja kasutajale öeldakse seda |

## 4. Funktsionaalsed nõuded (Functional requirements)
Mõisted: **mänguaeg** on aeg, mil mäng on avatud ja ei ole pausil; **vanuserühmad** on „3–4“, „5–6“, „7–9“, „10–12“ ja „13+“; „väikesed“ tähendab rühmi 3–4 ja 5–6; **lihtkuju** on ühevärviline kast, silinder, kera või muu mängumootori valmis põhikujund.

### FR-001 Profiili valimine käivitamisel
Priority: must · Persona: Väike laps, Koolilaps · Area: Mängu käivitamine ja profiilid
Mängu käivitamisel valib mängija oma profiili pildi järgi ja jätkab sealt, kus pooleli jäi.
- AC-1: **Given** salvestuskaustas pole ühtegi profiili **When** mäng käivitub **Then** avaneb otse uue profiili loomine (FR-002).
- AC-2: **Given** salvestuskaustas on 1–4 profiili **When** mäng käivitub **Then** algusekraanil on iga profiil oma pildi ja nimega ning nupp „Uus mängija“ (kui profiile on alla 4).
- AC-3: **Given** profiil, mille viimane asukoht oli tall ja valitud hobune „Tuisk“ **When** mängija valib selle profiili **Then** mäng avaneb tallis, valitud on „Tuisk“ ja hobuste ribad on samad, mis salvestamisel.
- AC-4: **Given** profiile on 4 **When** algusekraan on avatud **Then** nuppu „Uus mängija“ ei ole ning ekraanil (ja ette loetuna) on teade, et lapsevanem saab seadetes mõne profiili kustutada.

### FR-002 Uue profiili loomine
Priority: must · Persona: Väike laps, Lapsevanem · Area: Mängu käivitamine ja profiilid
Uue profiili loomisel tehakse järjest valikud: nimi, pilt (poiss või tüdruk ja nägu), vanuserühm, tähetüüp, ettelugemine.
- AC-1: **Given** nime väli **When** sisestatakse 1–20 märki, mis on tähed (sh õ, ä, ö, ü, š, ž), tühik või sidekriips **Then** nimi võetakse vastu; tühi nimi, üle 20 märgi või muud märgid lükatakse tagasi sõbraliku selgitusega.
- AC-2: **Given** olemas on profiil „Mari“ **When** uue profiili nimeks sisestatakse „mari“ **Then** nime ei võeta vastu ja kuvatakse (ja loetakse ette), et see nimi on juba olemas.
- AC-3: **Given** pildi valik **When** ekraan avaneb **Then** saab valida poisi või tüdruku ja vähemalt 8 eelnevalt tehtud näo vahel (nahavärv ja juuksed erinevad); valitud pilt on profiili pilt algusekraanil.
- AC-4: **Given** vanuserühma valik **When** ekraan avaneb **Then** saab valida ühe viiest vanuserühmast ja iga valik on näidatud ka pildiga.
- AC-5: **Given** valitud vanuserühm on 3–4 või 5–6 **When** jõutakse ettelugemise valikuni **Then** ettelugemine on vaikimisi sees; rühmades 7–9, 10–12 ja 13+ on see vaikimisi väljas.
- AC-6: **Given** kõik valikud on tehtud **When** mängija kinnitab **Then** profiilifail luuakse salvestuskausta ja mäng algab kodutalus (FR-005).

### FR-003 Tähetüüp
Priority: must · Persona: Väike laps, Koolilaps · Area: Mängu käivitamine ja profiilid
Kõik mängu tekstid kuvatakse profiili tähetüübiga: SUURED TRÜKITÄHED, väikesed trükitähed või kirjatähed.
- AC-1: **Given** profiili tähetüüp on „SUURED TRÜKITÄHED“ **When** kuvatakse ükskõik milline mängu tekst (nupud, ülesanded, teated) **Then** tekst on suurtähtedes, sh Õ, Ä, Ö, Ü, Š, Ž.
- AC-2: **Given** profiili tähetüüp on „väikesed trükitähed“ **When** kuvatakse tekst **Then** tekst on tavalises suur- ja väiketähtede kirjas trükifondiga.
- AC-3: **Given** profiili tähetüüp on „kirjatähed“ **When** kuvatakse tekst **Then** kasutatakse käekirjafonti ja fondis on olemas kõik mängu tekstides kasutatud tähed (kontroll: iga tekstifaili märk on fondis olemas).
- AC-4: **Given** lapsevanem muudab tähetüüpi seadetes **When** seaded suletakse **Then** kõik tekstid kuvatakse kohe uue tähetüübiga ja valik on profiilis salvestatud.

### FR-004 Kodutalu ja liikumine
Priority: must · Persona: Väike laps, Koolilaps · Area: Kodutalu, hobused ja hoolitsemine
Kodutalus on tall (2 boksi), aedik väravaga, treeningväljak ja niit. Mängija tegelaskuju liigub talus ise; väikestel on lisaks pildimenüü „Kuhu lähme?“.
- AC-1: **Given** mängija on talus **When** ta kasutab nooleklahve, WASD-klahve või mängupulti **Then** tegelaskuju liigub ja kaamera järgneb talle kolmanda isiku vaates.
- AC-2: **Given** profiili vanuserühm on 3–4 või 5–6 **When** mängija valib pildimenüüst „Kuhu lähme?“ koha (tall, aedik, väljak, niit) **Then** tegelaskuju jõuab sinna ilma muu juhtimiseta.
- AC-3: **Given** mängija on talus **When** ta kõnnib vastu hoonet, aeda või muud takistust **Then** ta ei pääse sellest läbi ega kuku maailmast välja.
- AC-4: **Given** tegelaskuju kõnnib vabal maal ühes suunas, mis erineb vaate suunast **When** ta kõnnib edasi **Then** vaade keerab sujuvalt tema selja taha: 90° pöörde korral on vaate ja kõndimise suuna vahe 1,5 sekundi pärast kuni 10°, ümberpöördel (180°) 2,5 sekundi pärast kuni 10°. Vaade pöördub kuni 120° sekundis, pöördekiirus muutub kuni 10° sekundis iga 1/60 sekundi kohta (algus ja lõpp on pehmed), pööratakse lühemat teed pidi (180° korral alati sama külje kaudu), pöörde ajal külge ei vahetata ja kõndimise suunast ei minda mööda üle 2°.
- AC-5: **Given** vaade on mis tahes suunas, ka poolel pöördel **When** mängija vajutab üles, vasakule, paremale või alla (nool, WASD, ristnupp või juhtkang) **Then** tegelaskuju hakkab kõndima selles suunas, mis on vajutamise hetkel ekraanil vastavalt ette, vasakule, paremale või vaataja poole (±10°); kahe klahviga kõnnib ta nende vahel viltu.
- AC-6: **Given** mängija hoiab sama klahvi või samu klahve all vabal maal 5 sekundit **When** vaade samal ajal pöördub **Then** kõndimise suund maailmas ei muutu (kuni 2°) ja tegelaskuju ei hakka ringi käima. Uus suund võetakse hetke vaate järgi alles siis, kui all olevad klahvid muutuvad või juhtkang pöördub üle 20° sellest asendist, milles suund võeti.
- AC-7: **Given** vaade pöördub **When** mängija laseb klahvid lahti või mäng peatub (paus, küsimus, seaded) **Then** pööre lõpeb hiljemalt 0,5 sekundi pärast ja vaade püsib samas suunas, kuni tegelaskuju uuesti kõnnib. Kui tegelaskuju kõnnib ühest kohast teise (nt õuelt aedikusse), siis vaate suund kohavahetuse pärast ei muutu.
- AC-8: **Given** mängija valib koha nupuga („Kuhu lähme?“ või hobuse viimine käekõrval) **When** teekond kestab **Then** tegelaskuju jõuab kohale nagu enne, juhtimiseta, ja vaade pöördub tema selja taha AC-4 pöördekiiruse piirides; kui pika tee keskosa jäetakse vahele, on vaade pärast seda kohe tema selja taga. Kohale jõudes on vaade hiljemalt 2 sekundi pärast sama suunaga nagu versioonis 5 (põhja poole), tegelaskuju selja taga. Profiili avamisel ning pärast ratsutamist ja hoolitsemist algab vaade kohe seisva tegelaskuju selja tagant, ilma lennuta.

### FR-005 Algushobused: poni ja hobune
Priority: must · Persona: Väike laps, Koolilaps · Area: Kodutalu, hobused ja hoolitsemine
Uus profiil saab kaks hobust: ühe poni ja ühe hobuse, kumbki oma boksis nimesildiga. Laps paneb neile nime ja valib karvavärvi.
- AC-1: **Given** uus profiil **When** mäng algab esimest korda **Then** tallis on poni ja hobune ning mäng palub kummalegi nime (pakkudes valmis nime, nt „Tuisk“, mille saab ühe vajutusega võtta).
- AC-2: **Given** hobuse nimetamine **When** sisestatakse 1–20 tähte, tühikut või sidekriipsu **Then** nimi kuvatakse boksi nimesildil ja hobuse ribade juures; muu sisend lükatakse tagasi nagu FR-002 AC-1.
- AC-3: **Given** karvavärvi valik **When** ekraan avaneb **Then** saab valida vähemalt 6 päris hobusevärvi vahel (vähemalt kõrb, raudjas, hallik, kõrvik, must ja valge), värvi nimi kuvatakse ja loetakse ette ning valitud värv on hobuse 3D-mudelil näha.
- AC-4: **Given** hobusel on nimi ja värv **When** mängija lõpetab mängu ja jätkab hiljem **Then** nimi ja värv on samad.

### FR-006 Hobuse viis riba
Priority: must · Persona: Väike laps, Koolilaps · Area: Kodutalu, hobused ja hoolitsemine
Valitud hobuse viis riba (kõht täis, janu, energia, puhtus, tuju) on alati ekraani nurgas näha. Iga riba väärtus on 0–100.
- AC-1: **Given** hobune on valitud **When** mängija on talus või ratsutab **Then** ekraani nurgas on viis riba, igaühel oma pilt (heinapall, veeämber, välk, hari, naerunägu), nii et riba saab ära tunda ka ilma värvita.
- AC-2: **Given** kõik ribad on 100 **When** möödub 20 minutit mänguaega ilma hoolitsemise ja ratsutamiseta **Then** ükski riba ei ole langenud alla 25.
- AC-3: **Given** hobune ratsutab **When** möödub 1 minut mänguaega **Then** energia ja puhtus langevad rohkem kui sama aja jooksul tallis seistes.
- AC-4: **Given** mäng on suletud **When** mäng avatakse uuesti **Then** ribad on samad, mis sulgemisel (suletud mängu ajal ribad ei lange).
- AC-5: **Given** kõht täis, janu, energia või puhtus on alla 25 **When** möödub kuni 5 sekundit **Then** hobune annab märku (hirnub või turtsub ja vaatab vastava asja poole, näiteks küna) ja riba pilt vilgub aeglaselt (kuni 1 kord sekundis).
- AC-6: **Given** vähemalt üks neljast teisest ribast on alla 25 **When** möödub 1 minut mänguaega **Then** tuju langeb; kui kõik teised ribad on üle 50, tuju ei lange.

### FR-007 Hoolitsemistegevused
Priority: must · Persona: Väike laps, Koolilaps · Area: Kodutalu, hobused ja hoolitsemine
Hobust saab harjata, lakka ja saba kammida, kabju puhastada, toita ja joota. Iga tegevus on lühike hiire, klahvi või mängupuldiga tehtav liigutus.
- AC-1: **Given** hobuse puhtus on 40 **When** mängija harjab hobust lõpuni **Then** puhtus tõuseb vähemalt 20 võrra, kuid mitte üle 100, ja hobune näitab rahulolu (pea alla, rahulik turtsumine).
- AC-2: **Given** hobune on tallis **When** mängija kammib lakka ja saba lõpuni **Then** puhtus ja tuju tõusevad.
- AC-3: **Given** hobune on tallis **When** mängija puhastab kõik neli kapja **Then** puhtus tõuseb.
- AC-4: **Given** janu on 30 **When** mängija täidab joogiämbri **Then** janu tõuseb vähemalt 40 võrra (kuni 100).
- AC-5: **Given** profiili vanuserühm on 3–4 või 5–6 **When** tegevus on pooleli **Then** tegevust ei saa valesti teha: iga liigutus hobuse kohal viib tegevust edasi.

### FR-008 Toit, maiused ja mõõdukus
Priority: must · Persona: Väike laps, Koolilaps · Area: Kodutalu, hobused ja hoolitsemine
Toidud on hein ja kaer (põhitoit) ning maiused porgand, õun, leivakoorik, suhkrutükk ja kaalikas. Esimeses versioonis on toit tasuta. Mäng õpetab mõõdukust.
- AC-1: **Given** kõht täis on 30 **When** mängija annab heina või kaera **Then** kõht täis tõuseb vähemalt 30 võrra (kuni 100).
- AC-2: **Given** hobune on tallis **When** mängija annab maiuse **Then** tuju tõuseb ja hobune näitab rõõmu.
- AC-3: **Given** hobune on 10 mänguminuti jooksul saanud 3 maiust **When** mängija annab neljanda maiuse **Then** hobusel tekib kõhuvalu: ta heidab puhkama, mäng ütleb sõbralikult, et liiga palju maiust teeb kõhu haigeks, ja ratsutada ei saa 3 mänguminutit.
- AC-4: **Given** hobusel on kõhuvalu **When** 3 mänguminutit on möödas **Then** hobune on terve, ratsutada saab uuesti ja ükski riba ei ole kõhuvalu tõttu jäädavalt langenud.

### FR-009 Aediku uks avaneb arvutusülesandega
Priority: must · Persona: Väike laps, Koolilaps, Noor · Area: Arvutamine
Kui mängija viib hobuse aedikust treeningväljakule või niidule, on aediku uksel lukk, mis avaneb profiili praeguse arvutusastme ülesande õige vastusega.
- AC-1: **Given** mängija läheb hobusega aediku väravale **When** värav avaneb lähemaks vaatamiseks **Then** kuvatakse (ja ettelugemise korral loetakse ette) üks ülesanne profiili praegusest arvutusastmest (FR-010).
- AC-2: **Given** ülesanne on ekraanil **When** mängija vastab õigesti **Then** värav avaneb, mängija saab häälega kiituse ja hobusega saab edasi minna.
- AC-3: **Given** ülesanne on ekraanil **When** mingi aeg möödub vastamata **Then** ülesannet ei katkestata (ajapiirangut ei ole).
- AC-4: **Given** ülesande vastamise aken **When** profiili vanuserühm on 3–4 või 5–6 **Then** vastatakse kolme pildilise vastusevariandi seast (kirjutada ei ole vaja); rühmades 7–9, 10–12 ja 13+ kirjutatakse arv numbriklahvidega või valitakse nelja variandi seast.

### FR-010 Ülesanded vanuserühmiti ja arvutusastmed
Priority: must · Persona: Väike laps, Koolilaps, Noor · Area: Arvutamine
Igal vanuserühmal on järjestatud arvutusastmed. Ülesanded on piltidega (õunad, porgandid, hobuserauad), kus see sobib.

- Astmed 3–4: (1) loendamine 1–3; (2) loendamine 1–5; (3) „kus on rohkem?“ kuni 5 esemega; (4) kujundite sobitamine.
- Astmed 5–6: (1) liitmine 5 piires; (2) liitmine ja lahutamine 5 piires; (3) liitmine ja lahutamine 10 piires; (4) loendamine 20-ni.
- Astmed 7–9: (1) liitmine ja lahutamine 20 piires; (2) liitmine ja lahutamine 100 piires; (3) korrutamine 2, 5 ja 10-ga; (4) kogu korrutustabel; (5) raha (eurod ja sendid, vahetusraha); (6) kell (täis-, pool- ja veerandtunnid osutitega kellal).
- Astmed 10–12: (1) korrutamine ja jagamine jäägita kuni 100; (2) murrud (pool, kolmandik, veerand kogusest); (3) protsendid ja allahindlus (10, 20, 25, 50 %); (4) mõõtühikud (cm↔m, g↔kg, min↔h).
- Astmed 13+: (1) protsendid; (2) kasum = müük − ost − kulud; (3) eelarve (mitu asja raha eest saab); (4) lihtvõrrandid (x + a = b, a · x = b).

- AC-1: **Given** iga vanuserühm ja iga aste **When** genereeritakse 1000 ülesannet **Then** iga ülesanne kuulub sellesse astmesse (arvud ja tehted on ülal nimetatud piires), õige vastus on täisarv või ülal nimetatud murd/raha/aja kuju ja täpselt üks vastusevariant on õige.
- AC-2: **Given** samast astmest kaks järjestikust ülesannet **When** need genereeritakse **Then** need ei ole täpselt samad.
- AC-3: **Given** aste kasutab pilte (rühmade 3–4 ja 5–6 kõik astmed) **When** ülesanne kuvatakse **Then** ülesandes on sama arv pildilisi esemeid kui arvudes ja ülesande saab lahendada ilma teksti lugemata.
- AC-4: **Given** uus profiil **When** esimene ülesanne kuvatakse **Then** see on profiili vanuserühma 1. astmest.

### FR-011 Raskus kohandub mänguaja ja õnnestumise järgi
Priority: must · Persona: Väike laps, Koolilaps, Noor · Area: Arvutamine
Arvutusaste tõuseb mänguaja ja õnnestumise koosmõjul. Ülesanne loetakse õigeks, kui esimene vastus on õige.
- AC-1: **Given** profiil on samal astmel olnud 2 tundi mänguaega ja viimase 10 ülesande õigete vastuste osa on vähemalt 50 % **When** järgmine ülesanne genereeritakse **Then** see on järgmisest astmest.
- AC-2: **Given** profiil on praegusel astmel lahendanud vähemalt 10 ülesannet ja viimasest 10-st vähemalt 9 on õiged **When** järgmine ülesanne genereeritakse **Then** see on järgmisest astmest, olenemata mänguajast.
- AC-3: **Given** viimasest 10 ülesandest on õigeid alla 5 **When** 2 tundi mänguaega on täis **Then** aste ei tõuse ja igale ülesandele lisandub kohe pildiline vihje, kuni viimase 10 õigete osa on taas vähemalt 50 %.
- AC-4: **Given** profiil on oma vanuserühma viimasel astmel **When** astme tõusu tingimus täitub **Then** aste jääb samaks ja ülesanded tulevad kõigist selle rühma astmetest segamini.
- AC-5: **Given** ükskõik milline olukord **When** ülesandeid lahendatakse **Then** aste ei lange kunagi iseenesest (ainult lapsevanem saab vanuserühma muuta, FR-016).
- AC-6: **Given** aste tõusis **When** mängija jätkab hiljem **Then** aste, mänguaeg astmel ja viimase 10 ülesande tulemused on profiilis salvestatud.

### FR-012 Vale vastus annab vihje, mitte karistuse
Priority: must · Persona: Väike laps, Koolilaps · Area: Arvutamine
- AC-1: **Given** ülesanne on ekraanil **When** mängija vastab esimest korda valesti **Then** ükski riba, hobune ega auhind ei kao, valet vastust ei märgita punasega ja kuvatakse (ja loetakse ette) sõbralik vihje, nt „Loeme koos!“, ning mängija saab uuesti vastata.
- AC-2: **Given** mängija on vastanud valesti teist korda **When** ta vastab kolmandat korda valesti **Then** mäng näitab lahenduse samm-sammult (väikestel pildid loetakse koos ette) ja värav avaneb, kui mängija valib või kirjutab näidatud vastuse.

### FR-013 Ratsutamine
Priority: must · Persona: Väike laps, Koolilaps, Noor · Area: Ratsutamine ja tõkked
Mängija istub hobuse selga treeningväljakul või niidul ja näeb hobust tagant (kolmanda isiku vaade). Hobusel on kiirused samm, traav ja galopp.
- AC-1: **Given** mängija läheb hobusega väljakule **When** ta istub selga **Then** tegelaskujul on kiiver peas; esimesel korral selgitab mäng häälega, et ratsutades kantakse alati kiivrit.
- AC-2: **Given** vanuserühm on 7–9, 10–12 või 13+ **When** mängija vajutab nooleklahvi üles, alla, vasakule või paremale (või mängupuldi vastavat suunda) **Then** hobune vastavalt kiirendab ühe kiiruse võrra (samm → traav → galopp), aeglustab või peatub, pöörab vasakule või paremale, ja ratsaniku ohjad liiguvad samal ajal.
- AC-3: **Given** vanuserühm on 3–4 või 5–6 **When** sõit rajal algab **Then** hobune liigub ise ühtlase kiirusega mööda rada järgmise tõkke poole ja mängija peab vajutama ainult hüpet; suunanuppudega saab soovi korral pöörata, kuid hobune ei lähe rajalt ära.
- AC-4: **Given** hobusel on kõhuvalu (FR-008) või energia on alla 10 **When** mängija tahab selga istuda **Then** hobune ei lase ja mäng ütleb sõbralikult, mida hobune vajab (puhkust või sööki).
- AC-5: **Given** hobune on poni **When** mängija ratsutab **Then** poni hüppab ja liigub nagu hobune (esimeses versioonis on poni ja hobune võrdselt sõidetavad).

### FR-014 Hüpe ja ajastus
Priority: must · Persona: Väike laps, Koolilaps, Noor · Area: Ratsutamine ja tõkked
Tühik (või mängupuldi A-nupp) on hüpe. Õigel hetkel hüpe on puhas; liiga vara või hilja ajab lati maha. Ajastuse aken sõltub vanuserühmast.

- Puhta hüppe aken ideaalse äratõukehetke ümber: 3–4 ja 5–6: ±0,60 s; 7–9: ±0,35 s; 10–12: ±0,25 s; 13+: ±0,18 s.

- AC-1: **Given** hobune läheneb tõkkele **When** hüpet vajutatakse akna sees **Then** hüpe on puhas ja latt jääb paigale.
- AC-2: **Given** hobune läheneb tõkkele **When** hüpet vajutatakse enne akent või pärast seda, kuid enne tõket **Then** hobune hüppab, latt kukub maha ja see loetakse üheks veaks; hobune ega ratsanik ei kuku.
- AC-3: **Given** hobune jõuab tõkke ette **When** hüpet ei vajutatud **Then** hobune peatub tõkke ees (keeldumine, loetakse üheks veaks), mäng ütleb „Vajuta hüpet!“ ja hobune võtab uue hoo tõkke poole.
- AC-4: **Given** vanuserühm on 3–4, 5–6 või 7–9 **When** hobune on puhta hüppe aknas **Then** tõke helendab; rühmades 10–12 ja 13+ helendust ei ole.

### FR-015 Kaks võistlusrada, aeg ja tähed
Priority: must · Persona: Väike laps, Koolilaps, Noor · Area: Ratsutamine ja tõkked
Esimeses versioonis on kaks rada: Ponirada (4 madalat kangi, 30–40 cm) treeningväljakul ja Niidurada (6 tõket, 50–60 cm, üks pööre) talu niidul. Sõidul võetakse aega ja loetakse vigu. Lõpus saab kuni 3 tähte: aja täht, puhtuse täht ja tuju täht.

- Sihtaeg Ponirajal: 7–9: 60 s; 10–12: 50 s; 13+: 45 s.
- Sihtaeg Niidurajal: 7–9: 90 s; 10–12: 75 s; 13+: 65 s.

- AC-1: **Given** sõit algab stardijoonelt **When** hobune ületab finišijoone pärast kõigi tõkete läbimist **Then** kuvatakse aeg (sekundites, üks koht pärast koma), vigade arv ja tähed ning mäng kiidab häälega.
- AC-2: **Given** vanuserühm on 7–9, 10–12 või 13+ **When** sõit lõpeb **Then** aja täht antakse, kui aeg on kuni sihtaeg (vt ülal); rühmades 3–4 ja 5–6 antakse aja täht alati, kui rada on lõpuni sõidetud.
- AC-3: **Given** sõit lõpeb **When** vigu oli 0 **Then** antakse puhtuse täht.
- AC-4: **Given** sõit lõpeb **When** hobuse tuju on finišis vähemalt 50 **Then** antakse tuju täht.
- AC-5: **Given** sama hobusega on rada varem sõidetud **When** uus tulemus on parem (rohkem tähti; võrdse tähearvu korral kiirem aeg) **Then** see salvestub selle hobuse ja raja parimaks tulemuseks.
- AC-6: **Given** sõit on pooleli **When** mängija vajutab Esc ja valib „Lõpeta sõit“ **Then** sõit lõpeb ilma tulemuseta ja ilma karistuseta.

### FR-016 Teise raja avanemine
Priority: must · Persona: Väike laps, Koolilaps · Area: Ratsutamine ja tõkked
- AC-1: **Given** profiilil on avatud ainult Ponirada **When** Ponirada sõidetakse lõpuni 3 tähega **Then** Niidurada avaneb ja mäng teatab sellest häälega.
- AC-2: **Given** Ponirada pole veel 3 tähega läbitud **When** Ponirada on lõpuni sõidetud 5 korda **Then** Niidurada avaneb ikkagi (laps ei jää kunagi kinni).

### FR-017 Autasud ja auhinnakapp
Priority: should · Persona: Väike laps, Koolilaps · Area: Ratsutamine ja tõkked
Esimeses versioonis ei ole teisi võistlejaid, seega antakse autasud tähtede järgi. Autasud on tallis auhinnakapis.
- AC-1: **Given** rada sõidetakse esimest korda lõpuni **When** tulemus kuvatakse **Then** mängija saab selle raja roseti.
- AC-2: **Given** sõidu tulemus on 1, 2 või 3 tähte **When** selle raja vastavat medalit (pronks, hõbe, kuld) veel ei ole **Then** mängija saab selle medali.
- AC-3: **Given** mõlemal rajal on kuldmedal **When** teine kuldmedal antakse **Then** mängija saab karika.
- AC-4: **Given** mängija on saanud autasu **When** ta läheb talli auhinnakapi juurde **Then** autasu on kapis näha koos raja nimega (ette loetuna).

### FR-018 Kiitus ja julgustus
Priority: must · Persona: Väike laps, Koolilaps · Area: Helid ja ettelugemine
- AC-1: **Given** mängija lõpetab hoolitsemistegevuse, vastab õigesti, teeb puhta hüppe või lõpetab sõidu **When** see juhtub **Then** kõlab eestikeelne kiitus (vähemalt 5 erinevat lauset, mida vaheldatakse) ja kuvatakse rõõmus animatsioon.
- AC-2: **Given** ükskõik milline mängu olukord **When** mängija eksib **Then** viga ei näidata punase värvi, karmi heli ega sõnaga „vale“; mängus ei ole kaotust ega „mäng läbi“ olukorda.
- AC-3: **Given** mängija teeb tegevust (hoolitsemine, aediku uks, ratsutamine) esimest korda **When** tegevus algab **Then** mäng selgitab seda häälega lühidalt (kuni 15 sekundit) pildi abil; selgituse saab vahele jätta.

### FR-019 Ettelugemine
Priority: must · Persona: Väike laps · Area: Helid ja ettelugemine
Kui ettelugemine on sees, loetakse kõik tekstid ja nupud eesti keeles häälega ette.
- AC-1: **Given** ettelugemine on sees **When** ekraanile ilmub tekst (teade, ülesanne, selgitus) **Then** see loetakse automaatselt ette.
- AC-2: **Given** ettelugemine on sees **When** nupp saab fookuse (klaviatuur, mängupult) või hiir on nupu kohal üle 0,5 s **Then** nupu nimi loetakse ette.
- AC-3: **Given** ettelugemine on sees või väljas **When** tekstil on kõlari nupp ja mängija vajutab seda **Then** tekst loetakse ette.
- AC-4: **Given** mängu tekstifail **When** kontrollitakse helifaile **Then** igal kuvataval tekstil (ka genereeritud ülesannete osadel: arvud 0–1000, tehtemärgid, esemete nimed) on olemas eestikeelne helifail; puuduv fail on ehitusviga.
- AC-5: **Given** uus tekst ilmub, kui eelmine on veel pooleli **When** uus ettelugemine algab **Then** eelmine katkestatakse (hääled ei kõla üksteise peal).

### FR-020 Mängu helid ja muusika
Priority: must · Persona: Väike laps, Koolilaps · Area: Helid ja ettelugemine
Mängus on päris salvestatud helid ja akustiline taustamuusika.
- AC-1: **Given** hobune liigub **When** pind on muru, liiv või puit **Then** kõlab sellele pinnale vastav kapjade heli ja heli kiirus vastab sammule, traavile või galopile.
- AC-2: **Given** mängija on tallis, talus või väljakul **When** koht vahetub **Then** taustamuusika vahetub sujuvalt selle koha omaks; linnulaul kostab kõikjal õues, ka talli ees ja ratsutades, katkematult ja ühtlase valjusega, samal ajal mälumisega; tallihelid (hobuste mälumine) muutuvad sujuvalt kauguse järgi (AC-8).
- AC-3: **Given** hobune on valitud **When** ta on rahulolev, närviline (hobune on närviline siis, kui ta keeldub tõkke ees, vt FR-014 AC-3) või annab märku **Then** kõlab hirnumine või turtsumine.
- AC-4: **Given** seaded **When** lapsevanem muudab muusika, helide või hääle valjust (0–100) **Then** muutus kehtib kohe ja salvestub.
- AC-5: **Given** mängu helid (kabjad murul, liival ja puidul, hirnumine, turtsumine, linnulaul, tallihelid) ja muusikapalad **When** kontrollitakse varude nimekirja `assets/ASSETS.csv` **Then** igal failil on oma rida (mitte ühine rida kogu kausta kohta), kus on salvestise lehe aadress (https), autor, litsents (NFR-011) ja märge, mida on muudetud; autor ei ole projekt ise ja ükski fail ei ole tehtud helisünteesiga (`tools/audio/make_sounds.py` ega muu sarnasega). Salvestist võib lõigata, puhastada, teiste salvestistega kokku panna ning selle valjust ja kõlavärvi muuta. See ei käi ettelugemise häälte (`assets/voice/`) ega vaikse abifaili `vaikus.ogg` kohta.
- AC-6: **Given** linnulaulu ja tallihelide fail **When** faili mõõdetakse **Then** see on vähemalt 30 sekundit pikk ja üheski kolmandikoktaavi ribas üle 2 kHz ei ole üle 35 % faili kogu helienergiast (ei ole läbilõikavat üksikut tooni).
- AC-7: **Given** taustamuusika, linnulaulu või tallihelide fail, mida korratakse **When** fail lõpeb ja algab uuesti **Then** ühenduskohta ei ole kuulda: hüpe viimaselt helivalimilt esimesele ei ole suurem kui suurim naabervalimite vahe faili esimese ja viimase sekundi sees, ning ühenduskoha ümber (100 ms) ei ole heli üle 20 dB vaiksem kui faili keskmine. Muusikapala on vähemalt 60 sekundit pikk.
- AC-8: **Given** vähemalt üks hobune on oma boksis **When** mängija (tegelaskuju või ratsutatav hobune) on temast eri kaugustel **Then** mälumise valjus sõltub kaugusest lähima boksis oleva hobuseni: kuni 2 m on see täisvaljus (100 % lapsevanema seatud helide valjusest), 5 m kaugusel 60–85 %, 10 m kaugusel 25–50 % ja alates 20 meetrist 0 (vaikus); 2 ja 20 m vahel on kaugemal alati vaiksem kui lähemal. Kaks hobust koos ei ole valjem kui üks. Kui ühtegi hobust boksis ei ole või profiili ei ole avatud, siis mälumist ei kosta. Ka siis, kui kaugus muutub äkki (tee keskosa jäetakse vahele, hobune valitakse või viiakse ära), ei hüppa valjus: muutus täisvaljusest vaikuseni või vastupidi kestab 0,5–2 sekundit.
- AC-9: **Given** valitud hobune hirnub või turtsub (AC-3) või on kuulda ratsutatava või käekõrval hobuse kapju (AC-1) **When** mängija on hobusest mis tahes kaugusel **Then** nende helide valjus kaugusest ei sõltu.

### FR-021 Automaatne salvestamine
Priority: must · Persona: Väike laps, Lapsevanem · Area: Salvestamine ja teise arvutisse viimine
Mäng salvestab ise; salvestusnuppu ei ole vaja.
- AC-1: **Given** profiil on avatud **When** lõpeb hoolitsemistegevus, ülesanne lahendatakse, sõit lõpeb, hobusele pannakse nimi või seadeid muudetakse **Then** profiilifail kirjutatakse kahe sekundi jooksul.
- AC-2: **Given** profiil on avatud **When** mängu aken suletakse (ristist, Alt+F4 või menüüst „Välju“) **Then** profiil salvestatakse enne mängu sulgumist.
- AC-3: **Given** salvestamine on pooleli **When** mängu protsess katkestatakse järsku **Then** salvestuskaustas on alles kas eelmine või uus terviklik profiilifail (kirjutatakse ajutisse faili ja nimetatakse siis ümber; eelmine versioon jääb varufailiks).
- AC-4: **Given** salvestatud profiil **When** see uuesti laaditakse **Then** kõik salvestatud andmed (FR-001 AC-3, FR-005 AC-4, FR-011 AC-6, FR-015 AC-5, FR-016, FR-017) on samad.

### FR-022 Salvestuskaust exe kõrval ja varuvariant
Priority: must · Persona: Lapsevanem · Area: Salvestamine ja teise arvutisse viimine
- AC-1: **Given** exe-faili kaustas saab kirjutada **When** mäng salvestab **Then** iga profiil on eraldi fail kaustas `save` exe kõrval.
- AC-2: **Given** exe-faili kaustas ei saa kirjutada (nt kirjutuskaitstud mälupulk või Program Files) **When** mäng salvestab **Then** salvestused lähevad kausta `Dokumendid\Mustangimaa\save` ja mäng töötab edasi ilma veata.
- AC-3: **Given** lapsevanema seaded on avatud **When** vaadatakse salvestuse kohta **Then** on näha salvestuskausta täielik asukoht.

### FR-023 Mängu viimine teise arvutisse
Priority: must · Persona: Lapsevanem · Area: Salvestamine ja teise arvutisse viimine
- AC-1: **Given** mängu kaust (exe ja `save`) kopeeritakse teise Windowsi arvutisse **When** mäng seal käivitatakse **Then** kõik profiilid on algusekraanil ja nende edenemine on sama.
- AC-2: **Given** profiile on alla 4 **When** üks teisest arvutist toodud profiilifail pannakse `save` kausta ja mäng käivitatakse **Then** see profiil on algusekraanil lisaks olemasolevatele.
- AC-3: **Given** `save` kaustas on üle 4 profiilifaili **When** mäng käivitub **Then** näidatakse 4 viimati mängitud profiili ja ülejäänud faile ei muudeta ega kustutata.

### FR-024 Rikutud salvestusfail ei riku mängu
Priority: must · Persona: Lapsevanem · Area: Salvestamine ja teise arvutisse viimine
- AC-1: **Given** profiilifail on rikutud või ei vasta salvestuse kirjeldusele **When** mäng käivitub **Then** mäng ei jookse kokku ja proovib selle profiili varufaili.
- AC-2: **Given** ka varufail on rikutud või puudub **When** algusekraan avaneb **Then** profiil on näha teatega „Seda mängijat ei saanud avada“, fail nimetatakse ümber laiendiga `.rikutud` (seda ei kustutata) ja teised profiilid töötavad.

### FR-025 Lapsevanema värav
Priority: must · Persona: Lapsevanem · Area: Lapsevanema seaded
Seadete juurde pääseb täiskasvanu, kes lahendab korrutustehte.
- AC-1: **Given** mängija vajutab hammasratta nuppu **When** värav avaneb **Then** kuvatakse korrutustehe a × b, kus a ja b on juhuslikud arvud 6–9, ja vastus tuleb kirjutada numbritega; seda tehet ette ei loeta.
- AC-2: **Given** värava tehe **When** vastus on õige **Then** avanevad lapsevanema seaded; **When** vastus on vale **Then** mäng läheb tagasi sinna, kus oldi, ja järgmisel korral on uus tehe.

### FR-026 Lapsevanema seaded
Priority: must · Persona: Lapsevanem · Area: Lapsevanema seaded
- AC-1: **Given** seaded on avatud **When** lapsevanem muudab profiili vanuserühma **Then** muudatus salvestub ja arvutamine jätkub uue vanuserühma 1. astmest; muu edenemine (hobused, autasud, rajad) jääb alles.
- AC-2: **Given** seaded on avatud **When** lapsevanem muudab tähetüüpi või lülitab ettelugemise sisse või välja **Then** muudatus kehtib kohe ja salvestub profiili.
- AC-3: **Given** seaded on avatud **When** lapsevanem valib graafikakvaliteedi (madal, keskmine, kõrge) või täisekraani/akna **Then** muudatus kehtib ilma mängu taaskäivitamiseta ja salvestub arvuti seadetena (mitte profiili juures); tasemete erinevused on kirjas nõudes FR-034 ja oma valikud nõudes FR-039.
- AC-4: **Given** seaded on avatud **When** lapsevanem kustutab profiili ja kinnitab kustutamise teisel ekraanil **Then** profiili fail ja selle varufail kustutatakse ning profiil kaob algusekraanilt.
- AC-5: **Given** mäng käivitatakse esimest korda selles arvutis **When** graafikakvaliteeti pole valitud **Then** kasutatakse „keskmist“.
- AC-6: **Given** lapsevanema värav lahendati klaviatuuri või mängupuldiga **When** seaded avanevad ja sama kinnitusklahvi (Enter või mängupuldi A) vajutatakse kohe veel üks kord **Then** profiil ja arvuti seaded ei muutu: fookus on avamisel valikul, mis juba kehtib, või nupul „Sulge“. Juba kehtiva vanuserühma uuesti valimine ei muuda arvutusastet.

### FR-027 Mänguaja meeldetuletus
Priority: should · Persona: Lapsevanem · Area: Lapsevanema seaded
- AC-1: **Given** seaded **When** lapsevanem valib meeldetuletuse **Then** valikud on väljas, 15, 30, 45 ja 60 minutit; vaikimisi on väljas.
- AC-2: **Given** meeldetuletus on 30 minutit **When** profiil on mänginud 30 minutit järjest **Then** hobune ütleb (tekst ja hääl) näiteks „Tuisk tahab puhata, tule homme tagasi!“, mäng salvestab ja pakub nuppu „Lõpeta mäng“; edasi mängimiseks tuleb läbida lapsevanema värav.

### FR-028 Arvutamise ülevaade lapsevanemale
Priority: could · Persona: Lapsevanem · Area: Lapsevanema seaded
- AC-1: **Given** seaded on avatud **When** lapsevanem avab „Arvutamise edenemine“ **Then** iga profiili kohta on näha vanuserühm, praegune aste ja selle nimi (FR-010 loetelust), lahendatud ülesannete arv, viimase 20 ülesande õigete osa protsentides ja kogu mänguaeg.

### FR-029 Paus ja väljumine
Priority: must · Persona: Väike laps, Koolilaps · Area: Mängu käivitamine ja profiilid
- AC-1: **Given** mäng käib **When** mängija vajutab Esc või mängupuldi menüünuppu **Then** mäng peatub (ribad ei lange, mänguaeg ei kulge) ja menüüs on „Jätka“, „Juhtimine“ (FR-038), „Vaheta mängijat“ ja „Välju“, igaüks pildiga.
- AC-2: **Given** pausimenüü **When** valitakse „Vaheta mängijat“ või „Välju“ **Then** profiil salvestatakse ning avaneb algusekraan või mäng sulgub.

### FR-030 Päris hobuse moodi hobune
Priority: must · Persona: Väike laps, Koolilaps, Noor · Area: Välimus ja 3D-maailm
Poni ja hobune on kõikjal mängus luustikuga hobusemudelid nagu näidises ja nende jalad liiguvad kiirusele vastava käiguga.
- AC-1: **Given** poni või hobune on 3D-vaates näha (tallis, aedikus, väljakul, niidul, hoolitsemisel või ratsutamisel) **When** vaadet kontrollitakse **Then** see on luustikuga hobusemudel, millel on pea, lakk, saba ja neli kapjadega jalga, ning ükski selle osa ei ole lihtkuju.
- AC-2: **Given** hobune liigub ratsaniku all või käekõrval **When** kiirus on samm, traav või galopp **Then** kõik neli jalga liiguvad selle kiiruse oma animatsiooniga, kolme kiiruse animatsioonid on erinevad ja sammutempo on traavis kiirem kui sammus; kui hobune peatub, jalad peatuvad ja mängib seismise animatsioon.
- AC-3: **Given** hobune traavib **When** möödub üks täis traavitsükkel **Then** diagonaalpaari jalad (vasak esijalg ja parem tagajalg; parem esijalg ja vasak tagajalg) tõusevad koos (erinevus kuni 10 % tsüklist) ja teine paar tõuseb poole tsükli võrra hiljem (40–60 % tsüklist).
- AC-4: **Given** hobuse kiirus muutub **When** üks animatsioon läheb üle teiseks **Then** üleminek on sujuv ja kestab 0,1–0,5 sekundit.
- AC-5: **Given** iga kuuest karvavärvist (kõrb, raudjas, hallik, kõrvik, must, valge) **When** mängija selle valib **Then** mudeli kere on seda värvi, iga kahe karvavärvi keretoonid erinevad selgelt (ΔE CIE76 vähemalt 10), kõrvil ja kõrvikul on must lakk ja saba ning valiku nupul on sama tooni värvinäidis.
- AC-6: **Given** poni ja hobune seisavad **When** nende turjakõrgust võrreldakse **Then** poni kõrgus on 70–80 % hobuse kõrgusest ja ponil on samad animatsioonid.
- AC-7: **Given** hobune sööb, on pärast hoolitsemist rahul, annab märku tühjenevast ribast või tal on kõhuvalu (FR-006 AC-5, FR-007 AC-1, FR-008) **When** see olek on käes **Then** mudel näitab seda vastavalt: sööb pea maas; hoiab pead rahulikult all; pöörab pea vastava asja poole; lamab rahulikult, jalad kere all. Kukkumise, löögi ja surma animatsioone ei kasutata kunagi.
- AC-8: **Given** poni või hobune lamab kõhuvaluga (AC-7) ja on heitmise lõpetanud **When** teda vaadatakse otse ülalt **Then** mõlemad tagajalad on kõverdatud ja vastu keret: ükski tagajala osa (põlv, kannaliiges, kabi) ei ulatu kere küljejoonest samas kohas kaugemale kui 15 cm ning tagajala ja kere vahelt ei paista maapinda.

### FR-031 Ratsanik ja tegelaskuju
Priority: must · Persona: Väike laps, Koolilaps, Noor · Area: Välimus ja 3D-maailm
Mängija tegelaskuju on inimese mudel, mis kõnnib talus ja istub ratsutades sadulas, kiiver peas.
- AC-1: **Given** mängija on talus jalgsi **When** ta liigub või seisab **Then** tegelaskuju on luustikuga inimese mudel (ükski kehaosa ei ole lihtkuju), 1,3–1,5 m pikk, mängib liikudes kõndimise ja seistes seismise animatsiooni ning vaatab liikumise suunas.
- AC-2: **Given** mängija ratsutab **When** hobune seisab, käib sammu, traavib, galopeerib või hüppab **Then** ratsanik istub sadulas: istmiku ja sadula vahe on kogu aeg kuni 5 cm, kumbki jalg on ise pool hobust ja ratsanik ei vaju hobusest läbi.
- AC-3: **Given** mängija ratsutab **When** hobune liigub mis tahes kiirusel või hüppab **Then** kiiver on ratsaniku peas ja liigub peaga kaasa.
- AC-4: **Given** mängija ratsutab **When** ratsanikku vaadatakse **Then** hobuse seljas on sadul ja sadulatekk, mis liiguvad seljaga kaasa, ning ohjad ulatuvad mõlemast käest hobuse suu juurde; pöörates liiguvad käed ja ohjad (FR-013 AC-2).
- AC-5: **Given** profiilil on valitud nägu (FR-002 AC-3) **When** tegelaskuju on talus või hobuse seljas **Then** tema nahatoon ja juuksevärv vastavad valitud näole.
- AC-6: **Given** valitud on blondide juustega nägu (poiss või tüdruk) **When** vaadatakse juuste värvi näopildil ja 3D-mudelil (keskmine värv enne valgustust) **Then** mõlemad on loomulikult blondid, mitte erekollased: HSV-värviruumis on toon 30–50°, küllastus kuni 50 % ja heledus vähemalt 60 %.
- AC-7: **Given** mängija ratsutab **When** hobune hüppab üle tõkke (puhas hüpe või mahaaetud latt) **Then** ratsaniku ülakeha (joon puusast kaelani) on hobuse kere keskkoha lati kohal olles püstjoonest 20–45° ettepoole kallutatud ega ole üheski õhulennu hetkes püstjoonest tahapoole; kalle tekib ja kaob sujuvalt ning hiljemalt 1 sekund pärast maandumist on ratsanik tagasi oma tavalises istes, kui uut hüpet ei ole alanud. AC-2, AC-3 ja AC-4 kehtivad ka kallutatud asendis.

### FR-032 Talu, väljak, aedik ja niit
Priority: must · Persona: Väike laps, Koolilaps, Noor · Area: Välimus ja 3D-maailm
Kõik kohad, kus mängija käib, on näidise välimusega.
- AC-1: **Given** mängija on tallis, aedikus, treeningväljakul või niidul **When** vaadet kontrollitakse **Then** talli hoone, kaks boksikohta, joogikoht, aedade ja väravate osad, puud, põõsad, kivid ning stardi- ja finišimärgid on mudelid või projektis tehtud tekstuuriga kujundid; ükski neist ei ole lihtkuju.
- AC-2: **Given** mängija on mis tahes kohas **When** maapinda vaadatakse **Then** murul on murutekstuur koos rohututtide ja lilledega ning treeningväljakul liivatekstuur; ükski maapind ei ole ühevärviline.
- AC-3: **Given** mängija on ühes neljast kohast **When** ta vaatab ümber **Then** näha on puid vähemalt kolmest liigist (kask, muu lehtpuu, okaspuu).
- AC-4: **Given** mis tahes koht ja graafikakvaliteet **When** 3D-vaade on avatud **Then** taevas on pilvedega, valgus tuleb päikesest ning hobune, ratsanik, tegelaskuju, hoone ja tõkked heidavad maapinnale varju. Ainus erand on lapsevanema oma valik „Varjud: väljas“ (FR-039).
- AC-5: **Given** uued mudelid on paigas **When** tegelaskuju kõnnib vastu nähtavat hoonet, aeda või puutüve **Then** see peatab ta (FR-004 AC-3), nähtamatuid takistusi vabal maal ei ole ning kõik „Kuhu lähme?“ teed ja mõlemad rajad on läbitavad nagu enne.
- AC-6: **Given** tegelaskuju kõnnib või hobune kannab ratsanikku kõikjal, kuhu mäng lubab minna **When** jalg või kabi on maas **Then** selle vahe maapinnaga on kuni 5 cm (keegi ei hõlju ega vaju maa sisse).
- AC-7: **Given** kõndimine kõigis neljas kohas ja mõlema raja läbimine **When** kaamera liigub kaasa **Then** kaamera ei ole kunagi mudeli sees ega maapinna all.

### FR-033 Tõkked ja hüpe on näha
Priority: must · Persona: Väike laps, Koolilaps, Noor · Area: Välimus ja 3D-maailm
Hüppe reeglid ja ajastus (FR-014, FR-015) ei muutu; muutub see, mida mängija näeb.
- AC-1: **Given** Ponirada või Niidurada **When** tõkkeid vaadatakse **Then** igal tõkkel on puidust postid ja punase-valgetriibuline latt ning ülemise lati kõrgus vastab raja tõkke kõrgusele (±2 cm).
- AC-2: **Given** hüpe on puhas **When** hobune ületab tõkke **Then** hobune tõuseb hüppe animatsiooniga õhku, iga kabi ületab ülemise lati sellest kõrgemalt, hobune maandub ja jätkab sama käiguga; latt jääb paigale.
- AC-3: **Given** hüpet vajutati väljaspool akent **When** hobune ületab tõkke **Then** hobune hüppab, latt kukub nähtavalt maha ühe sekundi jooksul ning hobune ja ratsanik ei kuku; järgmise sõidu alguses on kõik latid jälle paigas.
- AC-4: **Given** hüpet ei vajutatud **When** hobune jõuab tõkke ette **Then** ta peatub nähtavalt enne tõket ega lähe sellest läbi.
- AC-5: **Given** vanuserühm on 3–4, 5–6 või 7–9 **When** hobune on puhta hüppe aknas **Then** tõkke helendus (FR-014 AC-4) on uuel tõkkel selgelt näha.

### FR-034 Graafikakvaliteedi tasemed
Priority: must · Persona: Lapsevanem · Area: Välimus ja 3D-maailm
Tasemed „madal“, „keskmine“ ja „kõrge“ muudavad pildi peensust, mitte seda, mis maailmas on. Nende kõrval on lapsevanema oma valikud (FR-039); „iga tase“ tähendab siin neid kolme valmis taset.
- AC-1: **Given** iga tase **When** mängitakse **Then** samad on hobuse, ratsaniku, hoonete, aedade, tõkete ja puude mudelid, animatsioonid, maapinna tekstuurid ja taevas ning hobusel ja ratsanikul on vari.
- AC-2: **Given** tasemeid võrreldakse **When** tase tõuseb madalast keskmisele ja keskmisest kõrgele **Then** 3D-pildi eraldusvõime tõuseb igal sammul ning varjude täpsus, varjude kaugus, servade silumine ja rohututtide arv ei vähene kummalgi sammul.
- AC-3: **Given** tase on „kõrge“ **When** 3D-pilti joonistatakse **Then** see on ekraani täies eraldusvõimes ja servad on silutud; tasemel „madal“ on servade silumine väljas ja rohututte on kuni pool „kõrge“ hulgast.
- AC-4: **Given** iga tase või oma valik (FR-039) **When** kuvatakse menüüsid ja tekste **Then** need on ekraani (aknas mängides akna) täies eraldusvõimes.
- AC-5: **Given** sama sõit samade vajutustega **When** see tehakse eri tasemetel **Then** aeg, vead ja tähed on samad.

### FR-035 Menüüpaneel jätab maailma nähtavale
Priority: should · Persona: Väike laps, Koolilaps, Lapsevanem · Area: Välimus ja 3D-maailm
- AC-1: **Given** ekraan on 1920 × 1080 ja mängija on tallis, aedikus, väljakul või niidul **When** talu menüüpaneel on avatud mis tahes tähetüübiga **Then** paneel katab kuni veerandi ekraani laiusest ning kõik selle ribad ja nupud on kerimata täielikult näha.
- AC-2: **Given** ekraan on 1920 × 1080 **When** paneel on avatud **Then** see ei kata valitud hobust ega tegelaskuju, kui see on kaamera fookuses.
- AC-3: **Given** ekraan on 1920 × 1080 **When** uue mängija loomise ekraan on avatud **Then** nupp „Alustame!“ on kerimata täielikult näha.
- AC-4: **Given** tekst kuvatakse otse 3D-vaate peal (nt kiitus) **When** selle taga on taevas, pilved, muru või liiv **Then** tekstil on taust või piirjoon, mille suhtes on kontrast vähemalt 4,5:1.

### FR-036 Õhuline kasutajaliides
Priority: must · Persona: Väike laps, Koolilaps, Noor, Lapsevanem · Area: Välimus ja 3D-maailm
Kõik menüüd, paneelid ja nupud on kinnitatud näidise 1 stiilis. Siduvad on näidise värvid, ümarused, varjud ja kirjatüüp. Näidise sõnad, nuppude valik, paigutus ja ribade pildid ei ole siduvad: need jäävad nii, nagu teised nõuded ütlevad. Näidisel on aediku uks ja seaded ühel kaardil, mängus on need kaks eraldi ekraani.

Ekraanid: algusekraan, uue mängija loomine, hobuse nimetamine, talu menüüpaneel koos toidu, maiuste ja auhinnakapiga, hoolitsemine, aediku uks, ratsutamine, tulemus, pausimenüü, juhtimise leht (FR-038), lapsevanema värav, seaded, graafika leht (FR-039), kustutamise kinnitus ja meeldetuletus. „Näidise värv“ tähendab erinevust kuni ΔE CIE76 5.

- AC-1: **Given** iga loetletud ekraan **When** selle paneele kontrollitakse **Then** iga paneel on valge kaart: läbipaistmatus vähemalt 90 %, nurga raadius 28–40 pikslit, pehme vari (ulatus vähemalt 16 pikslit, tugevus kuni 35 %) ja ilma tumeda raamita.
- AC-2: **Given** iga loetletud ekraan **When** selle nuppe kontrollitakse **Then** nurga raadius on vähemalt 20 pikslit, tumedat raami ei ole ja nupu taust on üks neist: helehallikassinine (näidise #EEF3F7) väikestel abinuppudel (seaded, paus, kõlar), valimata valikutel ja kõrvalnuppudel (nt „Tagasi“); heledad pastelltoonid (HSL heledus vähemalt 85 %) tumeda tekstiga (näidise #22313F) tegevusnuppudel; valge pehme varjuga kaart pildi- ja vastusevalikutel; sinakasroheline põhivärv (näidise #0B7A6F) valge tekstiga ekraani põhitegevusel. Ühel ekraanil on kuni üks põhitegevus; uue mängija loomisel on see „Alustame!“, pausimenüüs „Jätka“.
- AC-3: **Given** hobune on tallis **When** menüüpaneel on avatud **Then** harjamise, kammimise, kapjade puhastamise, jootmise, toidu ja maiuste nupul on igaühel oma pastelltoon (iga kahe vahe ΔE CIE76 vähemalt 5) ning sama tegevus on alati sama värvi.
- AC-4: **Given** ekraanil on valikuid **When** üks neist on valitud **Then** valitu on tähistatud põhivärviga (vähemalt 4-piksline raam või põhivärvi taust valge tekstiga) ja eristub valimata valikust ka mustvalgel pildil (raami paksus, linnuke või heleduse kontrast vähemalt 3:1); kui valitud nupul on ka fookus, on fookuse rõngas valiku tähistusest eraldi näha.
- AC-5: **Given** kasutajaliidese pildid (nupud, ribad, näod, toidud, kohad, auhinnad, ülesannete esemed ja kujundid) **When** neid kontrollitakse **Then** ühelgi ei ole musta ega peaaegu musta piirjoont (HSV heledus alla 30 %); ikooni kuju või selle sama tooni tumedam serv on tausta suhtes kontrastiga vähemalt 3:1.
- AC-6: **Given** hobuse viis riba **When** need on ekraanil **Then** igaühel on oma värv näidise järgi: kõht täis kollane, janu sinine, energia oranž, puhtus pruun, tuju roosa (iga kahe vahe ΔE CIE76 vähemalt 15); riba tühi osa on heleda rööpana näha kogu pikkuses (vahe kaardi värvist ΔE CIE76 vähemalt 5) ning täite või selle sama tooni tumedama serva kontrast tühja osaga on vähemalt 3:1. Ribade pildid jäävad samaks (FR-006 AC-1).
- AC-7: **Given** profiili tähetüüp on suured või väikesed trükitähed **When** kuvatakse mis tahes tekst **Then** font on Nunito (SIL OFL, paksus vähemalt 700) ja selles on olemas kõik märgid, mida mängu tekstid ja ülesanded kasutavad, sh õ, ä, ö, ü, š, ž, numbrid ja tehtemärgid. Kirjatähtede font jääb samaks.
- AC-8: **Given** iga loetletud ekraan ja iga tähetüüp **When** nupp on tavaolekus, hiire all, vajutatud, valitud või fookuses **Then** kehtivad endiselt teksti kontrast 4,5:1, tekst vähemalt 24 pikslit, nupp vähemalt 48 × 48 pikslit ja nähtav fookuse rõngas (NFR-003) ning menüüpaneeli suurus (FR-035); ühelgi ekraanil ei ole eelmise kujunduse rohelisi nuppe ega beeže paneele.

### FR-037 Hiireklõps töötab igal nupul
Priority: must · Persona: Väike laps, Koolilaps, Noor, Lapsevanem · Area: Mängu käivitamine ja profiilid
Inimese klõps kestab: nupp on all kümnendik sekundit või kauem. Selline klõps peab töötama kõikjal. „Iga ekraan“ tähendab FR-036 loetelu ekraane, talu menüüpaneelil ka hammasratta ja pausi nuppu.
- AC-1: **Given** iga ekraani iga kasutatav nupp **When** hiire vasak nupp vajutatakse sellel alla ja lastakse samal kohal lahti 0,05, 0,13, 0,5 või 1 sekund hiljem (vajutus ja lahtilaskmine on eri kaadrites) **Then** nupu tegevus toimub täpselt üks kord. Enne exe andmist kasutajale kontrollitakse valmis exe-s 0,13-sekundilise klõpsuga vähemalt talu menüü, hammasratta, pausi ja seadete nuppe.
- AC-2: **Given** hiire nupp on mängu nupul alla vajutatud **When** osuti liigub enne lahtilaskmist kuni 10 pikslit, kuid jääb nupu kohale **Then** tegevus toimub ikka; kui hiir lastakse lahti väljaspool nuppu, ei juhtu midagi.
- AC-3: **Given** liugur või tekstiväli **When** liuguril klõpsatakse või seda lohistatakse 0,05–1 sekundi jooksul või tekstiväljal klõpsatakse sama kaua ja siis kirjutatakse **Then** liuguri väärtus muutub osuti kohale ja kirjutatud tähed ilmuvad väljale.
- AC-4: **Given** mängija on talus jalgsi **When** ta klõpsab paneeli nuppu või tühja kohta ja klõpsu järel on talu endiselt ekraanil (hoolitsemist, hobuse nimetamist ega nupuga alustatud teekonda ei ole pooleli) **Then** hiljemalt 0,2 sekundit pärast lahtilaskmist kõnnib tegelaskuju jälle nooleklahvide ja WASD-ga, ilma et peaks midagi muud vajutama.

### FR-038 Juhtimise leht
Priority: must · Persona: Väike laps, Koolilaps, Noor, Lapsevanem · Area: Mängu käivitamine ja profiilid
Mängus on leht „Juhtimine“, mis näitab piltidega, millega mängu juhitakse.
- AC-1: **Given** algusekraan või pausimenüü (talus ja ratsutades) **When** vajutatakse nuppu „Juhtimine“ (hiire, klaviatuuri või mängupuldiga) **Then** avaneb juhtimise leht ilma lapsevanema väravata; mäng on samal ajal peatunud. „Tagasi“, Esc ja mängupuldi B viivad tagasi sinna, kust tuldi.
- AC-2: **Given** juhtimise leht on avatud **When** seda vaadatakse **Then** iga allpool nimetatud tegevuse juures on pilt, lühike nimetus ning klaviatuuri klahvid, hiir (kui see sobib) ja mängupuldi nupp:
  - kõndimine: nooled või WASD; juhtkang või ristnupp;
  - hobuse juhtimine: nooled või WASD (üles kiiremini, alla aeglasemalt, küljele pöörab); juhtkang või ristnupp;
  - hüpe: tühik; A;
  - talu menüüsse ja tagasi: Tab; Y;
  - nupu valimine ja vajutamine: hiireklõps või nooled ja Enter; ristnupp ja A;
  - hobuse hoolitsemine: hiirega hobuse kohal liigutamine või see klahv ja nupp, mis mängus tegelikult töötab;
  - selgituse vahelejätmine: E; X;
  - paus ja tagasi: Esc; menüünupp.
- AC-3: **Given** lehel näidatud klahv või mängupuldi nupp **When** see vajutatakse vastavas olukorras **Then** juhtub lehel kirjutatu; lehel ei ole ühtegi klahvi, mis mängus ei tööta.
- AC-4: **Given** ekraan on 1920 × 1080 ja mis tahes tähetüüp **When** leht avatakse **Then** kõik mahub kerimata ära ning tegevused loetakse ette nagu muud tekstid (FR-019).

### FR-039 Oma graafikavalikud ja resolutsioon
Priority: must · Persona: Lapsevanem · Area: Lapsevanema seaded
Valmis tasemete kõrval saab lapsevanem pildi osad ise valida, et pilt oleks ilusam või arvutile kergem. Seadete graafika real on „madal“, „keskmine“, „kõrge“ ja „oma“ ning nupp „Graafika täpsemalt“, mis avab graafika lehe.

Valikud graafika lehel:
- **Resolutsioon** on 3D-pildi suurus võrreldes ekraaniga (aknas mängides aknaga): 50, 60, 75, 85, 100, 125 ja 150 %. Iga valiku juures on selle suurus pikslites, nt „75 % · 1440 × 810“. Üle 100 % valikuid pakutakse ainult siis, kui 3D-pilt ei tule laiem kui 3840 pikslit. Ekraani enda (Windowsi) resolutsiooni mäng ei muuda.
- **Varjud**: väljas, lihtsad, keskmised, täpsed (kolm viimast on samad mis tasemetel madal, keskmine ja kõrge).
- **Servade silumine**: väljas, 2×, 4×.
- **Muru**: hõre, keskmine, tihe (samad mis kolmel tasemel).
- **Täisekraan** (sees, väljas) ja **akna suurus**: väga väike 1024 × 576, väike 1280 × 720, keskmine 1600 × 900, suur 1920 × 1080, väga suur 2560 × 1440.

- AC-1: **Given** kehtib valmis tase **When** graafika leht avatakse **Then** iga osa juures on valitud selle taseme väärtus (resolutsioon: 60, 85 või 100 %; silumine: väljas, 4× või 4×).
- AC-2: **Given** graafika leht on avatud **When** lapsevanem muudab resolutsiooni, varje, silumist või muru **Then** muutub ainult see osa, muutus on 3D-pildis hiljemalt 1 sekundi pärast ilma taaskäivitamiseta ning tasemeks saab „oma“, mille ülejäänud osad on samad mis enne muutmist.
- AC-3: **Given** iga resolutsiooni valik **When** see kehtib **Then** 3D-pilt joonistatakse nimetatud suuruses (±1 piksel) ning menüüd ja tekstid jäävad sama suureks ja teravaks (FR-034 AC-4).
- AC-4: **Given** kehtib „oma“ **When** lapsevanem valib „madal“, „keskmine“ või „kõrge“ (seadetes või graafika lehel) **Then** kõik neli pildi osa on kohe selle taseme väärtustega; hiljem „oma“ valides tulevad tagasi viimased oma valikud. Kui oma valikuid ei ole tehtud, võetakse aluseks parajasti kehtiv tase.
- AC-5: **Given** täisekraan on väljas **When** valitakse akna suurus **Then** akna sisu on hiljemalt 1 sekundi pärast selle suurusega ning kogu aken koos tiitliribaga on ekraani tööala sees. Pakutakse ainult suurusi, mis tööalasse mahuvad; väikseimat pakutakse alati ja vajadusel tehakse aken veel väiksemaks. Esimesel korral on aken suurim, mis mahub. Kui täisekraan on sees, ei saa akna suurust valida ja lehel on kirjas, et see kehtib aknas mängides.
- AC-6: **Given** valikud on tehtud **When** mäng suletakse ja avatakse uuesti või vahetatakse mängijat **Then** kehtivad samad valikud: need on arvuti seaded failis `seaded.json`, mitte mängija juures. Kui fail puudub, on katki või mõni väärtus ei ole lubatud, kasutatakse selle asemel vaikimisi väärtust („keskmine“, täisekraan) ja mäng käivitub. Kui mängu kaust viiakse arvutisse, kus salvestatud akna suurus või üle 100 % resolutsioon ei sobi, kasutatakse suurimat sobivat.
- AC-7: **Given** mis tahes valikute kombinatsioon **When** mängitakse **Then** kehtivad FR-034 AC-1 (samad mudelid, animatsioonid, maapind ja taevas; varju võib puududa ainult valikuga „väljas“) ja FR-034 AC-5 (sama sõit annab sama tulemuse).
- AC-8: **Given** ekraan on 1920 × 1080 ja taustal on talu või sõit **When** graafika leht on avatud **Then** see katab kuni poole ekraani laiusest, ülejäänud osas on 3D-pilt tumendamata näha ja kõik valikud mahuvad kerimata ära. Lehel on kirjas, et väiksem resolutsioon ja lihtsamad varjud teevad mängu kiiremaks ning hakkimise korral aitab „madal“. „Tagasi“, Esc ja mängupuldi B viivad seadetesse.
- AC-9: **Given** ettelugemine on sees **When** valik saab fookuse **Then** loetakse ette selle nimi (nt „75 protsenti“, „väike“); pikslite arve ette ei loeta.
- AC-10: **Given** `JUHEND.md` **When** seda loetakse **Then** seal on kirjas graafika valikud, mida valida aeglases ja mida kiires arvutis, ning et kui mäng pärast muutmist ei avane, siis taastab faili `seaded.json` kustutamine tavalised arvuti seaded (ka valjused) ja mängijad jäävad alles.

## 5. Mittefunktsionaalsed nõuded (Non-functional requirements)
- NFR-001 Paigatavus: kui Godot avaldab turvaparanduse või meie koodi/varusid muudetakse, ehitab CI uue exe, käivitab kõik testid ja avaldab väljalaske kokku kuni 25 minutiga ilma käsitsi sammudeta (kasutaja otsus 5AA218FF). Ainus käsitsi samm on kasutaja jah-sõna, kui seda on vaja (allpool); selle ootamist 25 minuti sisse ei arvata. Godoti versioon ja CI tegevused on lukustatud täpse versiooni või räsiga ning Renovate pakub uuendusi automaatselt (uus versioon ootab 3 päeva, SMB-DEP-8).
  - **Väike mootoriuuendus** on muudatus, kus Godoti stabiilse versiooni numbris muutub ainult viimane osa (nt 4.5 → 4.5.1 või 4.5.1 → 4.5.2) ja kõik muu, millest mäng tehakse (kood, varud, projekti-, impordi- ja ekspordiseaded), on sama mis viimases väljalaskes, mille kohta kehtib kasutaja jah-sõna. Kõik muud Godoti uuendused on suuremad.
  - Väike mootoriuuendus ühendatakse ja avaldatakse automaatselt kohe, kui kõik automaatsed testid ja turvakontrollid on läbitud; välimust ja kiirust kontrollitakse pärast väljalaset (järelkontroll, NFR-015).
  - Kõik muu, sealhulgas graafika muudatus, suurem mootoriuuendus või väike mootoriuuendus koos mõne muu mängu muudatusega, avaldatakse alles siis, kui kiirus on mõõdetud (NFR-008) ja kasutaja jah-sõna on selle versiooni kohta kirjas (NFR-015). Ilma selleta CI väljalaset ei tee. Esimene väljalase vajab alati jah-sõna.
  - Uuendus, mis muudab ainult ehitamise või testimise tööriistu, ühendatakse pärast teste automaatselt, kuid uut väljalaset sellest ei tehta; see läheb kaasa järgmise väljalaskega.
- NFR-002 Sõltuvuste eelarve: mängus on käitusajal ainult Godoti mootor (ekspordimall); ühtegi lisamoodulit (addon, GDExtension) mängu sisse ei panda. Arendusaegsed tööriistad (nt testiraamistik) on lukustatud ja põhjendatud ADR-is. Ülempiir 15 otsest sõltuvust (SMB-DEP-5); uue sõltuvuse asemel lõigatakse pigem funktsioon.
- NFR-003 Ligipääsetavus: mängu menüüd ja tekstid järgivad WCAG 2.2 AA põhimõtteid, mis mängule kohalduvad: teksti kontrast vähemalt 4,5:1 ja ikoonidel 3:1; kõik menüüd on kasutatavad ainult klaviatuuri, ainult hiire või ainult mängupuldiga ja fookus on selgelt näha; ühtegi infot ei edastata ainult värviga; midagi ei vilgu kiiremini kui 3 korda sekundis; arvutusülesannetel pole ajapiirangut; nupud on vähemalt 48 × 48 pikslit ja tekst vähemalt 24 pikslit kõrge 1920 × 1080 ekraanil; ettelugemine katab kõik tekstid (FR-019).
- NFR-004 Andmete asukoht: kõik andmed (profiilid, edenemine, seaded) jäävad ainult sellesse arvutisse, mängu kausta või varukausta (FR-022). Mäng ei saada midagi kuhugi; ELi andmeasukoha nõue on seega täidetud.
- NFR-005 Käituskeskkond ja eluea lõpp: mootor on Godot 4 uusim stabiilne versioon arenduse alguses, lukustatud täpse versioonini, kood GDScriptis (mitte C#, et exe ei vajaks .NET-i). Kui lukustatud Godoti versioon ei saa enam parandusi, viiakse mäng 3 kuu jooksul uuemale versioonile; plaan on kirjas RUNBOOK.md-s. Windows 10 tootjatugi on lõppenud: mäng toetab Windows 10 22H2 seni, kuni Godot seda toetab, ja RUNBOOK.md ütleb, millal tugi lõpeb.
- NFR-006 Kaasaskantavus: mäng on üks Windows x64 exe-fail, mille sisse on pakitud kõik mängu andmed. Paigaldust, administraatoriõigusi ega registrikirjeid pole vaja. Kui exe kaustas saab kirjutada, kirjutab mäng ainult oma kausta (salvestused, seaded, logi); mujale (nt %APPDATA%) ei teki ühtegi faili. Mäng töötab ka mälupulgalt.
- NFR-007 Suurus: exe-fail on kuni 800 MB.
- NFR-008 Jõudlus: miinimumnõuetega arvutis (4-tuumaline protsessor, 8 GB mälu, Intel Iris Xe graafika) on graafikakvaliteedil „madal“ 1920 × 1080 ekraanil ratsutamisel vähemalt 30 kaadrit sekundis; mäng jõuab algusekraanini SSD-lt kuni 15 sekundiga. Mõõdetakse automaatse võrdlusstseeniga, mis kirjutab kaadriajad faili; tulemused kontrollitakse viitearvutil enne väljalaset, väikese mootoriuuenduse (NFR-001) puhul järelkontrollis (NFR-015).
  - Võrdlusstseen käivitub ühe käsuga, ei vaja mängijat ega muuda profiile. See mõõdab 1920 × 1080 ekraanil viit vaadet: talu, hobuse lähivaade, Ponirada (samm, traav ja galopp), hüpe üle tõkke ja Niidurada. Iga vaade kestab vähemalt 10 sekundit, hüppevaates hüppab hobune kogu aeg järjest, ja ekraani sagedus kiirust ei piira.
  - Tulemusfailis on iga vaate ja iga kvaliteeditaseme keskmine kaadrisagedus, aeglasima 1 % kaadrite aeg, aeg algusekraanini ning protsessori ja graafikakaardi nimi. Profiilinimesid failis ei ole.
  - Nõue on täidetud, kui tasemel „madal“ on Poniraja, hüppe ja Niiduraja keskmine igaühes vähemalt 30 kaadrit sekundis ja algusekraanini jõutakse kuni 15 sekundiga. Kui mõni arv ei täida nõuet, väljalaset ei tehta; kui see selgub alles järelkontrollis, võetakse väljalase tagasi (NFR-015).
  - Tasemete „keskmine“ ja „kõrge“ arvud näidatakse kasutajale koos piltidega (NFR-015); neile piirarvu ei ole. Kui vaikimisi tase „keskmine“ jääb mõnes vaates alla 30, öeldakse see kasutajale eraldi välja.
  - Lapsevanema oma valikutele (FR-039) kiiruse nõuet ei ole ja võrdlusstseen neid ei mõõda: see mõõdab ainult kolme valmis taset täisekraani suuruses 1920 × 1080.
  - Viitearvuti on kasutaja arvuti (Ryzen 5 5500U, integreeritud Radeon). CI-s, kus graafikakaarti ei ole, kontrollitakse ainult, et võrdlusstseen jõuab lõpuni ja kirjutab kõik vaated faili.
- NFR-009 Platvorm: Windows 11 x64 ja Windows 10 22H2 x64. Teisi platvorme esimeses versioonis ei toetata.
- NFR-010 Keel: kogu mängu tekst on eesti keeles; kõik tekstid on ühes tõlkefailis (Godoti sisseehitatud tõlkesüsteem), et hiljem saaks lisada teisi keeli (SMB-UX-4).
- NFR-011 Varude litsentsid: igal 3D-mudelil, tekstuuril, helil, muusikapalal, fondil ja häälefailil on allikas ja litsents varude nimekirjas. Lubatud on CC0, CC BY 4.0, SIL OFL ja MIT/BSD-laadsed litsentsid; muud ainult kasutaja otsusega. Mängu kaustas on fail LITSENTSID.txt kõigi autorite ja litsentsidega. CI ebaõnnestub, kui mõnel varul pole kirjet.
  - Kasutaja otsusega lubatud ainus erand on häälefailid (`assets/voice/`): CC BY-NC-SA 4.0 (otsused 389EC9B3 ja 776DBE82).
  - Uue graafika mudelid ja tekstuurid võetakse ainult juba alla laaditud failidest (Quaternius ja ambientCG, CC0) või tehakse projektis. Mängu lähevad ainult kasutatud failid. Iga mudelikogu kohta on kirjas selle lehe aadress ja litsentsifaili sisu; kahe kogu litsentsifail (loodus ja tegelased) nimetab teist sama autori kogu, seega kontrollitakse nende CC0 üle ka kogu lehelt.
- NFR-012 Tarneahel: iga väljalase sisaldab exe-faili, SHA-256 kontrollsummat, SBOM-i (CycloneDX) ja allkirjastatud päritolutõendit (sigstore, tasuta). Windowsi Authenticode-allkirja ei ole (vt „Sinu eest otsustatud“); väljalaske juhend (eesti keeles) selgitab SmartScreeni hoiatust ja kontrollsumma kontrolli.
- NFR-013 Testitavus: mängu loogika (ülesanded, raskus, ribad, salvestus, tähed, autasud) on eraldatud 3D-stseenidest, nii et vastuvõtutestid jooksevad CI-s ilma ekraanita (Godot headless) Windowsi masinal.
- NFR-014 Töökindlus: tundmatu viga mängu ajal ei kaota salvestatud edenemist (FR-021 AC-3) ega näita lapsele tehnilist veateadet; logisse kirjutatakse viga ilma profiilinimedeta.
- NFR-015 Välimuse kinnitamine piltide järgi: enne väljalaset vaatab kasutaja kindla komplekti pilte ja ühe video ning ütleb, kas välimus sobib. Ilma tema jah-sõnata väljalaset ei tehta. Ainus erand on väike mootoriuuendus (NFR-001), mille puhul küsitakse sama kinnitust pärast väljalaset (kasutaja otsus FAAFEA1A).
  - Järelkontroll: väikese mootoriuuenduse väljalaskega koos tekib projekti GitHubi lehele automaatselt teade (issue), kus on väljalaske versioon, Godoti vana ja uus versioon, tähtaeg 7 päeva pärast väljalaset ning juhis, kuidas teha pildid, video ja kiiruse mõõtmine. Selle aja jooksul näidatakse kasutajale uue versiooniga tehtud pilte, videot ja kiiruse arve ning ta ütleb, kas need sobivad.
  - Kui järelkontrollis ütleb kasutaja ei või kiirus ei täida nõuet NFR-008, võetakse väljalase tagasi RUNBOOK.md juhendi järgi (eelmine väljalase on jälle uusim) ja järgmine versioon, ka väike mootoriuuendus, avaldatakse alles pärast kasutaja jah-sõna.
  - Kui tähtaeg möödub vastuseta, jääb teade avatuks ja väljalase alles; vaikimist jah-sõnaks ei loeta. Järgmised väikesed mootoriuuendused ilmuvad edasi ja järelkontroll tehakse kõige uuema versiooniga.
  - Pildid ja video tehakse mängust endast ühe käsuga, alati samadest kaamerakohtadest, 1920 × 1080, tasemel „keskmine“, kui pole öeldud teisiti. Kus näidises on sama vaade, näidatakse näidise pilti kõrval.
  - Pilt 1: talu üldvaade (näidise „talu“). Pilt 2: tall, poni ja hobune boksikohtadel, menüüpaneel avatud. Pilt 3: hobune lähedalt (näidise „portree“). Pilt 4: kuus karvavärvi kõrvuti (näidise „karvad“).
  - Pilt 5: tegelaskuju ja hobune aedikus värava juures. Pilt 6: hobuse harjamine. Pilt 7: kõhuvaluga hobune puhkamas. Pilt 8: ratsanik küljelt lähedalt, näha iste, sadul, kiiver ja ohjad.
  - Pilt 9: Ponirada sadulast (näidise „sadul“). Pilt 10: hüpe küljelt (näidise „hype“). Pilt 11: latt kukub maha. Pilt 12: Niidurada sadulast pöörde juures. Pilt 13: pildi 9 vaade kolmel kvaliteeditasemel kõrvuti.
  - Kasutajaliidese pildid (paneel on näha ka piltidel 2 ja 6): Pilt 14: uue mängija loomine, kõik valikud tehtud. Pilt 15: aediku ukse ülesanne piltidega vanuserühmale 5–6 (näidise „liides“). Pilt 16: lapsevanema seaded. Piltidel on väljamõeldud nimed.
  - Helid: samal ajal kuulab kasutaja mängus läbi talli, talu, väljaku ja niidu helid ja muusika ning ütleb, kas midagi häirib. Kui helifailid ei ole pärast viimast jah-sõna muutunud, ei ole seda vaja korrata.
  - Video (kuni 1 minut): samm, traav, galopp, puhas hüpe ja mahaaetud latt, küljelt ja sadulast.
  - Automaatselt kontrollitakse, et nõutud asjad on olemas ja õiges kohas (FR-030 kuni FR-036). Ainult kasutaja hindab: kas üldmulje on loomulähedane ja näidise tasemel; kas menüüd on moodsad ja õhulised nagu näidisel; kas hobune, lakk ja saba on lähedalt piisavalt head; kas ratsaniku iste ja sadul näevad loomulikud välja; kas traav, galopp ja hüpe liiguvad usutavalt ega libise; kas lamav hobune mõjub rahulikult; kas valgus ja värvid sobivad.
  - Kasutaja vastus salvestatakse otsusena koos piltide räsidega. Kui ta mõne pildi tagasi lükkab, parandatakse see ja talle näidatakse komplekti uuesti.

## 6. Turve ja privaatsus (Security & privacy)
- SEC-001 Andmete liigitus: profiil sisaldab lapse eesnime või hüüdnime, valitud pilti, vanuserühma, mängu edenemist ja seadeid. See on lapse isikuandmestik, mis jääb ainult kohalikku arvutisse. Muud isikuandmeid (sünnikuupäev, perekonnanimi, fotod, hääl) ei küsita ega salvestata. Nime väljal on vihje „Võid kasutada hüüdnime“.
- SEC-002 Võrguühendust ei ole: mäng ei ava ühtegi võrguühendust (ei telemeetriat, uuenduste kontrolli, reklaame, oste, kontosid ega veebilinke). Koodis ei kasutata Godoti võrguklasse (HTTPRequest, HTTPClient, StreamPeerTCP, PacketPeerUDP, WebSocket, ENet jms); CI kontrollib seda.
- SEC-003 Salvestusfailid on usaldamatu sisend, sest neid kopeeritakse arvutite vahel: profiil on UTF-8 JSON, mida kontrollitakse skeemi järgi; fail on kuni 1 MB; tundmatud väljad jäetakse kõrvale ja lubatud vahemikust väljas väärtused lükatakse tagasi (FR-024). Salvestuskaustast ei laadita kunagi Godoti ressursse, stseene ega skripte (.tres, .res, .tscn, .gd, .pck), sest need võivad käivitada koodi.
- SEC-004 Logid ei sisalda profiilinimesid ega muid isikuandmeid; logi on mängu kaustas, kuni 1 MB, ja vanim logi kustutatakse. Veaaruandeid kuhugi ei saadeta.
- SEC-005 Lapsevanema värav (FR-025) on lapselukk, mitte turvamehhanism; see on nii ka dokumenteeritud. Profiili kustutamine on ainult värava taga.
- SEC-006 Säilitamine: profiil säilib, kuni lapsevanem selle kustutab (FR-026 AC-4); kustutamine eemaldab ka varufaili. Rikutud failid (`.rikutud`) jäävad alles, kuni lapsevanem need käsitsi kustutab, ja seadetes on see kirjas.
- SEC-007 Väljalaske terviklus: exe ehitatakse ainult CI-s puhtast lähtekoodist; kontrollsumma ja päritolutõend avaldatakse koos exe-ga (NFR-012).
- SEC-008 Ohumudel: enne väljalaset on kaustas `.factory/adr/` lühike kirjalik ohumudel, mis katab vähemalt salvestusfailid, allalaaditud mudelid ja tekstuurid, ehitamise ja väljalaske. Varasem nõusolek ilma selleta minna kehtis ainult nõuete versioonile 1 (B962569E).

## 7. Väljaspool ulatust (Out of scope)
Esimesse versiooni ei kuulu (hilisemad etapid koondkirjelduse järgi):
- Lassoga püüdmine, metsikud karjad ja 8 taltsutamisetappi (etapp 2).
- Turg, raha, pood, varustusepood, mängija riiete ja hobuse varustuse ostmine ja värvimine; ratsapiits (etapp 2).
- Hobuseveoauto ja haagised, päev ja öö, kell ekraanil, aastaajad ja ilm (etapid 2–3).
- Piirkonnad Niidukari, Stepp, Mets, Mägi, Linn ja turg, Võluorg; rajad 3–5 ja lõppboss (etapp 3).
- Rajaehitaja, talli laiendamine ja ülaltvaatega talu planeerimine (etapp 3).
- Varsad, aretus, kleebiseraamat ja kollektsioon (etapid 3–4).
- Mitmikmäng: jagatud ekraan, kordamööda võistlus, ühine talu (etapp 3); võrgumäng.
- Vanemate rühmade majandusosa: töötajad, tehnoloogiapuu, ekspeditsioonid, AI-konkurendid, oksjonid, juhuslikud sündmused (etapp 4).
- Ükssarvik ja pegasus, hooajapeod (etapp 4).
- Täiendused: juhendaja Tiiu ja koer Muri, hobuse iseloom ja päevik, trikid, päeva ülesanded, fotorežiim, peidetud aarded, rõõmuüllatused (rajal jänes, vikerkaar).
- Androidi ja teiste platvormide versioonid; Windowsi tasuline digiallkiri; eraldi täiskasvanute tase.
- Graafika muudatuses: uus mängusisu, uued kohad või tegevused, talli sisevaade, lapse või eraldi poisi mudel, karvane või juustest lakk ja saba, ilmastik ning uute mudelite allalaadimine.
- Muud varasemate ülevaatuste märkused (nt eksitav teade, kui hobune on tallis, ja vihje kõndimise ning menüü vahetamise kohta) jäävad eraldi järeltööks; siia kuulub neist ainult menüüpaneeli suurus (FR-035).
- Internet, kontod, ostud mängus, reklaamid, andmete kogumine (alati välja jäetud, SEC-002).

## 8. Lahtised küsimused (Open questions)
Lahtisi küsimusi ei ole. Kõik otsused on tehtud soovitatud vaikimisi valikuga ja on kirjas allpool; neid saab ülevaatusel muuta.

## 9. Sinu eest otsustatud (Decided for you)
Hiire, juhtimise lehe ja graafika kohta (nõuete versioon 7):
- Kolm valmis taset jäävad ja nende kõrvale tuleb „oma“. Miks: enamasti piisab ühest vajutusest, kuid soovi korral saab kõike ise seada. Alternatiiv: ainult üksikud valikud, ilma valmis tasemeteta.
- Resolutsioon tähendab mängumaailma pildi suurust, 50–150 % ekraanist; menüüd ja tekstid jäävad alati teravaks. Miks: ekraani enda resolutsiooni mängumootor ei muuda ja nii jääb tekst väikese resolutsiooniga loetavaks. Alternatiiv: muuta resolutsiooni Windowsi seadetes, siis on ka tekst udune.
- Aknas mängides saab valida ka akna suuruse viie seast. Alternatiiv: akent saab ainult hiirega venitada.
- Ise saab valida nelja asja: resolutsioon, varjud, servade silumine ja muru. Miks: neist on aru saada ja just need muudavad pilti ja kiirust. Alternatiiv: rohkem valikuid (nt kaadrisageduse piirang), mis teevad lehe keerulisemaks.
- Varjud saab oma valikutes päris välja lülitada, kuigi valmis tasemetel on need alati. Miks: see teeb nõrgas arvutis mängu kergemaks. Alternatiiv: varjud jäävad alati alles.
- Muudatus on kohe pildis näha ja „keskmine“ taastab tavalise pildi ühe vajutusega. Miks: ükski valik ei tee menüüsid loetamatuks, seega kinnitust ei küsita. Alternatiiv: iga muudatuse järel küsida „Kas jätan nii?“.
- Graafika valikud jäävad lapsevanema värava taha ja kehtivad kõigile selle arvuti mängijatele. Alternatiiv: igal mängijal oma graafika või valikud ilma väravata.
- Kiiruse lubadus (vähemalt 30 kaadrit sekundis) kehtib tasemele „madal“; oma valikute kiirust ei lubata. Miks: kombinatsioone on liiga palju. Alternatiiv: keelata valikud, mis võivad olla aeglased.
- Juhtimise leht avaneb pausimenüüst ja algusekraanilt, ilma väravata. Miks: seda vajab ka laps. Alternatiiv: ainult juhendifailis, kus klahvid on juba kirjas.
- Kinnitamise pilte juurde ei tule; hiirt, juhtimise lehte ja graafika lehte proovid mängus ise. Alternatiiv: lisada kaks pilti.

Kaasa keerava vaate ja hobuste mälumise kohta (nõuete versioon 6):
- Vaade keerab rahulikult: pööre küljele võtab kuni poolteist sekundit, ümberpööre kuni kaks ja pool sekundit. Miks: kiirem keeramine võib lapsel pea ringi ajada. Alternatiiv: kiirem või aeglasem vaade.
- Kui tegelane seisab, siis vaade ei keera. Miks: seistes on pilt rahulik. Alternatiiv: vaade keerab ka seistes lõpuni selja taha.
- Klahvid tähendavad seda, mida laps ekraanil näeb: üles on edasi, vasakule on vasakule, alla on tagasi enda poole. Alternatiiv: vasak ja parem ainult keeravad tegelast kohapeal, mis on väikesele lapsele raskem.
- Kui laps hoiab üht klahvi all, kõnnib tegelane otse edasi ega hakka ringi käima. Uueks pöördeks vajutab laps klahvi uuesti. Alternatiiv: klahvi hoidmine pöörab tegelast kogu aeg.
- Alla vajutades pöörab tegelane ringi ja vaade keerab ühe rahuliku kaarega tema selja taha. Miks: nii on alati näha, kuhu minnakse. Alternatiiv: vaade jääb paigale ja tegelane kõnnib vaataja poole.
- Nupuga kohta minnes ja hobust käekõrval viies keerab vaade samamoodi kaasa; kohale jõudes on vaade sama mis praegu. Alternatiiv: nupuga minnes vaade ei keera.
- Mälumine on kõige valjem hobuse kõrval (kuni 2 meetrit), talli ees veidi vaiksem, aedikus vaevu kuulda ning väljakul ja niidul vaikne. Alternatiiv: heli kaob juba enne aedikut.
- Linnulaul kostab kõikjal õues ühtemoodi, ka talli ees koos mälumisega. Alternatiiv: talli ees linde ei ole, nagu praegu.
- Hirnumine ja turtsumine on igal pool ühtemoodi kuulda. Miks: nii annab hobune lapsele märku, et tal on midagi vaja. Alternatiiv: ka need jäävad kaugel vaiksemaks.
- Kinnitamise pilte ja videot juurde ei tule. Kaasa keeravat vaadet ja mälumist proovid mängus ise. Alternatiiv: lisada videosse kõndimise lõik.

Uue kasutajaliidese ja helide kohta (nõuete versioon 5):
- Näidis määrab välimuse, mitte sisu: nuppude nimed, valik ja paigutus jäävad samaks. Miks: tekstid on juba ette loetud ja läbi katsetatud. Alternatiiv: teha ka menüüde sisu näidise järgi ümber.
- Janu ribal jääb pildiks veeämber ja tuju ribal naerunägu, kuigi näidisel on tilk ja süda. Miks: need pildid on varem kinnitatud. Alternatiiv: vahetada ka pildid.
- Heledatel piltidel ja ribadel (kollane, oranž, sinine) võib olla sama tooni tumedam serv. Miks: näidise kollane ja oranž on valgel nii heledad, et nõrgema nägemisega mängija ei näe, kui täis riba on. Alternatiiv: täpselt näidise värvid, halvema nähtavusega.
- Trükitähtede font on Nunito, sama mis näidisel; käekirjafont ei muutu. Alternatiiv: jätta praegune font.
- Enne väljalaset vaatad 16 pilti senise 13 asemel: juurde tulevad uue mängija loomine, aediku ukse ülesanne ja seaded. Miks: muidu kinnitaksid versiooni enamikku menüüsid nägemata. Alternatiiv: jääda 13 pildi juurde.
- Kõik mängu helid ja muusika vahetatakse päris salvestiste vastu, mitte ainult piiksuv linnulaul. Miks: nõue lubas päris helisid algusest peale. Alternatiiv: vahetada ainult linnulaul.
- Taustahelid on vähemalt 30 sekundit ja muusika vähemalt 60 sekundit pikk, ilma kuuldava ühenduskohata; kõrgete üksikute toonide osa on piiratud. Miks: praegune linnulaul kordub iga 8 sekundi järel. Alternatiiv: hinnata ainult kuulates.
- Kuulad helid enne väljalaset mängus ise üle. Miks: masin ei oska öelda, kas heli on meeldiv. Alternatiiv: ainult automaatne mõõtmine.
- Seaded avanevad nii, et üks liigne Enter ei muuda lapse vanuserühma. Alternatiiv: küsida vanuserühma muutmisel lisakinnitust.

Mootoriuuenduste ja välimuse paranduste kohta (nõuete versioon 3):
- Väike mootoriuuendus on see, kus muutub ainult versiooninumbri viimane osa (nt 4.5.1 → 4.5.2) ja mängus endas ei muutu midagi muud. Miks: sellised versioonid sisaldavad peamiselt veaparandusi. Alternatiiv: lubada automaatselt ka suuremad uuendused, mis võivad pilti muuta.
- „Varsti pärast“ tähendab 7 päeva: mootoriuuenduse ilmumisel tekib GitHubi automaatselt teade ja selle aja jooksul vaatad pilte, videot ja kiirust. Alternatiiv: lühem või pikem tähtaeg.
- Kui välimus või kiirus pärast väikest uuendust ei sobi, on eelmine versioon jälle uusim, kuni parandus on sinu jah-sõna saanud. Miks: lapsed ei jää katkise versiooniga mängima. Alternatiiv: jätta uus versioon üles, sest selles on turvaparandus.
- Kui sa 7 päeva jooksul ei jõua vaadata, jääb versioon üles ja teade ootab; ka järgmised väikesed uuendused ilmuvad. Miks: valisid, et väikesed uuendused ilmuvad ise. Alternatiiv: peatada uuendused, kuni oled vaadanud.
- Ainult ehitamise tööriistade uuendusest uut mänguversiooni ei tehta. Miks: mängus ei muutu midagi. Alternatiiv: avaldada iga kord uus versioon.
- Lamava hobuse mõlemad tagajalad on tihedalt vastu keret (kuni 15 cm üle küljejoone). Alternatiiv: jätta mõõt lahti ja hinnata ainult pildi järgi.
- Blondid juuksed muutuvad loomulikumaks nii 3D-tegelasel kui ka näopildil. Miks: tegelane peab valitud näoga kokku sobima. Alternatiiv: muuta ainult 3D-tegelast, aga siis pilt ja tegelane erinevad.
- Ratsanik kallutab end hüppes puusast 20–45° ette ja jääb sadulasse. Miks: nii ei muutu kinnitatud nõue, et ta sadulast lahti ei tule. Alternatiiv: ratsanik tõuseb hüppes jalustele, nagu päris ratsutaja.

Uue graafika kohta (nõuete versioon 2):
- Traavi animatsioon tehakse ise hobusemudeli luustikuga. Miks: mudelil traavi ei ole ja mängus on see üks kolmest kiirusest. Alternatiiv: kasutada traavi asemel kiirendatud sammu, mis näeks vale välja.
- Kõhuvaluga hobune lamab rahulikult, jalad kere all; ka see asend tehakse ise. Miks: mängu tekst ja hääl ütlevad, et hobune heidab puhkama. Alternatiiv: hobune seisab, pea all, aga siis ei sobi hääl pildiga.
- Tegelaskuju on kõigil sama naise mudel mis näidises, lapse pikkuseks vähendatud; nahatoon ja juuksevärv tulevad profiili näost. Miks: alla laaditud failides ei ole lapse ega poisi mudelit. Alternatiiv: otsida hiljem poisi mudel, mis tähendab uut allalaadimist.
- Poni on sama mudel mis hobune, 70–80 % suurune. Alternatiiv: eraldi ponimudel, mida meil ei ole.
- Hobune hüppab nüüd nähtavalt üle tõkke ja mahaaetud latt kukub. Miks: praegune 3D-vaade seda ei näita, kuigi reeglid seda ütlevad. Alternatiiv: jätta hüpe nähtamatuks.
- Kõik kvaliteeditasemed näitavad sama maailma; „madal“ on ainult vähem terav, vähema rohu ja lihtsamate varjudega. Alternatiiv: jätta „madalal“ puud või varjud ära, mis on kiirem, aga koledam.
- Kiirust mõõdab automaatne võrdlusstseen, kus on ka hüpe. Kiiruse nõue ise jääb samaks: vähemalt 30 kaadrit sekundis tasemel „madal“. Alternatiiv: mõõta jälle käsitsi.
- Viitearvuti on sinu arvuti. Miks: see on kohe käepärast ja näidis mõõdeti samas arvutis; selle protsessor ja graafikakaart on teised kui nõudes nimetatud miinimumarvutil, seega ei tõesta tulemus täpselt miinimumarvuti kiirust. Alternatiiv: leida mõõtmiseks Intel Iris Xe graafikaga arvuti.
- Enne väljalaset (väikese mootoriuuenduse puhul pärast seda) vaatad 13 pilti (versioonist 5 alates 16) ja kuni ühe minuti pikkust videot ning ütled, kas välimus sobib. Miks: ilu ja loomulikku liikumist ei saa automaatselt kontrollida. Alternatiiv: ainult automaatsed kontrollid.
- Menüüpaneel tehakse kitsamaks (kuni veerand ekraanist) ja kõik nupud mahuvad kerimata ära. Miks: muidu jääb uus maailm paneeli taha. Alternatiiv: jätta paneel praeguseks.
- Enne väljalaset kirjutatakse lühike ohtude ülevaade. Miks: sinu nõusolek ilma selleta minna kehtis ainult versioonile 1. Alternatiiv: võtta sama risk uuesti.

Varasemast (nõuete versioon 1, muutmata):
- Esimene versioon on etapp 1 „Mängitav tuum“: profiilid, kodutalu, poni ja hobune, hoolitsemine viie ribaga, aediku uks arvutusega, ratsutamine ja 2 rada, salvestamine, helid ja ettelugemine. Miks: koondkirjeldus ise soovitab nii ja laps saab mängitava exe kõige kiiremini. Alternatiiv: võtta kohe sisse ka etapp 2 (püüdmine, taltsutamine, turg) või kogu mäng, mis lükkab esimese mängitava versiooni mitu korda edasi.
- Mängu nimi on „Mustangimaa“. Miks: dokumendis pakutud ja projekti nimi. Alternatiiv: muu nimi.
- Ettelugemine tehakse eestikeelse kõnesünteesiga, mis genereeritakse ette helifailideks ja pannakse mängu sisse; failid saab hiljem vahetada päris häälega salvestiste vastu. Miks: ei maksa midagi ega vaja mängus internetti. Alternatiiv: häälnäitleja (tasuline) või pereliige salvestab tekstid ise.
- Mitmikmängu (jagatud ekraan) esimeses versioonis ei ole; see tuleb etapis 3. Miks: hoiab esimese versiooni väiksena. Alternatiiv: jagatud ekraan kohe, mis lisab palju tööd.
- Android jääb hilisemaks; mäng tehakse Godotis, et see oleks hiljem võimalik. Alternatiiv: Android kohe.
- Ükssarvik ja pegasus on mängu lõpus Võluorus (etapp 4). Alternatiiv: saadaval kohe algusest.
- Vanim rühm on 13+, eraldi täiskasvanute taset ei tehta. Alternatiiv: lisada täiskasvanute tase.
- Ülaltvaatega talu planeerimist esimeses versioonis ei ole. Alternatiiv: lisada see kohe.
- Kasutatakse ainult tasuta vabalitsentsiga 3D-mudeleid, helisid, muusikat ja fonte; midagi ei osteta. Miks: kulu on kasutaja otsus ja vabad varud on olemas. Alternatiiv: osta tasulised hobusemudelid ja helid (ilusam, maksab).
- Exe-faili ei allkirjastata tasulise sertifikaadiga; Windows võib esimesel käivitamisel hoiatada ja juhend selgitab, mida teha. Alternatiiv: osta koodiallkirjastamise sertifikaat (aastamaks).
- Mootor on Godot 4 ja kood GDScriptis. Miks: tasuta, ekspordib ühe exe ja hiljem Androidi, ei vaja .NET-i. Alternatiiv: Unity (litsentsitingimused) või Godot C#-ga (vajab .NET-i).
- Kõik viis vanuserühma ja nende arvutusastmed on juba esimeses versioonis; vanemate rühmade majandusosa tuleb hiljem. Alternatiiv: esimeses versioonis ainult 3–6-aastased.
- Arvutusastmed on täpselt kirjas (FR-010) ja aste tõuseb iga 2 mängutunni järel või kohe, kui 10-st 9 on õiged. Miks: koondkirjelduse reegel arvudeks tehtud, et seda saaks testida. Alternatiiv: muud piirid.
- Lapsevanema poolt vanuserühma muutmisel algab arvutamine uue rühma 1. astmest. Alternatiiv: jätta aste samaks numbriks.
- 3–6-aastastel liigub hobune rajal ise ja laps vajutab ainult hüpet; ajastuse aken on suur ja tõke helendab. Miks: koondkirjelduse „automaatne kiirus“ nii väikesele lapsele kõige lihtsam. Alternatiiv: laps juhib ka suunda.
- Niidurada avaneb, kui Ponirada on läbitud 3 tähega või lõpuni sõidetud 5 korda. Miks: laps ei jää kunagi kinni. Alternatiiv: ainult 3 tähega.
- Kuna esimeses versioonis teisi võistlejaid ei ole, antakse rosett esimese läbisõidu eest, medal tähtede järgi ja karikas kahe kuldmedali eest. Alternatiiv: autasud alles siis, kui võistlejad tulevad.
- Hobuse ribad ei lange, kui mäng on kinni. Miks: laps ei pea muretsema ega tunne süüd. Alternatiiv: ribad langevad ka päriselu ajas.
- Toit ja maiused on esimeses versioonis tasuta, sest raha tuleb etapis 2. Alternatiiv: lihtne mündisüsteem juba nüüd.
- Poni ja hobune on esimeses versioonis võrdselt sõidetavad; lapsel saab valida 6 päris hobusevärvi vahel. Alternatiiv: värvid hiljem koos värvimisega.
- Lapsevanema värav küsib korrutustehet 6–9 piires ja seda ette ei loeta. Alternatiiv: muu küsimus või PIN-kood.
- Mänguaja meeldetuletus on vaikimisi väljas; lapsevanem saab selle sisse lülitada. Alternatiiv: vaikimisi 30 minutit.
- Salvestused on JSON-failid kaustas `save` exe kõrval; kui sinna kirjutada ei saa, kasutatakse kausta Dokumendid\Mustangimaa\save. Alternatiiv: alati Dokumentide kaust (ei liigu mängu kaustaga kaasa).
- Valmis exe avaldatakse projekti GitHubi väljalasete lehel koos kontrollsummaga. Alternatiiv: muu jagamiskoht.
- Toetatakse Windows 11 ja Windows 10 22H2 (64-bitine), kuni Godot neid toetab. Alternatiiv: ainult Windows 11.
