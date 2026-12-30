# Mustangimaa: juhend lapsevanemale

Mustangimaa on eestikeelne hobusemäng 3–13+ aastastele lastele. Mäng on üks fail (`Mustangimaa.exe`), see ei
vaja paigaldust ega internetti, ei näita reklaame ega küsi raha.

## Allalaadimine

1. Ava projekti GitHubi lehel „Releases“ (väljalasked) ja vali uusim väljalase.
2. Laadi alla kolm faili: `Mustangimaa.exe`, selle kontrollsumma fail `Mustangimaa.exe.sha256` ja `LITSENTSID.txt`
   (mängu piltide, mudelite, helide ja häälte autorid ning litsentsid).
3. Pane kõik kolm samasse kausta, näiteks `Dokumendid\Mustangimaa` või mälupulgale. Kui annad mängu edasi, anna
   `LITSENTSID.txt` alati kaasa.

## Kontrollsumma kontroll (soovitatav)

Kontrollsumma (SHA-256) näitab, et fail on täpselt see, mille meie CI ehitas, ja et keegi pole seda vahepeal
muutnud.

1. Ava kaust, kus `Mustangimaa.exe` on, tee tühjal kohal paremklõps ja vali „Ava terminalis“
   (või käivita PowerShell ja mine `cd` käsuga sellesse kausta).
2. Kirjuta: `Get-FileHash .\Mustangimaa.exe -Algorithm SHA256`
3. Ava fail `Mustangimaa.exe.sha256` Notepadis. Esimene pikk tähtede ja numbrite rida peab olema sama, mis
   PowerShelli väljastatud „Hash“ (suured ja väikesed tähed võivad erineda).
4. Kui read ei ole samad, ära mängu käivita: kustuta fail ja laadi see uuesti alla.

Iga väljalaske juures on ka päritolutõend (sigstore). Tehnilisem kasutaja saab seda kontrollida käsuga
`gh attestation verify Mustangimaa.exe --repo <projekti GitHubi aadress>`.

## Windowsi SmartScreeni hoiatus

Mäng ei ole allkirjastatud tasulise koodiallkirjastamise sertifikaadiga. Seetõttu võib Windows esimesel
käivitamisel näidata sinist akent „Windows kaitses teie arvutit“ (SmartScreen).

1. Kontrolli enne kontrollsumma (vt eespool).
2. Vajuta aknas „Rohkem teavet“ ja siis „Käivita siiski“.

Hoiatust näidatakse tavaliselt ainult esimesel korral.

## Esimene käivitamine

- Esimesel korral avaneb uue mängija loomine: nimi (võid kasutada hüüdnime), pilt, vanuserühm, tähetüüp ja
  ettelugemine.
- Ühes arvutis saab olla kuni 4 mängijat.
- Mäng salvestab ise. Salvestusnuppu ei ole.

## Juhtimine

Mängus on leht „Juhtimine“: selle nupp on algusekraanil ja pausimenüüs. Seal on piltidega kõik klahvid, hiir ja mängupult.

- **Hiir:** kõiki nuppe saab klõpsata. Pärast klõpsu kõnnib tegelane talus kohe jälle nooleklahvidega.
- **Talus kõndimine:** nooleklahvid, WASD või mängupuldi juhtkang ja ristnupp. Aiad, hooned ja puud on ees;
  aedikusse ja väljakule pääseb värava kaudu. Klahvid käivad selle järgi, mis on ekraanil näha: üles viib edasi, vasak ja
  parem küljele, alla pöörab tegelase ringi. Vaade keerab rahulikult tema selja taha. Kuni sama klahvi all hoitakse, kõnnib
  ta otse edasi; uus vajutus võtab uue suuna.
- **Menüü talus:** Tab-klahv või mängupuldi Y-nupp viib menüüsse, seal liiguvad nooleklahvid nuppude vahel ja
  Enter või tühik vajutab nuppu. Tagasi kõndima: uuesti Tab või Y, WASD või mängupuldi B-nupp.
- **Ratsutamine:** nooleklahvid või juhtkang juhivad hobust, tühik või mängupuldi A-nupp on hüpe.
- **Esimese korra selgitused:** nupp „Edasi“, E-klahv või mängupuldi X-nupp jätab selgituse vahele.
- **Paus:** Esc või mängupuldi menüünupp.

## Lapsevanema värav ja seaded

Hammasratta nupp avab lapsevanema värava: korrutustehe, mille vastus tuleb kirjutada numbritega.
**Lapsevanema värav on lapselukk, mitte turvalukk.** See hoiab väikese lapse seadetest eemal, kuid ei kaitse
kedagi, kes oskab korrutada. Mängus pole midagi, mida peaks salasõnaga kaitsma.

Seadetes saab muuta vanuserühma, tähetüüpi, ettelugemist, helide valjust, graafikat, täisekraani ja mänguaja
meeldetuletust, vaadata arvutamise edenemist ja kustutada mängija (teine kinnitus on vajalik).

## Graafika

Seadetes on kolm valmis taset: madal, keskmine ja kõrge. Maailm on kõigil sama, muutub ainult pildi peensus. Nupp
„Graafika täpsemalt“ avab lehe, kus saab iga osa ise valida. Siis on taseme nimi „oma“. Muutus on kohe pildis näha.

- **Resolutsioon** on 3D-pildi suurus võrreldes ekraaniga, 50–150 %. See mõjutab kiirust kõige rohkem. Üle 100 % on pilt
  siledam, aga arvuti töötab palju rohkem. Menüüd ja tekstid jäävad alati teravaks ning Windowsi enda resolutsiooni mäng ei muuda.
- **Varjud:** väljas, lihtsad, keskmised või täpsed.
- **Servade silumine:** väljas, 2× või 4×. Silumine teeb servad sujuvaks.
- **Muru:** hõre, keskmine või tihe.
- **Täisekraan** ja **akna suurus:** akna suurust saab valida siis, kui täisekraan on väljas. Näha on ainult suurused, mis ekraanile
  mahuvad.

**Aeglane arvuti või mäng hakib:** vali „madal“. Kui sellest ei piisa, vali resolutsioon 50 %, varjud väljas ja hõre muru.

**Kiires arvutis** vali „kõrge“. Kui pilt liigub sujuvalt, proovi resolutsiooni 125 % või 150 %.

**Kui mäng pärast graafika muutmist ei avane,** kustuta mängu kaustast fail `seaded.json`. Siis kehtivad jälle tavalised arvuti seaded:
keskmine graafika, täisekraan ja tavalised valjused. Mängijad ja nende edenemine jäävad alles.

## Salvestused ja teise arvutisse viimine

- Salvestused on kaustas `save` mängu exe kõrval: iga mängija on eraldi fail ja selle eelmine versioon on
  `.bak` failina varuks.
- Kui mängu kaustas ei saa kirjutada (näiteks kirjutuskaitstud mälupulk või `Program Files`), lähevad
  salvestused kausta `Dokumendid\Mustangimaa\save`. Seadetes on näha salvestuskausta täielik asukoht.
- Teise arvutisse viimiseks kopeeri kogu mängu kaust (exe, `LITSENTSID.txt` ja `save` kaust). Ühe mängija faili
  võib panna ka teise arvuti `save` kausta.
- Kui mõnda mängija faili ei saa avada, nimetab mäng selle ümber laiendiga `.rikutud` ega kustuta seda. Neid
  faile võib ise kustutada.

## Privaatsus

Mäng ei loo internetiühendust ega saada midagi kuhugi. Mängija nimi, pilt, vanuserühm, edenemine ja seaded jäävad
ainult sellesse arvutisse. Logifail (`mustangimaa.log`) on mängu kaustas, on kuni 1 MB suur ega sisalda nimesid.

## Teadaolevad piirangud (versioon 0.1)

- Ettelugemise hääl on arvutihääl (TartuNLP Neurokõne kõnesüntees), mitte inimese salvestus.
- Hobune on lähedalt vaadates veidi nurgeline. Ratsanik on kõigil sama inimese mudel; nahatoon ja juuksevärv tulevad
  valitud näost.

## Litsentsid

- Mäng on tasuta. Ettelugemise häälte litsents on CC BY-NC-SA 4.0: hääli ei tohi kasutada ärilisel eesmärgil.
  See on TartuNLP kõnemudeli litsents; loodud helifailide kohta TartuNLP eraldi tingimusi kirja pannud ei ole ja
  projekti omanik on sellega arvestanud.
- 3D-mudelid ja tekstuurid on vabad (CC0): Quaternius ja ambientCG.
- Lähtekoodi litsents on GPL-3.0. See ei kehti häälefailidele.
- Kõigi varude autorid ja litsentsid on failis `LITSENTSID.txt`.
