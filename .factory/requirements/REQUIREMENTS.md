# Nõuded: Mustangimaa
Status: SIGNED_OFF · Version: 1 · Sign-off decision ID: 968CBDD7-1419-467B-A7B5-C0C8066DA005
Web interface: no

Mustangimaa esimene versioon (etapp 1 „Mängitav tuum“ mängu koondkirjeldusest). Allikas: `.factory/requirements/SOURCE-koondkirjeldus.md` (koondkirjeldus rev 20).
Nõuete märksõnad (Priority, Persona, Area, Given/When/Then) on inglise keeles, sest testid ja tööriistad loevad neid; sisu on eesti keeles.

## 1. Probleem ja eesmärgid (Problem & goals)
Lapsed tahavad mängida hobusemängu, kus saab hobuste eest hoolitseda ja nendega tõkkeid hüpata. Vanem tahab, et mäng oleks lapsesõbralik, eestikeelne, ilma interneti, reklaami ja ostudeta ning õpetaks mängu sees vanusele sobivat arvutamist. Mäng peab töötama Windowsi arvutis ilma paigalduseta ja olema koos salvestustega teise arvutisse viidav.

- G-1: 3–6-aastane laps saab mängida ilma lugemisoskuseta: kõik on piltidega ja ette loetud.
- G-2: Arvutamine on mängu osa (aediku uks avaneb õige vastusega) ja raskus kohandub lapse edenemisele.
- G-3: Laps ei kaota kunagi päriselt: vead annavad uue katse ja julgustuse, mitte karistuse.
- G-4: Mäng on üks kaasaskantav exe-fail; mängu kausta saab koos edenemisega teise arvutisse kopeerida.
- G-5: Esimene versioon on mängitav tuum, millele hilisemad etapid (taltsutamine, turg, suur maailm, vanemate rühmade majandus) lisanduvad.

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
| A-06 | Vabalitsentsiga (CC0 jms) 3D-hobusemudel koos animatsioonidega (samm, traav, galopp, hüpe) on olemas ja piisavalt hea; tasulisi varusid ei osteta. | keskmine | kõrge | „Sinu eest otsustatud“ |
| A-07 | Eestikeelne kõnesüntees (nt TartuNLP Neurokõne) annab ettelugemiseks piisava kvaliteedi ja selle väljundit tohib mängus levitada. | keskmine | keskmine | arhitektuuri otsus (ADR) |
| A-08 | Avatud litsentsiga kirjatähtede (käekirja) font, milles on õ, ä, ö, ü, š, ž, on olemas. | keskmine | madal | arhitektuuri otsus (ADR) |
| A-09 | Valmis exe avaldatakse projekti GitHubi Releases lehel, kust vanem selle alla laadib. | keskmine | keskmine | ülevaatusel |
| A-10 | Mängijaid on korraga üks; ühes arvutis on kuni 4 profiili. | kõrge | keskmine | koondkirjeldus |

## 4. Funktsionaalsed nõuded (Functional requirements)
Mõisted: **mänguaeg** on aeg, mil mäng on avatud ja ei ole pausil; **vanuserühmad** on „3–4“, „5–6“, „7–9“, „10–12“ ja „13+“; „väikesed“ tähendab rühmi 3–4 ja 5–6.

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
Priority: must · Persona: Väike laps, Koolilaps · Area: Kodutalu ja hobused
Kodutalus on tall (2 boksi), aedik väravaga, treeningväljak ja niit. Mängija tegelaskuju liigub talus ise; väikestel on lisaks pildimenüü „Kuhu lähme?“.
- AC-1: **Given** mängija on talus **When** ta kasutab nooleklahve, WASD-klahve või mängupulti **Then** tegelaskuju liigub ja kaamera järgneb talle kolmanda isiku vaates.
- AC-2: **Given** profiili vanuserühm on 3–4 või 5–6 **When** mängija valib pildimenüüst „Kuhu lähme?“ koha (tall, aedik, väljak, niit) **Then** tegelaskuju jõuab sinna ilma muu juhtimiseta.
- AC-3: **Given** mängija on talus **When** ta kõnnib vastu hoonet, aeda või muud takistust **Then** ta ei pääse sellest läbi ega kuku maailmast välja.

### FR-005 Algushobused: poni ja hobune
Priority: must · Persona: Väike laps, Koolilaps · Area: Kodutalu ja hobused
Uus profiil saab kaks hobust: ühe poni ja ühe hobuse, kumbki oma boksis nimesildiga. Laps paneb neile nime ja valib karvavärvi.
- AC-1: **Given** uus profiil **When** mäng algab esimest korda **Then** tallis on poni ja hobune ning mäng palub kummalegi nime (pakkudes valmis nime, nt „Tuisk“, mille saab ühe vajutusega võtta).
- AC-2: **Given** hobuse nimetamine **When** sisestatakse 1–20 tähte, tühikut või sidekriipsu **Then** nimi kuvatakse boksi nimesildil ja hobuse ribade juures; muu sisend lükatakse tagasi nagu FR-002 AC-1.
- AC-3: **Given** karvavärvi valik **When** ekraan avaneb **Then** saab valida vähemalt 6 päris hobusevärvi vahel (vähemalt kõrb, raudjas, hallik, kõrvik, must ja valge), värvi nimi kuvatakse ja loetakse ette ning valitud värv on hobuse 3D-mudelil näha.
- AC-4: **Given** hobusel on nimi ja värv **When** mängija lõpetab mängu ja jätkab hiljem **Then** nimi ja värv on samad.

### FR-006 Hobuse viis riba
Priority: must · Persona: Väike laps, Koolilaps · Area: Hoolitsemine
Valitud hobuse viis riba (kõht täis, janu, energia, puhtus, tuju) on alati ekraani nurgas näha. Iga riba väärtus on 0–100.
- AC-1: **Given** hobune on valitud **When** mängija on talus või ratsutab **Then** ekraani nurgas on viis riba, igaühel oma pilt (heinapall, veeämber, välk, hari, naerunägu), nii et riba saab ära tunda ka ilma värvita.
- AC-2: **Given** kõik ribad on 100 **When** möödub 20 minutit mänguaega ilma hoolitsemise ja ratsutamiseta **Then** ükski riba ei ole langenud alla 25.
- AC-3: **Given** hobune ratsutab **When** möödub 1 minut mänguaega **Then** energia ja puhtus langevad rohkem kui sama aja jooksul tallis seistes.
- AC-4: **Given** mäng on suletud **When** mäng avatakse uuesti **Then** ribad on samad, mis sulgemisel (suletud mängu ajal ribad ei lange).
- AC-5: **Given** kõht täis, janu, energia või puhtus on alla 25 **When** möödub kuni 5 sekundit **Then** hobune annab märku (hirnub või turtsub ja vaatab vastava asja poole, näiteks küna) ja riba pilt vilgub aeglaselt (kuni 1 kord sekundis).
- AC-6: **Given** vähemalt üks neljast teisest ribast on alla 25 **When** möödub 1 minut mänguaega **Then** tuju langeb; kui kõik teised ribad on üle 50, tuju ei lange.

### FR-007 Hoolitsemistegevused
Priority: must · Persona: Väike laps, Koolilaps · Area: Hoolitsemine
Hobust saab harjata, lakka ja saba kammida, kabju puhastada, toita ja joota. Iga tegevus on lühike hiire, klahvi või mängupuldiga tehtav liigutus.
- AC-1: **Given** hobuse puhtus on 40 **When** mängija harjab hobust lõpuni **Then** puhtus tõuseb vähemalt 20 võrra, kuid mitte üle 100, ja hobune näitab rahulolu (pea alla, rahulik turtsumine).
- AC-2: **Given** hobune on tallis **When** mängija kammib lakka ja saba lõpuni **Then** puhtus ja tuju tõusevad.
- AC-3: **Given** hobune on tallis **When** mängija puhastab kõik neli kapja **Then** puhtus tõuseb.
- AC-4: **Given** janu on 30 **When** mängija täidab joogiämbri **Then** janu tõuseb vähemalt 40 võrra (kuni 100).
- AC-5: **Given** profiili vanuserühm on 3–4 või 5–6 **When** tegevus on pooleli **Then** tegevust ei saa valesti teha: iga liigutus hobuse kohal viib tegevust edasi.

### FR-008 Toit, maiused ja mõõdukus
Priority: must · Persona: Väike laps, Koolilaps · Area: Hoolitsemine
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
- AC-2: **Given** mängija on tallis, talus või väljakul **When** koht vahetub **Then** taustamuusika ja keskkonnahelid (tallihelid, linnulaul) vahetuvad sujuvalt selle koha omaks.
- AC-3: **Given** hobune on valitud **When** ta on rahulolev, närviline või annab märku **Then** kõlab hirnumine või turtsumine.
- AC-4: **Given** seaded **When** lapsevanem muudab muusika, helide või hääle valjust (0–100) **Then** muutus kehtib kohe ja salvestub.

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
- AC-3: **Given** seaded on avatud **When** lapsevanem valib graafikakvaliteedi (madal, keskmine, kõrge) või täisekraani/akna **Then** muudatus kehtib ilma mängu taaskäivitamiseta ja salvestub arvuti seadetena (mitte profiili juures).
- AC-4: **Given** seaded on avatud **When** lapsevanem kustutab profiili ja kinnitab kustutamise teisel ekraanil **Then** profiili fail ja selle varufail kustutatakse ning profiil kaob algusekraanilt.
- AC-5: **Given** mäng käivitatakse esimest korda selles arvutis **When** graafikakvaliteeti pole valitud **Then** kasutatakse „keskmist“.

### FR-027 Mänguaja meeldetuletus
Priority: should · Persona: Lapsevanem · Area: Lapsevanema seaded
- AC-1: **Given** seaded **When** lapsevanem valib meeldetuletuse **Then** valikud on väljas, 15, 30, 45 ja 60 minutit; vaikimisi on väljas.
- AC-2: **Given** meeldetuletus on 30 minutit **When** profiil on mänginud 30 minutit järjest **Then** hobune ütleb (tekst ja hääl) näiteks „Tuisk tahab puhata, tule homme tagasi!“, mäng salvestab ja pakub nuppu „Lõpeta mäng“; edasi mängimiseks tuleb läbida lapsevanema värav.

### FR-028 Arvutamise ülevaade lapsevanemale
Priority: could · Persona: Lapsevanem · Area: Lapsevanema seaded
- AC-1: **Given** seaded on avatud **When** lapsevanem avab „Arvutamise edenemine“ **Then** iga profiili kohta on näha vanuserühm, praegune aste ja selle nimi (FR-010 loetelust), lahendatud ülesannete arv, viimase 20 ülesande õigete osa protsentides ja kogu mänguaeg.

### FR-029 Paus ja väljumine
Priority: must · Persona: Väike laps, Koolilaps · Area: Mängu käivitamine ja profiilid
- AC-1: **Given** mäng käib **When** mängija vajutab Esc või mängupuldi menüünuppu **Then** mäng peatub (ribad ei lange, mänguaeg ei kulge) ja menüüs on „Jätka“, „Vaheta mängijat“ ja „Välju“, igaüks pildiga.
- AC-2: **Given** pausimenüü **When** valitakse „Vaheta mängijat“ või „Välju“ **Then** profiil salvestatakse ning avaneb algusekraan või mäng sulgub.

## 5. Mittefunktsionaalsed nõuded (Non-functional requirements)
- NFR-001 Paigatavus: kui Godot avaldab turvaparanduse või meie koodi/varusid muudetakse, ehitab CI uue exe, käivitab kõik testid ja avaldab väljalaske vähem kui 1 tunniga ilma käsitsi sammudeta. Godoti versioon ja CI tegevused on lukustatud täpse versiooni või räsiga ning Renovate pakub uuendusi automaatselt (uus versioon ootab 3 päeva, SMB-DEP-8).
- NFR-002 Sõltuvuste eelarve: mängus on käitusajal ainult Godoti mootor (ekspordimall); ühtegi lisamoodulit (addon, GDExtension) mängu sisse ei panda. Arendusaegsed tööriistad (nt testiraamistik) on lukustatud ja põhjendatud ADR-is. Ülempiir 15 otsest sõltuvust (SMB-DEP-5); uue sõltuvuse asemel lõigatakse pigem funktsioon.
- NFR-003 Ligipääsetavus: mängu menüüd ja tekstid järgivad WCAG 2.2 AA põhimõtteid, mis mängule kohalduvad: teksti kontrast vähemalt 4,5:1 ja ikoonidel 3:1; kõik menüüd on kasutatavad ainult klaviatuuri, ainult hiire või ainult mängupuldiga ja fookus on selgelt näha; ühtegi infot ei edastata ainult värviga; midagi ei vilgu kiiremini kui 3 korda sekundis; arvutusülesannetel pole ajapiirangut; nupud on vähemalt 48 × 48 pikslit ja tekst vähemalt 24 pikslit kõrge 1920 × 1080 ekraanil; ettelugemine katab kõik tekstid (FR-019).
- NFR-004 Andmete asukoht: kõik andmed (profiilid, edenemine, seaded) jäävad ainult sellesse arvutisse, mängu kausta või varukausta (FR-022). Mäng ei saada midagi kuhugi; ELi andmeasukoha nõue on seega täidetud.
- NFR-005 Käituskeskkond ja eluea lõpp: mootor on Godot 4 uusim stabiilne versioon arenduse alguses, lukustatud täpse versioonini, kood GDScriptis (mitte C#, et exe ei vajaks .NET-i). Kui lukustatud Godoti versioon ei saa enam parandusi, viiakse mäng 3 kuu jooksul uuemale versioonile; plaan on kirjas RUNBOOK.md-s. Windows 10 tootjatugi on lõppenud: mäng toetab Windows 10 22H2 seni, kuni Godot seda toetab, ja RUNBOOK.md ütleb, millal tugi lõpeb.
- NFR-006 Kaasaskantavus: mäng on üks Windows x64 exe-fail, mille sisse on pakitud kõik mängu andmed. Paigaldust, administraatoriõigusi ega registrikirjeid pole vaja. Kui exe kaustas saab kirjutada, kirjutab mäng ainult oma kausta (salvestused, seaded, logi); mujale (nt %APPDATA%) ei teki ühtegi faili. Mäng töötab ka mälupulgalt.
- NFR-007 Suurus: exe-fail on kuni 800 MB.
- NFR-008 Jõudlus: miinimumnõuetega arvutis (4-tuumaline protsessor, 8 GB mälu, Intel Iris Xe graafika) on graafikakvaliteedil „madal“ 1920 × 1080 ekraanil ratsutamisel vähemalt 30 kaadrit sekundis; mäng jõuab algusekraanini SSD-lt kuni 15 sekundiga. Mõõdetakse automaatse võrdlusstseeniga, mis kirjutab kaadriajad faili; tulemused kontrollitakse viitearvutil enne väljalaset.
- NFR-009 Platvorm: Windows 11 x64 ja Windows 10 22H2 x64. Teisi platvorme esimeses versioonis ei toetata.
- NFR-010 Keel: kogu mängu tekst on eesti keeles; kõik tekstid on ühes tõlkefailis (Godoti sisseehitatud tõlkesüsteem), et hiljem saaks lisada teisi keeli (SMB-UX-4).
- NFR-011 Varude litsentsid: igal 3D-mudelil, tekstuuril, helil, muusikapalal, fondil ja häälefailil on allikas ja litsents varude nimekirjas. Lubatud on CC0, CC BY 4.0, SIL OFL ja MIT/BSD-laadsed litsentsid; muud ainult kasutaja otsusega. Mängu kaustas on fail LITSENTSID.txt kõigi autorite ja litsentsidega. CI ebaõnnestub, kui mõnel varul pole kirjet.
- NFR-012 Tarneahel: iga väljalase sisaldab exe-faili, SHA-256 kontrollsummat, SBOM-i (CycloneDX) ja allkirjastatud päritolutõendit (sigstore, tasuta). Windowsi Authenticode-allkirja ei ole (vt „Sinu eest otsustatud“); väljalaske juhend (eesti keeles) selgitab SmartScreeni hoiatust ja kontrollsumma kontrolli.
- NFR-013 Testitavus: mängu loogika (ülesanded, raskus, ribad, salvestus, tähed, autasud) on eraldatud 3D-stseenidest, nii et vastuvõtutestid jooksevad CI-s ilma ekraanita (Godot headless) Windowsi masinal.
- NFR-014 Töökindlus: tundmatu viga mängu ajal ei kaota salvestatud edenemist (FR-021 AC-3) ega näita lapsele tehnilist veateadet; logisse kirjutatakse viga ilma profiilinimedeta.

## 6. Turve ja privaatsus (Security & privacy)
- SEC-001 Andmete liigitus: profiil sisaldab lapse eesnime või hüüdnime, valitud pilti, vanuserühma, mängu edenemist ja seadeid. See on lapse isikuandmestik, mis jääb ainult kohalikku arvutisse. Muud isikuandmeid (sünnikuupäev, perekonnanimi, fotod, hääl) ei küsita ega salvestata. Nime väljal on vihje „Võid kasutada hüüdnime“.
- SEC-002 Võrguühendust ei ole: mäng ei ava ühtegi võrguühendust (ei telemeetriat, uuenduste kontrolli, reklaame, oste, kontosid ega veebilinke). Koodis ei kasutata Godoti võrguklasse (HTTPRequest, HTTPClient, StreamPeerTCP, PacketPeerUDP, WebSocket, ENet jms); CI kontrollib seda.
- SEC-003 Salvestusfailid on usaldamatu sisend, sest neid kopeeritakse arvutite vahel: profiil on UTF-8 JSON, mida kontrollitakse skeemi järgi; fail on kuni 1 MB; tundmatud väljad jäetakse kõrvale ja lubatud vahemikust väljas väärtused lükatakse tagasi (FR-024). Salvestuskaustast ei laadita kunagi Godoti ressursse, stseene ega skripte (.tres, .res, .tscn, .gd, .pck), sest need võivad käivitada koodi.
- SEC-004 Logid ei sisalda profiilinimesid ega muid isikuandmeid; logi on mängu kaustas, kuni 1 MB, ja vanim logi kustutatakse. Veaaruandeid kuhugi ei saadeta.
- SEC-005 Lapsevanema värav (FR-025) on lapselukk, mitte turvamehhanism; see on nii ka dokumenteeritud. Profiili kustutamine on ainult värava taga.
- SEC-006 Säilitamine: profiil säilib, kuni lapsevanem selle kustutab (FR-026 AC-4); kustutamine eemaldab ka varufaili. Rikutud failid (`.rikutud`) jäävad alles, kuni lapsevanem need käsitsi kustutab, ja seadetes on see kirjas.
- SEC-007 Väljalaske terviklus: exe ehitatakse ainult CI-s puhtast lähtekoodist; kontrollsumma ja päritolutõend avaldatakse koos exe-ga (NFR-012).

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
- Internet, kontod, ostud mängus, reklaamid, andmete kogumine (alati välja jäetud, SEC-002).

## 8. Lahtised küsimused (Open questions)
Lahtisi küsimusi ei ole. Kõik otsused on tehtud soovitatud vaikimisi valikuga ja on kirjas allpool; neid saab ülevaatusel muuta.

## 9. Sinu eest otsustatud (Decided for you)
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
