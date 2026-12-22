#!/usr/bin/env node
// Turns snippet files into AMEND1: strings to paste in game with /amend import (the import window shows the code
// before anything is saved). Plain Node, no dependencies: copy this file anywhere.
//
//   node snippet-string.js my-fix.lua [more.lua ...]
//
// Each file is the snippet's code: one AddonMender.AddFix({ ... }) call with id = "...", target = "..." and
// title = "..." written as plain strings (that's where they're read from). The format matches Share.lua:
// "AMEND1:" + base64 of length-prefixed id, target, title and code (byte lengths), then the code's FNV-1a hash.
const fs = require("fs");

function fnv(buf) {
  let h = 2166136261n;
  for (const c of buf) h = ((h ^ BigInt(c)) * 16777619n) % 4294967296n;
  return h.toString(16).padStart(8, "0");
}
function field(code, name, file) {
  const m = code.match(new RegExp("^\\s*" + name + '\\s*=\\s*"([^"]+)"', "m"));
  if (!m) throw new Error(`${file}: write ${name} = "..." in its AddFix call`);
  return m[1];
}
function encode(s) {
  const parts = ["id", "target", "title", "code"].map((k) => {
    const b = Buffer.from(s[k], "utf8");
    return Buffer.concat([Buffer.from(b.length + ":"), b]);
  });
  parts.push(Buffer.from(fnv(Buffer.from(s.code, "utf8"))));
  return "AMEND1:" + Buffer.concat(parts).toString("base64");
}

const files = process.argv.slice(2);
if (!files.length) { console.error("usage: node snippet-string.js <snippet.lua> [...]"); process.exit(2); }
for (const f of files) {
  const code = fs.readFileSync(f, "utf8").replace(/\r\n/g, "\n");
  const s = { id: field(code, "id", f), target: field(code, "target", f), title: field(code, "title", f), code };
  if (!/^[\w.-]+$/.test(s.id)) throw new Error(`${f}: id may use letters, digits, . _ - only`);
  if (code.length > 30000) throw new Error(`${f}: over 30000 characters`);
  console.log(`# ${s.title} (${s.target}), fingerprint ${fnv(Buffer.from(code, "utf8"))}`);
  console.log(encode(s));
}
