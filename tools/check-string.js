// Checks that snippet-string.js output decodes in the addon's own code (Share.lua), via the harness.
const { execFileSync } = require("child_process"), fs = require("fs"), path = require("path"), os = require("os");
const str = execFileSync("node", [path.join(__dirname, "snippet-string.js"), path.join(__dirname, "fixtures", "demo-fix.lua")],
  { encoding: "utf8" }).trim().split("\n").pop();
const tmp = path.join(os.tmpdir(), "amend-string-check.lua");
fs.writeFileSync(tmp, `STRING = "${str}"
AddonMenderDB = {}
local ns = LOGIN()
local s, why = ns.Decode(STRING)
EXPECT("snippet-string.js output decodes", s ~= nil, why)
EXPECT("fields read from AddFix", s and s.id == "demo-fix" and s.target == "Target" and s.title == "Demo fix")
`);
execFileSync("node", [path.join(__dirname, "harness.js"), tmp], { stdio: "inherit" });
