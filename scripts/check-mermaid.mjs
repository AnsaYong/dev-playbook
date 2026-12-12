// Checks that every ```mermaid block in the given Markdown files parses with Mermaid's own parser.
// Run by scripts/test-template.sh in a Node container (mermaid and jsdom installed there); no
// browser is needed because only the syntax is checked, not the drawing.
//   node check-mermaid.mjs docs/*.md
import fs from 'node:fs';
import { JSDOM } from 'jsdom';
const dom = new JSDOM('<!DOCTYPE html><body></body>');
globalThis.window = dom.window; globalThis.document = dom.window.document;
// Mermaid sanitises labels with DOMPurify, which needs these browser globals.
for (const k of ['Element', 'HTMLElement', 'Node', 'DocumentFragment', 'DOMParser', 'NodeFilter', 'NamedNodeMap', 'HTMLFormElement', 'Text', 'Comment']) globalThis[k] = dom.window[k];
const { default: mermaid } = await import('mermaid');
mermaid.initialize({ startOnLoad: false });
let bad = 0, n = 0;
for (const file of process.argv.slice(2)) {
  const text = fs.readFileSync(file, 'utf8');
  for (const m of text.matchAll(/```mermaid\n([\s\S]*?)```/g)) {
    n++;
    try { await mermaid.parse(m[1]); }
    catch (e) { bad++; console.error(`INVALID in ${file}:\n${m[1]}\n${e.message}`); }
  }
}
console.log(`${n} diagram(s) checked, ${bad} invalid`);
process.exit(bad ? 1 : 0);
