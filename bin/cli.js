#!/usr/bin/env node
// Startet install.sh (Skill + Agenten nach ~/.claude oder ins Projekt). Argumente werden durchgereicht.
const { spawnSync } = require("child_process");
const path = require("path");

const skript = path.join(__dirname, "..", "install.sh");
const r = spawnSync("bash", [skript, ...process.argv.slice(2)], { stdio: "inherit" });
if (r.error) {
  console.error("bash nicht gefunden – Installation nur auf macOS/Linux (unter Windows: WSL).");
  process.exit(2);
}
process.exit(r.status === null ? 1 : r.status);
