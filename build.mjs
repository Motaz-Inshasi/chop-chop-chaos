// Builds the game from src/:
//   chop-chop-chaos.html  - one self-contained file (open it straight from disk)
// (docs/ is now the Godot web export: godot --export-release "Web")
import { readFileSync, writeFileSync } from 'node:fs';

const here = p => new URL(p, import.meta.url);
const src = f => readFileSync(here('./src/' + f), 'utf8').replace(/^﻿/, '');
const js = ['util.js', 'audio.js', 'world.js', 'art.js', 'qr.js', 'net.js', 'game.js', 'coop.js'].map(src).join('\n');
const html = src('shell.html').replace('<!--SCRIPTS-->', () => '<script>\n' + js + '\n</script>');
writeFileSync(here('./chop-chop-chaos.html'), html);
console.log('built chop-chop-chaos.html', (html.length / 1024).toFixed(1) + ' KB');

