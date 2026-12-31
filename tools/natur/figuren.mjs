// Mau-Mau Flip (Beta 1.6.21): Quelle der „Natur-Figuren“ (docs/module/natur.md Abschnitt 15) – 29 Ereignisse, die App und Browser aus
// denselben Daten zeichnen und bewegen. Hier stehen die Zeichnungen (SVG-Teile) und die Bewegung; geschrieben werden
//   game/scripts/ui/nature_figures_data.gd   (JSON als Text, liest nature_figures.gd)
//   webclient/natur_figuren.js               (JSON zwischen /*FIGUREN-DATEN*/ und /*FIGUREN-ENDE*/)
//   game/scripts/ui/nature_table.gd, webclient/natur.js   (Tabellenzeilen der Figuren)
// Aufruf: node tools/natur/figuren.mjs [--bogen <datei.html>] (Kontrollbogen aller Figuren). test_web_contract vergleicht beide Seiten.
//
// Figur: {vb: [x, y, b, h] Zeichenkasten, huelle: [x, y, b, h] sichtbare Hülle, sk: Maßstab, defs, bahn, versatz: [[x, y, sk], …] (mehrere Exemplare),
//   teile: [{svg, p: [x, y] Drehpunkt, b: [[Art, Ausschlag, Hz, Phase, Mitte], …], nur: "ruhe"|"tipp"}], tipp: Reaktion, funken: [Farben], schatten}
// Ursprung (0, 0): bei Bodenfiguren die Füße, sonst die Mitte; alle Figuren schauen nach rechts (+x), nach links gespiegelt.
// Arten von b: dreh (Grad), x, y (Einheiten), sx, sy (Faktor um Mitte 1), deck (Deckkraft um Mitte).
// tipp: huepft, dreht, wackelt, weg (flitzt voraus), zieht (zieht sich ein), duckt, blass, puls. Bahn-Werte: welle/hub/pendel in px, hz, neig, tempo, kurve.
// Bahnen: quer (durch den Himmel), band (auf der Plattform), steht (wächst aus dem Boden), steigt, faellt.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');

const I = '#211B2C', W = '#FFFFFF', CR = '#FFF7E8';
const E = (x, y, rx, ry, f, w = 2, rot = 0) => `<ellipse cx='${x}' cy='${y}' rx='${rx}' ry='${ry}' fill='${f}'` + (w ? ` stroke='${I}' stroke-width='${w}'` : '') + (rot ? ` transform='rotate(${rot} ${x} ${y})'` : '') + '/>';
const N = (x, y, r, f, o = 1) => `<circle cx='${x}' cy='${y}' r='${r}' fill='${f}'` + (o < 1 ? ` fill-opacity='${o}'` : '') + '/>';
const P = (d, f, w = 2, c = I) => `<path d='${d}' fill='${f}'` + (w ? ` stroke='${c}' stroke-width='${w}' stroke-linejoin='round' stroke-linecap='round'` : '') + '/>';
const L = (d, w = 2, c = I) => `<path d='${d}' fill='none' stroke='${c}' stroke-width='${w}' stroke-linejoin='round' stroke-linecap='round'/>`;
const R = (x, y, b, h, r, f, w = 2) => `<rect x='${x}' y='${y}' width='${b}' height='${h}' rx='${r}' fill='${f}'` + (w ? ` stroke='${I}' stroke-width='${w}'` : '') + '/>';
const AUGE = (x, y, r = 2.4) => N(x, y, r, I) + N(x + r * 0.35, y - r * 0.35, r * 0.36, W);
const T = (svg, p = [0, 0], b = [], nur = '') => { const t = { svg, p, b }; if (nur) t.nur = nur; return t; };
const GL = (id, f, o = 0.75) => `<radialGradient id='ntf-${id}' cx='0.5' cy='0.5' r='0.5'><stop offset='0' stop-color='${f}' stop-opacity='${o}'/><stop offset='1' stop-color='${f}' stop-opacity='0'/></radialGradient>`;
const SCHEIN = (id, x, y, r) => `<circle cx='${x}' cy='${y}' r='${r}' fill='url(#ntf-${id})'/>`;

const F = {};
const TAB = [];
function figur(id, seite, tab, f) {
  TAB.push({ id, seite, zufall: 2, nach_flip: 0, troedeln: false, ebene: 'hinten', ort: 'himmel', dauer: [9, 12], ruhig: false, tipp: f.tipp || '', scheu: false,
    fremder_zug: false, je_partie: 0, je_runde: 0, deckt: [], deckt_max_s: 0, bestand: false, ...tab });
  F[id] = { sk: 1, defs: '', versatz: [[0, 0, 1]], funken: [], schatten: false, ...f };
}
const BAND = { ebene: 'mitte', ort: 'band_vorn_seite' };

/* =============================================================== Tag */
figur('flamingo', 'tag', { ...BAND, dauer: [9, 12] }, {
  vb: [-46, -100, 96, 108], huelle: [-30, -90, 62, 90], sk: 0.95, bahn: { art: 'steht' }, tipp: 'wackelt', funken: ['#FF7AA8', '#FFC2D8', '#FFD65A'], schatten: true,
  teile: [
    T(L('M0 -34 L1 -2 L9 -1', 5) + L('M0 -34 L1 -2 L9 -1', 2.6, '#FF9AB8')),
    T(L('M-6 -34 L-15 -20 L-2 -16', 5) + L('M-6 -34 L-15 -20 L-2 -16', 2.6, '#FF9AB8'), [-6, -34], [['dreh', 6, 0.35, 0, 0]]),
    T(P('M-22 -42 L-34 -36 L-30 -46 L-37 -50 L-22 -52 Z', '#FF5C93', 1.8) + E(-6, -44, 20, 14, '#FF7AA8') + P('M-18 -48 Q-4 -56 6 -46 Q-2 -34 -18 -40 Z', '#FF5C93', 1.7), [0, -34], [['dreh', 2, 0.7, 0, 0]]),
    T(L('M10 -46 Q26 -52 14 -64 Q4 -76 14 -82', 9) + L('M10 -46 Q26 -52 14 -64 Q4 -76 14 -82', 5.6, '#FF7AA8') + P('M22 -84 Q36 -84 32 -70 Q28 -72 27 -76 L20 -76 Z', '#FFF7E8', 1.8) + P('M34 -78 Q35 -72 32 -69 Q28 -72 29 -76 Z', I, 1) + E(17, -82, 9, 8, '#FF7AA8')
      + L('M8 -85 L28 -84', 2.4) + P('M11 -86 L19 -86 Q19 -78 15 -78 Q11 -78 11 -86 Z M20.5 -86 L28 -85 Q27 -78 24 -78 Q20.5 -79 20.5 -86 Z', '#2A2340', 1.6) + L('M13 -84 L15 -81 M22.5 -84 L24.5 -81', 1.6, '#8FD3FF'), [10, -46], [['dreh', 6, 0.7, 0.1, 0]]),
  ],
});
figur('papierdrachen', 'tag', { dauer: [11, 14] }, {
  vb: [-90, -50, 140, 120], huelle: [-60, -40, 92, 80], bahn: { art: 'quer', welle: 18, hz: 0.28, neig: 0.5 }, tipp: 'dreht', funken: ['#E8352E', '#FFD65A', '#2F7BEA'],
  teile: [
    T(L('M-18 26 Q-34 34 -44 26 T-70 34', 2) + P('M-36 28 l-7 -6 l1 11 Z M-36 28 l7 -5 l-1 11 Z', '#2F7BEA', 1.3) + P('M-56 29 l-7 -6 l1 11 Z M-56 29 l7 -5 l-1 11 Z', '#35B567', 1.3), [-18, 26], [['dreh', 12, 0.8, 0, 0]]),
    T(P('M14 -38 L32 2 L-18 26 L-20 -14 Z', '#E8352E', 2.4) + P('M14 -38 L32 2 L2 -4 Z', '#FFD65A', 1.2) + P('M-18 26 L-20 -14 L2 -4 Z', '#FFD65A', 1.2) + L('M14 -38 L-18 26 M-20 -14 L32 2', 1.6)
      + AUGE(3, -15, 2.6) + AUGE(13, -11, 2.6) + L('M3 -5 Q8 1 14 -1', 1.8), [0, 0], [['dreh', 5, 0.55, 0.2, 0]]),
  ],
});
figur('eichhoernchen', 'tag', { ...BAND, dauer: [8, 10] }, {
  vb: [-50, -72, 100, 80], huelle: [-34, -60, 66, 60], bahn: { art: 'band', tempo: 34, hub: 11, hz: 1.7 }, tipp: 'huepft', funken: ['#B8793E'], schatten: true,
  teile: [
    T(P('M-14 -8 C-42 -4 -42 -34 -28 -44 C-36 -62 -10 -66 -8 -48 C-7 -38 -18 -34 -14 -8 Z', '#C2602B', 2.2) + L('M-20 -14 C-30 -22 -28 -36 -20 -46', 3, '#F2A266'), [-14, -8], [['dreh', 7, 1.7, 0.3, 0]]),
    T(E(-2, -14, 14, 12, '#C2602B') + E(3, -11, 7, 8, '#F8DDBB', 0) + E(-6, -3, 9, 3.6, '#C2602B') + E(6, -2.6, 5, 2.8, '#C2602B')),
    T(P('M8 -38 L9 -49 L15 -40 Z', '#C2602B', 1.8) + E(13, -30, 11, 9.5, '#C2602B') + E(18, -26, 6, 4.6, '#F8DDBB', 0) + N(24, -29, 2, I) + AUGE(14, -32), [8, -24], [['dreh', 4, 0.6, 0, 0]]),
    T(P('M11 -18 Q21 -20 21 -12 Q19 -5 15 -5 Q10 -7 11 -18 Z', '#E0A24A', 1.8) + P('M9 -16 Q16 -23 23 -16 Z', '#7A4A22', 1.8) + L('M10 -13 L16 -11', 3, '#C2602B'), [14, -14], [['y', 1, 1.7, 0, 0]]),
  ],
});
figur('frosch', 'tag', { ...BAND, dauer: [8, 11] }, {
  vb: [-40, -56, 90, 64], huelle: [-26, -38, 54, 38], sk: 1.1, bahn: { art: 'band', tempo: 30, hub: 24, hz: 0.75 }, tipp: 'huepft', funken: ['#8FE3FF', '#CFF5FF'], schatten: true,
  teile: [
    T(P('M-8 -4 Q-28 -2 -24 -14 Q-20 -24 -6 -16 Z', '#3C9E46') + L('M-22 -2 L-8 -2', 4) + L('M-21 -2 L-9 -2', 2, '#5CC25F'), [-8, -8], [['dreh', 9, 0.75, 0.6, 0]]),
    T(E(1, -13, 18, 12, '#5CC25F') + E(5, -9, 12, 7, '#D9F2B4', 0) + L('M12 -4 L14 -1 L21 -1', 3.4)),
    T(E(3, -26, 6.6, 6.6, '#5CC25F') + E(15, -25, 6.6, 6.6, '#5CC25F') + E(4, -27, 3.8, 4, W, 1) + E(16, -26, 3.8, 4, W, 1) + N(5, -27, 2, I) + N(17, -26, 2, I) + L('M4 -14 Q14 -9 21 -16', 1.8) + N(0, -14, 2.6, '#FF9A9A', 0.7), [8, -14], [['sy', 0.05, 1.5, 0, 1]]),
    T(L('M20 -14 Q34 -16 42 -30', 3, '#FF5C7A') + N(42, -30, 3, '#FF5C7A'), [20, -14], [], 'tipp'),
  ],
});
const ENTE = [
  T(P('M-16 -16 L-27 -24 L-20 -8 Z', 'KF', 1.8) + E(-3, -14, 17, 11, 'KF') + L('M-4 -3 L-6 0 M4 -3 L6 0', 2.6, '#F08A24'), [0, 0], [['dreh', 5, 1.6, 0, 0]]),
  T(P('M-10 -18 Q2 -24 6 -14 Q-2 -6 -10 -18 Z', 'KD', 1.6), [4, -16], [['dreh', 7, 1.6, 0.25, 0]]),
  T(P('M20 -33 L33 -30 L20 -25 Z', '#F08A24', 1.8) + E(13, -30, 10, 9.5, 'KF') + AUGE(15, -32), [8, -22], [['dreh', 5, 1.6, 0.5, 0]]),
];
figur('entenfamilie', 'tag', { ...BAND, dauer: [10, 13] }, {
  vb: [-32, -46, 70, 50], huelle: [-26, -40, 60, 40], sk: 1.05, bahn: { art: 'band', tempo: 17, hub: 2, hz: 3.2 }, versatz: [[0, 0, 1], [-46, 0, 0.55], [-72, 0, 0.55], [-98, 0, 0.55]], tipp: 'huepft', funken: ['#FFD65A'], schatten: true,
  teile: ENTE.map(t => ({ ...t, svg: t.svg.replace(/KF/g, '#FFD94A').replace(/KD/g, '#F2B92E') })),
});
figur('maulwurf', 'tag', { ...BAND, dauer: [9, 12] }, {
  vb: [-44, -62, 88, 70], huelle: [-34, -46, 68, 48], sk: 1.1, bahn: { art: 'steht' }, tipp: 'duckt', funken: ['#8A5A33', '#B07A48'],
  teile: [
    T(P('M-18 -4 Q-20 -44 0 -44 Q20 -44 18 -4 Z', '#4B4257') + E(0, -14, 11, 9, '#6D6280', 0), [0, 0], [['x', 1.6, 0.5, 0, 0]]),
    T(E(0, -26, 8, 5.4, '#FFB3BF', 1.6) + N(0, -28, 2.4, '#E8527A') + L('M-13 -24 L-22 -27 M-13 -21 L-22 -20 M13 -24 L22 -27 M13 -21 L22 -20', 1.1)
      + R(-15, -39, 13, 9, 4, '#BFE8FF', 1.8) + R(2, -39, 13, 9, 4, '#BFE8FF', 1.8) + N(-8, -34.5, 2, I) + N(9, -34.5, 2, I), [0, -26], [['x', 2.6, 0.5, 0.1, 0], ['dreh', 5, 0.4, 0.3, 0]]),
    T(P('M-34 2 Q-26 -14 -14 -9 Q-4 -18 8 -10 Q24 -14 34 2 Z', '#8A5A33') + N(-18, -3, 2, '#6A4224') + N(4, -4, 2.2, '#6A4224') + N(20, -2, 1.8, '#B07A48')),
    T(P('M-24 -12 q-4 -6 2 -8 l10 2 q3 5 -3 8 Z M24 -12 q4 -6 -2 -8 l-10 2 q-3 5 3 8 Z', '#FFB3BF', 1.6), [0, -14], [['y', 1.4, 1, 0, 0]]),
  ],
});
figur('schildkroete', 'tag', { ...BAND, dauer: [12, 15] }, {
  vb: [-42, -46, 92, 52], huelle: [-32, -34, 68, 36], sk: 1.1, bahn: { art: 'band', tempo: 8, hub: 0, hz: 1 }, tipp: 'zieht', funken: [], schatten: true,
  teile: [
    T(P('M-26 -8 L-36 -4 L-26 -3 Z', '#8CC152', 1.8), [-26, -6], [['dreh', 10, 1, 0, 0]], 'ruhe'),
    T(L('M-16 -8 L-18 -1', 8) + L('M-16 -8 L-18 -1', 5, '#8CC152'), [-16, -8], [['dreh', 16, 0.9, 0, 0]], 'ruhe'),
    T(L('M13 -8 L13 -1', 8) + L('M13 -8 L13 -1', 5, '#8CC152'), [13, -8], [['dreh', 16, 0.9, 0.5, 0]], 'ruhe'),
    T(L('M20 -9 L29 -17', 9) + L('M20 -9 L29 -17', 6, '#8CC152') + E(32, -20, 8.6, 7.4, '#8CC152') + AUGE(34, -22) + L('M33 -16 Q37 -15 39 -18', 1.6), [20, -9], [['dreh', 6, 0.45, 0, 0]], 'ruhe'),
    T(P('M-28 -7 Q-26 -36 0 -36 Q26 -36 28 -7 Z', '#4E9A57', 2.4) + P('M-9 -29 L9 -29 L14 -17 L0 -10 L-14 -17 Z', '#7CC47F', 1.6) + L('M-9 -29 L-13 -34 M9 -29 L13 -34 M14 -17 L25 -16 M-14 -17 L-25 -16 M0 -10 L0 -7', 1.6) + R(-30, -9, 60, 6, 3, '#E9D29A')),
  ],
});
figur('zeppelin', 'tag', { ort: 'himmel_fern', dauer: [16, 20] }, {
  vb: [-70, -36, 140, 76], huelle: [-58, -26, 116, 56], sk: 0.95, bahn: { art: 'quer', welle: 5, hz: 0.12, neig: 0.2 }, tipp: 'wackelt', funken: ['#FF4FC8', '#FFD65A', '#35B567'],
  teile: [
    T(P('M-44 -8 L-62 -22 L-58 -2 L-62 16 L-42 6 Z', '#2F7BEA')),
    T(R(-14, 16, 34, 12, 5, '#B8793E') + R(-9, 19, 6, 5, 1, '#CFF0FF', 1.2) + R(1, 19, 6, 5, 1, '#CFF0FF', 1.2) + R(11, 19, 5, 5, 1, '#CFF0FF', 1.2)),
    T(E(2, 0, 54, 20, '#FFF7E8', 2.4) + P('M-49 -7 Q2 -14 53 -7 L56 0 L53 7 Q2 14 -49 7 L-52 0 Z', '#E8352E', 1.6) + E(18, -13, 18, 3, W, 0) + P('M2 -7 l2.4 5 5.4 .6 -4 3.8 1 5.4 -4.8 -2.6 -4.8 2.6 1 -5.4 -4 -3.8 5.4 -.6 Z', '#FFD65A', 1.3)),
    T(E(-19, 22, 2.6, 9, '#D9CDB4', 1.4), [-19, 22], [['sy', 0.8, 4, 0, 0.2]]),
  ],
});
figur('storch', 'tag', { dauer: [8, 10] }, {
  vb: [-70, -60, 150, 110], huelle: [-46, -26, 104, 64], bahn: { art: 'quer', welle: 12, hz: 0.4, neig: 0.3 }, tipp: 'weg', funken: ['#FFFFFF', '#FFB3D1'],
  teile: [
    T(P('M-6 -6 Q-22 -52 -44 -50 Q-34 -30 -26 -6 Z', '#EDE6DA') + P('M-44 -50 Q-42 -38 -33 -28 L-22 -32 Q-30 -46 -44 -50 Z', I, 1.4), [-8, -6], [['sy', 0.6, 1.3, 0.04, 0.42]]),
    T(L('M-28 4 L-52 9', 3, '#E8432E') + E(-6, 0, 25, 9, W, 2.2, -4) + P('M-28 -2 L-42 -4 L-28 6 Z', I, 1) + L('M14 -4 Q26 -8 31 -17', 8) + L('M14 -4 Q26 -8 31 -17', 5, W)),
    T(P('M38 -21 L64 -13 L37 -14 Z', '#E8432E', 1.8) + E(33, -19, 7.4, 6.6, W) + AUGE(35, -20, 2)),
    T(L('M58 -14 L56 6', 1.6) + P('M46 8 Q56 -2 66 8 Q72 28 56 30 Q40 28 46 8 Z', '#FFB3D1') + N(56, 16, 5.4, '#FFE0C8') + L('M53.5 16 l1.6 1 M57 17 l1.6 -1', 1.2), [57, -13], [['dreh', 9, 0.7, 0, 0]]),
    T(P('M4 -5 Q-6 -56 -30 -56 Q-26 -30 -18 -4 Z', W) + P('M-30 -56 Q-28 -42 -22 -30 L-8 -36 Q-16 -52 -30 -56 Z', I, 1.4), [-4, -4], [['sy', 0.6, 1.3, 0, 0.42]]),
  ],
});
figur('doppeldecker', 'tag', { dauer: [8, 10] }, {
  vb: [-60, -44, 124, 86], huelle: [-44, -30, 90, 54], bahn: { art: 'quer', welle: 26, hz: 0.24, neig: 0.9 }, tipp: 'dreht', funken: ['#FFFFFF', '#E6D7BC'],
  teile: [
    T(P('M-36 -4 L-48 -20 L-34 -18 L-26 -4 Z', '#FFD65A') + P('M30 -9 Q-20 -14 -42 -5 Q-40 4 -20 8 L28 9 Z', '#E8352E', 2.4) + N(-14, -1, 5, W) + N(-14, -1, 2.4, '#2F7BEA')
      + L('M12 9 L8 18 M20 9 L22 18', 2) + E(8, 20, 4.4, 4.4, '#5A5168') + E(23, 20, 4.4, 4.4, '#5A5168')),
    T(P('M-6 -11 Q-6 -24 3 -24 Q12 -24 11 -10 Z', '#F2C9A0') + P('M-7 -16 Q-6 -27 4 -26 Q12 -25 12 -18 Z', '#8A5A33') + E(9, -18, 4, 3.4, '#BFE8FF', 1.6) + P('M-5 -12 L-24 -17 L-20 -9 Z', '#FFD65A', 1.6)),
    T(L('M-2 -27 L-4 4 M20 -27 L18 4', 1.8) + R(-10, -30, 38, 5.5, 2.5, '#FFD65A') + R(-12, 2, 38, 5.5, 2.5, '#FFD65A')),
    T(E(33, 0, 3, 17, '#D9CDB4', 1.3) + N(33, 0, 3.6, I), [33, 0], [['sy', 0.85, 5, 0, 0.15]]),
  ],
});
figur('giraffe', 'tag', { ...BAND, dauer: [9, 12] }, {
  vb: [-40, -118, 90, 126], huelle: [-22, -104, 54, 104], sk: 0.9, bahn: { art: 'steht' }, tipp: 'wackelt', funken: ['#5CC25F', '#8FD86F'],
  teile: [
    T(P('M-14 0 L-7 -70 L9 -70 L12 0 Z', '#F6C64B', 2.4) + E(-4, -14, 5, 6, '#B8682E', 0) + E(5, -28, 4.4, 5.6, '#B8682E', 0) + E(-4, -40, 4, 5, '#B8682E', 0) + E(4, -54, 3.4, 4.4, '#B8682E', 0) + L('M-14 0 L-7 -70', 4, '#B8682E'), [0, 0], [['dreh', 3, 0.3, 0, 0]]),
    T(L('M-3 -88 L-5 -99 M5 -89 L5 -100', 2.6) + N(-5, -100, 3.2, '#B8682E') + N(5, -101, 3.2, '#B8682E') + P('M-8 -84 L-20 -88 L-10 -77 Z', '#F6C64B', 1.8) + E(3, -80, 12, 11, '#F6C64B') + E(17, -74, 11, 7.6, '#FBE3AE') + N(23, -76, 1.4, I) + AUGE(5, -83, 2.8)
      + L('M14 -69 Q20 -66 25 -70', 1.7), [0, -70], [['dreh', 6, 0.3, 0.1, 0]]),
    T(P('M26 -70 Q38 -76 42 -66 Q34 -62 26 -70 Z', '#5CC25F', 1.6) + L('M24 -70 L36 -68', 1.4), [24, -70], [['dreh', 14, 1.4, 0, 0]]),
    T(P('M-24 3 Q-18 -10 -10 -5 Q-2 -14 6 -6 Q16 -12 24 3 Z', '#5CC25F') + L('M-12 0 L-10 -4 M4 0 L6 -4', 1.4)),
  ],
});
const BLATT = (f, a) => P('M0 14 Q-14 4 -9 -8 Q-4 -6 0 -17 Q4 -6 9 -8 Q14 4 0 14 Z', f, 1.8) + L('M0 18 L0 -8 M0 6 L-6 -1 M0 6 L6 -1', 1.3, a);
figur('herbstblaetter', 'tag', { dauer: [9, 12] }, {
  vb: [-22, -22, 44, 44], huelle: [-14, -18, 28, 36], bahn: { art: 'faellt', pendel: 34, hz: 0.33 }, versatz: [[0, 0, 1], [-54, -46, 0.85], [48, -70, 1.05], [96, -20, 0.8], [-100, -84, 0.95]], tipp: 'dreht', funken: ['#E8752E', '#FFB52E', '#C23B22'],
  teile: [T(BLATT('#E8752E', '#7A3412'), [0, 0], [['dreh', 38, 0.33, 0.25, 0], ['sx', 0.35, 0.5, 0, 0.75]])],
});
figur('fallschirmbaer', 'tag', { dauer: [10, 13] }, {
  vb: [-46, -64, 92, 116], huelle: [-38, -54, 76, 96], bahn: { art: 'faellt', pendel: 22, hz: 0.22 }, tipp: 'wackelt', funken: ['#FF4FC8', '#19C6D4', '#FFD65A'],
  teile: [
    T(L('M-36 -18 L-7 14 M-12 -20 L-4 12 M12 -20 L4 12 M36 -18 L7 14', 1.3)
      + P('M-38 -16 Q-36 -54 0 -54 Q36 -54 38 -16 Q25 -26 13 -16 Q0 -26 -13 -16 Q-25 -26 -38 -16 Z', '#FF4FC8', 2.4) + P('M-13 -16 Q-14 -44 0 -54 Q14 -44 13 -16 Q0 -26 -13 -16 Z', '#FFF7E8', 1.6)),
    T(E(0, 26, 10, 11, '#B8793E') + E(0, 28, 6, 7, '#EBC79A', 0) + L('M-6 34 L-8 41 M6 34 L8 41', 7) + L('M-6 34 L-8 41 M6 34 L8 41', 4, '#B8793E') + L('M-8 22 L-9 13 M8 22 L9 13', 6.4) + L('M-8 22 L-9 13 M8 22 L9 13', 3.6, '#B8793E'), [0, 14], [['dreh', 7, 0.5, 0.2, 0]]),
    T(E(-8, 3, 4.4, 4.4, '#B8793E', 1.8) + E(8, 3, 4.4, 4.4, '#B8793E', 1.8) + E(0, 9, 10.6, 9.4, '#B8793E') + E(0, 12, 5, 3.8, '#EBC79A', 0) + N(0, 10.4, 1.8, I) + AUGE(-4, 7, 1.7) + AUGE(4, 7, 1.7) + L('M-2.4 14 Q0 16 2.4 14', 1.3), [0, 14], [['dreh', 5, 0.5, 0.2, 0]]),
  ],
});
figur('wolkenwal', 'tag', { ort: 'himmel_fern', dauer: [15, 18] }, {
  vb: [-84, -70, 164, 120], huelle: [-66, -34, 126, 64], sk: 0.9, bahn: { art: 'quer', welle: 12, hz: 0.18, neig: 0.5 }, tipp: 'huepft', funken: ['#8FD3FF', '#CFF0FF'],
  teile: [
    T(P('M-40 2 Q-58 -2 -62 -26 Q-72 -26 -78 -34 Q-60 -38 -56 -28 Q-50 -40 -36 -34 Q-46 -26 -46 -20 Q-42 -10 -30 -8 Z', '#DDEFFC', 2.2, '#7FA6C9'), [-36, 0], [['dreh', 8, 0.5, 0, 0]]),
    T(P('M-42 2 Q-34 -24 -8 -24 Q4 -36 24 -28 Q48 -28 56 -8 Q64 14 44 22 Q32 30 16 24 Q0 32 -14 22 Q-34 22 -42 2 Z', W, 2.2, '#7FA6C9') + P('M52 8 Q38 24 14 20 Q-6 24 -22 14 Q12 16 52 8 Z', '#CFE6F7', 0) + N(38, -4, 3, I) + N(39, -5, 1, W) + L('M42 7 Q50 8 55 2', 2, '#7FA6C9') + N(32, 5, 4, '#FFB3C7', 0.6)),
    T(P('M8 14 Q2 32 -12 32 Q-12 18 -4 12 Z', '#DDEFFC', 2, '#7FA6C9'), [4, 12], [['dreh', 14, 0.5, 0.3, 0]]),
    T(L('M16 -32 Q14 -48 4 -50 M16 -32 Q18 -50 28 -52 M16 -32 L16 -54', 3, '#5DB7F0') + N(3, -47, 2.6, '#8FD3FF') + N(29, -48, 2.6, '#8FD3FF') + N(16, -58, 2.8, '#8FD3FF'), [16, -30], [['sy', 0.5, 0.5, 0, 0.5], ['deck', 0.5, 0.5, 0, 0.5]]),
  ],
});
figur('sonnenblume', 'tag', { ...BAND, dauer: [10, 13] }, {
  vb: [-40, -100, 80, 106], huelle: [-26, -90, 52, 90], sk: 0.95, bahn: { art: 'steht' }, tipp: 'wackelt', funken: ['#FFC928', '#FFE27A'],
  teile: [
    T(L('M0 0 Q-5 -30 0 -58', 7) + L('M0 0 Q-5 -30 0 -58', 4, '#4E9A57') + P('M-2 -18 Q-20 -36 -27 -20 Q-18 -10 -2 -18 Z', '#5CC25F', 1.8) + P('M-2 -30 Q14 -48 24 -34 Q14 -22 -2 -30 Z', '#5CC25F', 1.8), [0, 0], [['dreh', 3, 0.35, 0, 0]]),
    T([0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330].map(a => `<ellipse cx='0' cy='-85' rx='5.4' ry='11' fill='#FFC928' stroke='${I}' stroke-width='1.6' transform='rotate(${a} 0 -66)'/>`).join(''), [0, -66], [['dreh', 10, 0.2, 0, 0], ['x', 3, 0.35, 0.02, 0]]),
    T(E(0, -66, 14, 14, '#8A5A33') + N(-5, -68, 2.4, I) + N(5, -68, 2.4, I) + N(-4.4, -69, 0.9, W) + N(5.6, -69, 0.9, W) + L('M-5 -61 Q0 -56 5 -61', 1.8) + N(-9, -62, 2.4, '#FF9A7A', 0.7) + N(9, -62, 2.4, '#FF9A7A', 0.7), [0, -66], [['x', 3, 0.35, 0.02, 0]]),
  ],
});

/* =============================================================== Nacht (helle Kante, damit sich die Figuren vom dunklen Tisch abheben) */
const NL = '#B9A8FF';
const HALO = (d, w = 6) => `<path d='${d}' fill='${NL}' fill-opacity='0.5' stroke='${NL}' stroke-opacity='0.5' stroke-width='${w}' stroke-linejoin='round' stroke-linecap='round'/>`;
figur('waschbaer', 'nacht', { ...BAND, dauer: [9, 12] }, {
  vb: [-46, -66, 92, 74], huelle: [-30, -54, 60, 54], sk: 1.05, bahn: { art: 'steht' }, tipp: 'duckt', funken: ['#FFD65A', '#FFF2B0'], defs: GL('wb', '#FFE27A', 0.6),
  teile: [
    T(P('M-14 -4 Q-40 -4 -36 -26 Q-32 -38 -24 -28 Q-24 -16 -10 -14 Z', '#9A93AD') + L('M-35 -22 L-25 -19 M-34 -12 L-24 -11', 5, '#4B4257'), [-12, -8], [['dreh', 8, 0.5, 0, 0]]),
    T(HALO('M-17 0 Q-18 -28 0 -28 Q18 -28 17 0 Z', 5) + P('M-17 0 Q-18 -28 0 -28 Q18 -28 17 0 Z', '#9A93AD') + E(0, -8, 9, 9, '#D8D2E6', 0)),
    T(HALO('M-20 -36 L-20 -54 L-7 -48 L7 -48 L20 -54 L20 -36 Q18 -23 0 -22 Q-18 -23 -20 -36 Z', 5) + P('M-19 -40 L-20 -54 L-7 -48 Z M19 -40 L20 -54 L7 -48 Z', '#9A93AD', 2) + E(0, -36, 20, 14, '#9A93AD') + P('M-20 -36 Q-11 -46 -2 -36 Q-9 -27 -20 -36 Z M20 -36 Q11 -46 2 -36 Q9 -27 20 -36 Z', '#3A3248', 0) + E(0, -29, 7, 5, W, 0) + N(0, -32, 2.6, I)
      + N(-9, -36, 3, W) + N(9, -36, 3, W) + N(-8.4, -36, 1.7, I) + N(9.6, -36, 1.7, I), [0, -26], [['dreh', 5, 0.35, 0, 0]]),
    T(SCHEIN('wb', 24, -12, 20) + L('M14 -16 L24 -18', 3.4, '#4B4257') + R(19, -18, 10, 13, 3, '#FFD65A', 1.8) + L('M20 -20 Q24 -26 28 -20', 1.6), [20, -18], [['dreh', 8, 0.6, 0.2, 0]]),
  ],
});
figur('fuchs', 'nacht', { ...BAND, dauer: [8, 10] }, {
  vb: [-64, -54, 116, 62], huelle: [-48, -44, 92, 44], bahn: { art: 'band', tempo: 32, hub: 3, hz: 2.4 }, tipp: 'huepft', funken: ['#FF8A3C', '#FFD9B0'], schatten: true,
  teile: [
    T(HALO('M-18 -20 Q-40 -38 -52 -20 Q-40 -8 -18 -14 Z') + P('M-18 -21 Q-38 -38 -52 -20 Q-38 -8 -18 -14 Z', '#F0752E') + P('M-44 -29 Q-52 -26 -54 -19 Q-46 -13 -40 -14 Q-46 -20 -44 -29 Z', W, 1.6), [-18, -18], [['dreh', 9, 1.2, 0, 0]]),
    T(L('M-13 -13 L-16 -1', 6.6) + L('M-13 -13 L-16 -1', 3.6, '#5A3326'), [-13, -13], [['dreh', 22, 1.2, 0, 0]]),
    T(L('M11 -13 L10 -1', 6.6) + L('M11 -13 L10 -1', 3.6, '#5A3326'), [11, -13], [['dreh', 22, 1.2, 0.5, 0]]),
    T(L('M-8 -13 L-9 -1', 6.6) + L('M-8 -13 L-9 -1', 3.6, '#F0752E'), [-8, -13], [['dreh', 22, 1.2, 0.5, 0]]),
    T(L('M16 -13 L17 -1', 6.6) + L('M16 -13 L17 -1', 3.6, '#F0752E'), [16, -13], [['dreh', 22, 1.2, 0, 0]]),
    T(HALO('M-20 -16 Q-18 -27 0 -26 Q18 -28 21 -16 Q14 -7 0 -8 Q-14 -7 -20 -16 Z') + P('M-20 -16 Q-18 -27 0 -26 Q18 -28 21 -16 Q14 -7 0 -8 Q-14 -7 -20 -16 Z', '#F0752E')),
    T(HALO('M12 -30 L14 -44 L24 -38 L30 -44 L32 -28 L44 -18 Q28 -10 16 -18 Z') + P('M13 -30 L13 -45 L22 -38 Z M23 -38 L30 -46 L32 -30 Z', '#F0752E', 1.8) + P('M12 -28 Q22 -42 33 -30 L45 -19 Q26 -10 15 -18 Z', '#F0752E') + P('M20 -17 Q30 -24 45 -19 Q30 -12 20 -17 Z', W, 0) + N(45, -19, 2.4, I) + AUGE(26, -28), [14, -22], [['dreh', 4, 1.2, 0.2, 0]]),
  ],
});
figur('gespenst', 'nacht', { dauer: [11, 14] }, {
  vb: [-44, -54, 88, 104], huelle: [-28, -40, 56, 74], defs: GL('gs', '#BFE8FF', 0.45), bahn: { art: 'quer', welle: 24, hz: 0.24, neig: 0.2 }, tipp: 'blass', funken: ['#BFE8FF', '#FFFFFF'],
  teile: [
    T(SCHEIN('gs', 0, -4, 42), [0, 0], [['deck', 0.2, 0.4, 0, 0.8]]),
    T(P('M-24 24 L-24 -10 Q-24 -40 0 -40 Q24 -40 24 -10 L24 24 Q18 34 12 24 Q6 16 0 26 Q-6 34 -12 24 Q-18 16 -24 24 Z', '#F2F6FF', 2.2, '#8E86C9'), [0, -36], [['dreh', 5, 0.45, 0, 0]]),
    T(P('M22 -6 Q36 -14 36 -2 Q32 6 22 6 Z', '#F2F6FF', 2, '#8E86C9'), [22, 0], [['dreh', 18, 0.9, 0, 0]]),
    T(E(-5, -16, 4, 5.4, I, 0) + E(11, -16, 4, 5.4, I, 0) + N(-3.6, -18, 1.4, W) + N(12.4, -18, 1.4, W) + N(-11, -7, 4, '#FFB3D1', 0.8) + N(17, -7, 4, '#FFB3D1', 0.8) + E(3, -4, 4, 5, '#7A5AC8', 0), [3, -16], [['x', 2, 0.45, 0.1, 0]]),
  ],
});
figur('hexenkatze', 'nacht', { dauer: [8, 10] }, {
  vb: [-72, -70, 140, 100], huelle: [-52, -52, 106, 68], defs: GL('hk', '#FF4FC8', 0.45), bahn: { art: 'quer', welle: 20, hz: 0.33, neig: 0.6 }, tipp: 'dreht', funken: ['#FF4FC8', '#19C6D4', '#FFD65A'],
  teile: [
    T(SCHEIN('hk', -46, 6, 22) + N(-58, 2, 1.8, '#FFD65A') + N(-52, 14, 1.4, '#19C6D4') + N(-64, 10, 1.4, '#FF4FC8'), [-46, 6], [['deck', 0.35, 2, 0, 0.65]]),
    T(L('M-26 7 L50 1', 6.4) + L('M-26 7 L50 1', 3.6, '#C98A4B') + P('M-24 2 L-52 -4 L-56 8 L-52 18 L-24 12 Z', '#FFC95A') + L('M-30 7 L-50 2 M-30 8 L-50 12 M-26 1 L-26 13', 1.6)),
    T(P('M-10 0 Q-28 -8 -24 -24 Q-18 -14 -4 -8 Z', '#5B4B8A', 1.8, NL), [-8, -2], [['dreh', 12, 0.8, 0, 0]]),
    T(P('M-10 3 Q-12 -22 6 -22 Q20 -20 18 1 Z', '#5B4B8A', 2, NL)),
    T(P('M0 -26 L-1 -38 L9 -32 Z M16 -32 L24 -38 L24 -26 Z', '#5B4B8A', 1.8, NL) + E(12, -25, 13, 10.6, '#5B4B8A', 0) + `<ellipse cx='12' cy='-25' rx='13' ry='10.6' fill='none' stroke='${NL}' stroke-width='1.8'/>` + E(8, -26, 3, 3.6, '#E8FF7A', 0) + E(18, -26, 3, 3.6, '#E8FF7A', 0) + E(8.6, -26, 1, 3, I, 0) + E(18.6, -26, 1, 3, I, 0) + N(13, -21, 1.6, '#FF9AD8'), [8, -18], [['dreh', 4, 0.6, 0, 0]]),
    T(P('M-6 -34 L28 -36 L24 -40 Q18 -56 2 -62 Q4 -48 0 -38 Z', '#8E3FD1', 2, NL) + L('M0 -39 L24 -41', 3.4, '#FFD65A'), [10, -34], [['dreh', 4, 0.6, 0, 0]]),
  ],
});
figur('rakete', 'nacht', { ort: 'aufsteigend', dauer: [6, 8] }, {
  vb: [-34, -56, 68, 124], huelle: [-22, -48, 44, 84], defs: GL('rk', '#FF9A3C', 0.6), bahn: { art: 'steigt', pendel: 10, hz: 0.3, kurve: 1.5 }, tipp: 'weg', funken: ['#FFD65A', '#FF8A3C', '#FFFFFF'],
  teile: [
    T(SCHEIN('rk', 0, 38, 26) + P('M-9 22 Q-12 44 0 60 Q12 44 9 22 Z', '#FF8A3C', 0) + P('M-5 22 Q-6 36 0 46 Q6 36 5 22 Z', '#FFF2B0', 0), [0, 22], [['sy', 0.25, 6, 0, 0.9]]),
    T(P('M-13 4 L-24 20 L-22 28 L-10 20 Z M13 4 L24 20 L22 28 L10 20 Z', '#E8352E') + P('M0 -48 Q18 -28 14 8 L10 22 L-10 22 L-14 8 Q-18 -28 0 -48 Z', '#F2F0FF', 2.2) + P('M0 -48 Q11 -37 14 -24 L-14 -24 Q-11 -37 0 -48 Z', '#E8352E') + E(0, -10, 8, 8, '#8FD3FF', 2.2) + R(-10, 16, 20, 6, 2, '#5A5168', 1.6) + L('M0 6 L0 20', 3, '#E8352E')),
    T(P('M-5 -9 L-6 -15 L-2 -13 L2 -13 L6 -15 L5 -9 Q0 -4 -5 -9 Z', '#FFB347', 1.1) + N(-2, -10.4, 0.9, I) + N(2, -10.4, 0.9, I), [0, -10], [['dreh', 10, 0.6, 0, 0]]),
  ],
});
figur('schaefchen', 'nacht', { dauer: [10, 13] }, {
  vb: [-42, -40, 84, 66], huelle: [-28, -24, 58, 44], bahn: { art: 'quer', welle: 0, hz: 0.5, neig: 0, hub: 34 }, versatz: [[0, 0, 1], [-74, 0, 1], [-148, 0, 1]], tipp: 'huepft', funken: ['#FFFFFF', '#BFE8FF'],
  teile: [
    T(L('M-10 8 L-13 19 M8 8 L11 19 M-3 9 L-3 19', 4.4, '#8E86C9'), [0, 8], [['sx', 0.2, 1, 0, 1]]),
    T(P('M-22 4 Q-30 -4 -22 -10 Q-22 -22 -10 -19 Q0 -28 10 -19 Q22 -20 21 -8 Q28 2 18 7 Q12 15 2 10 Q-8 16 -14 9 Q-22 11 -22 4 Z', '#F6F4FF', 2, '#8E86C9')),
    T(P('M14 -14 L6 -10 L14 -7 Z', '#5B5480', 1.4, '#8E86C9') + E(21, -9, 8, 9, '#5B5480', 1.6, -12) + E(17, -17, 7, 4.6, '#F6F4FF', 0) + L('M19 -9 q2 1.6 4 0', 1.6, W) + L('M24 -9 q1.6 1.4 3 0', 1.6, W), [16, -8], [['dreh', 5, 0.5, 0, 0]]),
  ],
});
figur('planet', 'nacht', { dauer: [13, 16] }, {
  vb: [-56, -36, 112, 72], huelle: [-46, -26, 92, 52], defs: GL('pl', '#FFB347', 0.4), bahn: { art: 'quer', welle: 10, hz: 0.12, neig: 0 }, tipp: 'dreht', funken: ['#FFD9A0', '#C9B6FF', '#FFFFFF'],
  teile: [
    T(SCHEIN('pl', 0, 0, 36), [0, 0], [['deck', 0.2, 0.3, 0, 0.8]]),
    T(P('M-44 10 Q-46 -4 0 -12 Q44 -20 46 -8 L30 -6 Q26 -10 0 -6 Q-28 0 -30 6 Z', '#C9B6FF', 1.6)),
    T(E(0, 0, 23, 23, '#FFB347') + P('M-21 -9 Q0 -3 21 -10 L22.6 -3 Q0 5 -22.6 -2 Z', '#F08A4B', 0) + P('M-20 11 Q0 17 20 10 L16 16 Q0 21 -16 16 Z', '#F08A4B', 0) + E(-9, -13, 6, 3.4, '#FFE0B0', 0, -30) + E(8, -8, 2, 3, I, 0) + E(-4, -7, 2, 3, I, 0) + L('M-1 -2 Q3 1 7 -3', 1.7)),
    T(P('M-44 10 Q-40 20 0 12 Q46 4 46 -8 L31 -5 Q26 0 0 5 Q-26 10 -30 6 Z', '#C9B6FF', 1.6) + L('M-36 12 Q-4 14 38 -3', 1.6, '#8E7BE0')),
  ],
});
figur('roboter', 'nacht', { ...BAND, dauer: [10, 12] }, {
  vb: [-40, -80, 80, 86], huelle: [-24, -68, 48, 68], sk: 0.95, defs: GL('rb', '#19E6F4', 0.7), bahn: { art: 'band', tempo: 14, hub: 2, hz: 2 }, tipp: 'huepft', funken: ['#19E6F4', '#FF4FC8', '#FFD65A'], schatten: true,
  teile: [
    T(R(-15, -8, 12, 8, 4, '#5A5168') + R(3, -8, 12, 8, 4, '#5A5168')),
    T(L('M-16 -26 L-22 -14', 6) + L('M-16 -26 L-22 -14', 3.4, '#C8D3E6'), [-16, -26], [['dreh', 18, 1, 0, 0]]),
    T(HALO('M-9 -31 L9 -31 Q15 -31 15 -25 L15 -14 Q15 -8 9 -8 L-9 -8 Q-15 -8 -15 -14 L-15 -25 Q-15 -31 -9 -31 Z', 5) + R(-15, -31, 30, 23, 6, '#C8D3E6') + R(-8, -26, 16, 11, 3, '#2A2340', 1.4)),
    T(L('M-6 -20 L-3 -20 L-1 -24 L2 -17 L4 -20 L6 -20', 1.8, '#19E6F4'), [0, -20], [['deck', 0.35, 1.6, 0, 0.65]]),
    T(L('M16 -26 L23 -17', 6) + L('M16 -26 L23 -17', 3.4, '#C8D3E6'), [16, -26], [['dreh', 18, 1, 0.5, 0]]),
    T(SCHEIN('rb', 0, -70, 12) + L('M0 -56 L0 -66', 2.4, '#C8D3E6') + N(0, -69, 3.6, '#19E6F4'), [0, -56], [['deck', 0.35, 1, 0, 0.65], ['dreh', 6, 2, 0, 0]]),
    T(HALO('M-10 -57 L10 -57 Q18 -57 18 -49 L18 -43 Q18 -35 10 -35 L-10 -35 Q-18 -35 -18 -43 L-18 -49 Q-18 -57 -10 -57 Z', 5) + R(-18, -57, 36, 22, 8, '#C8D3E6') + R(-13, -53, 27, 14, 6, '#2A2340', 1.4) + N(-5, -46, 3.2, '#19E6F4') + N(7, -46, 3.2, '#19E6F4'), [0, -34], [['dreh', 4, 0.5, 0, 0]]),
  ],
});
figur('nachtzug', 'nacht', { ort: 'himmel_fern', dauer: [12, 15] }, {
  vb: [-104, -50, 190, 74], huelle: [-94, -26, 168, 44], sk: 0.9, defs: GL('nz', '#FFE27A', 0.55), bahn: { art: 'quer', welle: 12, hz: 0.16, neig: 0.6 }, tipp: 'huepft', funken: ['#FFE27A', '#FF4FC8', '#19E6F4'],
  teile: [
    T(L('M-100 17 L78 17', 1.6, '#8E86C9') + N(-90, 17, 2, '#FFE27A') + N(-50, 17, 2, '#FFE27A') + N(-10, 17, 2, '#FFE27A') + N(30, 17, 2, '#FFE27A') + N(70, 17, 2, '#FFE27A'), [0, 17], [['deck', 0.3, 0.8, 0, 0.7]]),
    T(L('M-52 6 L-46 6 M-4 6 L4 6', 3, NL) + R(-94, -18, 42, 28, 6, '#7A4FD1', 2) + R(-46, -18, 42, 28, 6, '#2F6BD8', 2) + [[-88], [-75], [-62.5], [-40], [-27], [-14.5]].map(a => R(a[0], -12, 8, 10, 2, '#FFE27A', 1.2)).join('')),
    T(R(4, -20, 26, 30, 5, '#D13F8E', 2) + R(10, -14, 13, 11, 2, '#FFE27A', 1.2) + R(28, -10, 36, 20, 7, '#D13F8E', 2) + P('M44 -10 L42 -22 L54 -22 L52 -10 Z', '#5A5168', 1.8) + SCHEIN('nz', 68, 0, 18) + N(64, 0, 4, '#FFF7C8') + P('M62 8 L72 14 L58 14 Z', '#FFD65A', 1.4)),
    T([-84, -62, -36, -14, 12, 34, 52].map(x => E(x, 12, 5, 5, '#5A5168', 1.8) + N(x, 12, 1.6, '#FFD65A')).join('')),
    T(P('M48 -26 l2 4 4.4 .6 -3.2 3 .8 4.4 -4 -2 -4 2 .8 -4.4 -3.2 -3 4.4 -.6 Z', '#FFE27A', 0) + N(36, -34, 3, '#FFFFFF', 0.8) + N(24, -40, 4, '#FFFFFF', 0.5) + N(10, -44, 5, '#FFFFFF', 0.3), [48, -24], [['deck', 0.35, 1.2, 0, 0.65], ['x', 3, 1.2, 0.25, 0]]),
  ],
});
figur('kuerbis', 'nacht', { ...BAND, dauer: [10, 13] }, {
  vb: [-50, -66, 100, 74], huelle: [-30, -50, 60, 50], sk: 1, defs: GL('kb', '#FF9A3C', 0.6), bahn: { art: 'steht' }, tipp: 'huepft', funken: ['#FFB347', '#FFE27A', '#FF6B2E'],
  teile: [
    T(SCHEIN('kb', 0, -20, 48), [0, -20], [['deck', 0.25, 1.3, 0, 0.7]]),
    T(L('M0 -40 Q2 -50 10 -50', 6.4) + L('M0 -40 Q2 -50 10 -50', 3.6, '#4E9A57') + E(-15, -20, 14, 19, '#E8752E') + E(15, -20, 14, 19, '#E8752E') + E(0, -20, 15, 21, '#FF8F3C')),
    T(P('M-16 -26 L-9 -34 L-4 -25 Z M16 -26 L9 -34 L4 -25 Z M-2.6 -19 L0 -23 L2.6 -19 Z M-18 -16 L-11 -13 L-8 -16 L-3 -12 L3 -12 L8 -16 L11 -13 L18 -16 Q10 -3 0 -3 Q-10 -3 -18 -16 Z', '#FFE95A', 1.4, '#8A3A12'), [0, -18], [['deck', 0.22, 2.2, 0, 0.78]]),
  ],
});
figur('himmelsqualle', 'nacht', { ort: 'aufsteigend', dauer: [13, 16] }, {
  vb: [-46, -46, 92, 104], huelle: [-28, -32, 56, 78], defs: GL('hq', '#FF7AE0', 0.5), bahn: { art: 'steigt', pendel: 20, hz: 0.18 }, versatz: [[0, 0, 1], [58, 62, 0.6], [-52, 88, 0.5]], tipp: 'puls', funken: ['#FF7AE0', '#7AF0FF', '#FFFFFF'],
  teile: [
    T(SCHEIN('hq', 0, -6, 44), [0, -6], [['deck', 0.25, 0.7, 0, 0.75]]),
    T(L('M-16 2 Q-22 16 -14 26 T-16 46', 2.6, '#FF9AE8') + L('M16 2 Q10 16 18 26 T14 46', 2.6, '#FF9AE8'), [0, 0], [['dreh', 5, 0.7, 0, 0], ['sy', 0.12, 0.7, 0.2, 1]]),
    T(L('M-6 2 Q-12 14 -4 22 T-6 40 M6 2 Q0 14 8 22 T4 40', 3.6, '#C9B6FF'), [0, 0], [['dreh', -5, 0.7, 0.1, 0], ['sy', 0.15, 0.7, 0.3, 1]]),
    T(P('M-26 2 Q-26 -32 0 -32 Q26 -32 26 2 Q19 -5 13 3 Q6 -5 0 3 Q-6 -5 -13 3 Q-19 -5 -26 2 Z', '#E85FCB', 2, '#FFD0F5') + E(-10, -19, 6, 4, '#FFC2F0', 0, -35) + N(-6, -8, 2.4, I) + N(8, -8, 2.4, I) + L('M-1 -5 Q1 -3 3 -5', 1.5), [0, -10], [['sx', 0.09, 0.7, 0, 1], ['sy', -0.09, 0.7, 0, 1]]),
  ],
});
const PILZ = (x, h, r, f) => P(`M${x - r * 0.3} 0 Q${x - r * 0.15} ${-h * 0.5} ${x - r * 0.25} ${-h} L${x + r * 0.25} ${-h} Q${x + r * 0.15} ${-h * 0.5} ${x + r * 0.3} 0 Z`, '#E6F7FF', 1.8) + P(`M${x - r} ${-h + 2} Q${x - r} ${-h - r * 1.25} ${x} ${-h - r * 1.25} Q${x + r} ${-h - r * 1.25} ${x + r} ${-h + 2} Q${x} ${-h - r * 0.25} ${x - r} ${-h + 2} Z`, f) + N(x - r * 0.45, -h - r * 0.45, r * 0.18, W, 0.9) + N(x + r * 0.3, -h - r * 0.7, r * 0.2, W, 0.9);
figur('leuchtpilze', 'nacht', { ...BAND, dauer: [11, 14] }, {
  vb: [-54, -70, 108, 76], huelle: [-34, -52, 68, 52], sk: 1, defs: GL('lp', '#19E6F4', 0.55) + GL('lq', '#FF4FC8', 0.5), bahn: { art: 'steht' }, tipp: 'puls', funken: ['#19E6F4', '#B8FFF6', '#FF9AE8'],
  teile: [
    T(SCHEIN('lp', -4, -30, 40) + SCHEIN('lq', 22, -18, 24), [0, -20], [['deck', 0.3, 0.45, 0, 0.7]]),
    T(PILZ(22, 14, 11, '#FF4FC8'), [22, 0], [['sy', 0.05, 0.6, 0.3, 1]]),
    T(PILZ(-22, 10, 9, '#8E6BFF'), [-22, 0], [['sy', 0.06, 0.7, 0.6, 1]]),
    T(PILZ(-1, 28, 17, '#19B9D4') + N(-5, -21, 1.8, I) + N(4, -21, 1.8, I) + L('M-2.4 -16 Q0 -14 2 -16', 1.4), [0, 0], [['sy', 0.035, 0.5, 0, 1]]),
    T(N(-18, -42, 1.8, '#B8FFF6') + N(12, -56, 1.6, '#B8FFF6') + N(26, -38, 1.6, '#FF9AE8') + N(-28, -28, 1.4, '#C9B6FF'), [0, -40], [['y', 6, 0.3, 0, 0], ['deck', 0.45, 0.6, 0, 0.5]]),
  ],
});
figur('kaesemaus', 'nacht', { ...BAND, dauer: [7, 9] }, {
  vb: [-58, -46, 104, 52], huelle: [-32, -36, 66, 36], sk: 1.1, bahn: { art: 'band', tempo: 36, hub: 3, hz: 3.4 }, tipp: 'weg', funken: ['#FFD65A', '#FFF2B0'], schatten: true,
  teile: [
    T(L('M-18 -7 Q-34 2 -40 -10 T-54 -12', 2.8, '#FFB3C7'), [-18, -7], [['dreh', 9, 1.7, 0, 0]]),
    T(L('M-8 -4 L-12 -1 M8 -4 L10 -1', 3.4, '#FFB3C7'), [0, -4], [['x', 3, 3.4, 0, 0]]),
    T(HALO('M-20 -6 Q-20 -24 0 -22 Q22 -22 30 -8 Q14 0 -8 -1 Q-18 0 -20 -6 Z') + P('M-20 -6 Q-20 -24 0 -22 Q20 -24 31 -9 Q16 -1 -8 -1 Q-18 0 -20 -6 Z', '#B7AECB') + E(8, -24, 7.4, 7.8, '#B7AECB') + E(8, -24, 4.4, 4.8, '#FFB3C7', 0) + N(31, -9, 2.6, '#FF7A9A') + AUGE(20, -14, 2.3) + L('M26 -8 L34 -4 M26 -9 L35 -12', 1.1)),
    T(P('M-22 -20 L8 -28 L8 -18 L-22 -12 Z', '#FFD65A', 0) + P('M-20 -20 L4 -34 L10 -22 Z', '#FFE27A', 1.8) + P('M-20 -20 L10 -22 L10 -13 L-20 -12 Z', '#FFC928', 1.8) + N(-10, -16, 2.2, '#D99A1E') + N(2, -18, 2.6, '#D99A1E') + N(0, -27, 1.8, '#E8B53A'), [-4, -14], [['y', 1.4, 3.4, 0.3, 0], ['dreh', 3, 1.7, 0, 0]]),
  ],
});
figur('pinguine', 'nacht', { ...BAND, dauer: [10, 13] }, {
  vb: [-28, -62, 60, 68], huelle: [-17, -50, 36, 50], sk: 0.95, bahn: { art: 'band', tempo: 13, hub: 2, hz: 2.4 }, versatz: [[0, 0, 1], [-38, 0, 0.8], [-68, 0, 0.62]], tipp: 'huepft', funken: ['#BFE8FF', '#FFFFFF'], schatten: true,
  teile: [
    T(E(-6, -2, 6.4, 3, '#FF9A3C', 1.6) + E(8, -2, 6.4, 3, '#FF9A3C', 1.6)),
    T(HALO('M-14 -4 Q-18 -48 1 -49 Q20 -48 16 -4 Z', 5) + P('M-14 -5 Q-18 -48 1 -49 Q20 -48 16 -5 Q1 1 -14 -5 Z', '#3C4470') + P('M-7 -6 Q-10 -32 4 -33 Q17 -32 13 -6 Q3 -2 -7 -6 Z', W, 0) + E(6, -38, 8, 6, W, 0) + AUGE(4, -39, 2) + AUGE(11, -39, 2) + P('M6 -36 L18 -33 L7 -31 Z', '#FF9A3C', 1.4) + P('M-13 -30 Q1 -24 17 -30 L17 -25 Q1 -19 -13 -25 Z', '#E8352E', 1.4), [0, 0], [['dreh', 6, 1.2, 0, 0]]),
    T(P('M-11 -26 Q-24 -16 -18 -8 Q-10 -12 -9 -22 Z', '#3C4470', 1.8), [-10, -24], [['dreh', 14, 1.2, 0.2, 0]]),
  ],
});

/* =============================================================== Ausgabe */
const j = v => JSON.stringify(v);
for (const [id, f] of Object.entries(F)) if (/["\\]/.test(j(f.teile.map(t => t.svg)).replace(/^\[|\]$/g, '').replace(/^"|"$/g, '').replace(/","/g, ''))) throw new Error('Anführungszeichen im SVG: ' + id);
const text = '{\n' + Object.entries(F).map(([id, f]) => ' ' + j(id) + ': ' + j(f)).join(',\n') + '\n}';
const wr = (p, s) => { const f = path.join(root, p); if (!fs.existsSync(f) || fs.readFileSync(f, 'utf8') !== s) { fs.writeFileSync(f, s); console.log('geschrieben: ' + p); } };
wr('game/scripts/ui/nature_figures_data.gd', 'extends RefCounted\n# Erzeugt von tools/natur/figuren.mjs – nicht von Hand ändern (Zeichnungen und Bewegung der Natur-Figuren, gleich webclient/natur_figuren.js).\n\nconst JSON_TEXT := r"""' + text + '"""\n');
const jsp = path.join(root, 'webclient/natur_figuren.js');
if (fs.existsSync(jsp)) {
  const s = fs.readFileSync(jsp, 'utf8'), a = s.indexOf('/*FIGUREN-DATEN*/'), b = s.indexOf('/*FIGUREN-ENDE*/');
  if (a < 0 || b < a) throw new Error('natur_figuren.js: Marker fehlen');
  wr('webclient/natur_figuren.js', s.slice(0, a + 17) + text + s.slice(b));
}
// Tabellenzeilen: Tag nach „strand“, Nacht nach „astronaut“; vorhandene Zeilen der Figuren werden ersetzt
for (const p of ['game/scripts/ui/nature_table.gd', 'webclient/natur.js']) {
  const alt = fs.readFileSync(path.join(root, p), 'utf8'), crlf = alt.includes('\r\n');
  let z = alt.replace(/\r\n/g, '\n').split('\n').filter(l => { const m = l.match(/^ {2}\{"id": "(\w+)", "seite"/); return !m || !F[m[1]]; });
  const zeile = e => '  ' + j(e).replace(/":/g, '": ').replace(/,"/g, ', "').replace(/\[(\d+),(\d+)\]/g, '[$1, $2]');
  const nach = (id, liste) => { const i = z.findIndex(l => l.startsWith('  {"id": "' + id + '"')); if (i < 0) throw new Error(p + ': ' + id);
    const komma = i + 1 < z.length && /^ {2}\{/.test(z[i + 1]); z[i] = z[i].replace(/,\s*$/, '') + ','; z.splice(i + 1, 0, ...liste.map((e, k) => zeile(e) + (komma || k < liste.length - 1 ? ',' : ''))); };
  nach('astronaut', TAB.filter(e => e.seite === 'nacht'));
  nach('strand', TAB.filter(e => e.seite === 'tag'));
  wr(p, crlf ? z.join('\r\n') : z.join('\n'));
}
console.log(Object.keys(F).length + ' Figuren (' + TAB.filter(e => e.seite === 'tag').length + ' Tag, ' + TAB.filter(e => e.seite === 'nacht').length + ' Nacht), ' + Math.round(text.length / 1024) + ' KB');
const bi = process.argv.indexOf('--bogen');
if (bi > 0) {
  const ns = 'http://www.w3.org/2000/svg';
  fs.writeFileSync(process.argv[bi + 1], '<!doctype html><meta charset=utf-8><style>body{margin:0;font:14px sans-serif;display:grid;grid-template-columns:repeat(8,1fr)}div{padding:4px;text-align:center}.tag{background:#EFE3CB}.nacht{background:#1D2148;color:#fff}svg{height:190px;width:100%;overflow:visible}</style>'
    + TAB.map(e => { const f = F[e.id]; return `<div class=${e.seite}><svg xmlns="${ns}" viewBox="${f.vb.join(' ')}"><defs>${f.defs}</defs>${f.teile.map(t => '<g>' + t.svg + '</g>').join('')}</svg>${e.id}</div>`; }).join(''));
}
