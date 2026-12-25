#!/usr/bin/env node
// The notice that CI opens as a GitHub issue after a small engine update went out by itself (NFR-015): what was released
// and what the user is asked to look at within 7 days. Prints {title, body}.
// Usage: node tools/release/followup.mjs --version <release> --from <Godot> --to <Godot> --released <ISO time>
import { parseArgs } from 'node:util';

const DAYS = 7;
const { values: v } = parseArgs({
  options: { version: { type: 'string' }, from: { type: 'string' }, to: { type: 'string' }, released: { type: 'string' } },
});
const time = Date.parse(v.released ?? '');
if (!v.version || !v.from || !v.to || Number.isNaN(time)) {
  console.error('usage: node tools/release/followup.mjs --version <release> --from <Godot> --to <Godot> --released <ISO time>');
  process.exit(3);
}
const day = (t) => new Date(t).toISOString().slice(0, 10);
const deadline = day(time + DAYS * 24 * 3600 * 1000);

const body = `Mustangimaa ${v.version} ilmus ${day(time)} automaatselt, sest muutus ainult mängumootori väike versioon.

- Godot enne: ${v.from}
- Godot nüüd: ${v.to}
- Palun vaata üle hiljemalt: **${deadline}**

Mängu enda kood, pildid ja helid on samad, millele oled varem jah öelnud. Uus mootor võib siiski muuta välimust või kiirust.

## Mida teha
1. Võta projekti uusim \`main\` ja paigalda Godot ${v.to}. Kui vahepeal on ilmunud veel uuem väike uuendus, kontrolli kõige uuemat.
2. Tee pildid ja video: \`godot --path . res://src/tools/pictures.tscn -- --out=<kaust>\`
3. Mõõda kiirus (arvuti lukustamata, muud programmid kinni): \`godot --path . res://src/tools/bench.tscn -- --out=<kaust>/bench.json\`
4. Vaata 16 pilti ja videot ning ütle, kas välimus sobib. Tasemel „madal“ peab Ponirajal, hüppel ja Niidurajal olema vähemalt 30 kaadrit sekundis ja algusekraan peab tulema kuni 15 sekundiga.
5. Vastus, jah või ei, kirjutatakse faili \`release/approvals.json\` nii, nagu on kirjas failis \`RUNBOOK.md\` („The user's yes or no“). Siis saab selle teate sulgeda.

## Kui midagi ei sobi
Võta väljalase tagasi faili \`RUNBOOK.md\` osa „Roll back“ järgi: eelmine versioon on siis jälle uusim ja järgmine ilmub alles pärast sinu jah-sõna.

Kui tähtajaks vastust ei ole, jääb versioon alles ja see teade avatuks. Vaikimine ei ole jah.
`;
console.log(JSON.stringify({ title: `Kontrolli mängu välimust ja kiirust: Mustangimaa ${v.version} (tähtaeg ${deadline})`, body }));
