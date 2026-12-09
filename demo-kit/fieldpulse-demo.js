#!/usr/bin/env node
// FieldPulse demo helper. Works on Windows, macOS and Linux (needs Node.js 18+).
//
//   node fieldpulse-demo.js start          start the mock API on http://localhost:4010 (keep it open)
//   node fieldpulse-demo.js kill-switch    Incentives flag OFF  -> Incentives tab disappears
//   node fieldpulse-demo.js force-update   minimum version 99.0.0 -> "Update required" screen
//   node fieldpulse-demo.js normal         back to normal
//
// After a switch, send the app to the background and open it again: it re-reads /app-config.
'use strict';
const fs = require('fs');
const path = require('path');
const { spawn } = require('child_process');

const SPEC = path.join(__dirname, 'fieldpulse-mock-api.yaml');
const cmd = process.argv[2];

function setConfig(min, incentives) {
  let yaml = fs.readFileSync(SPEC, 'utf8');
  yaml = yaml.replace(/(minSupportedVersion: )'[^']*'/, `$1'${min}'`);
  yaml = yaml.replace(/( {18}incentives: )(true|false)/, `$1${incentives}`);
  fs.writeFileSync(SPEC, yaml);
  console.log(`app-config: minSupportedVersion=${min}, incentives=${incentives}`);
  // The mock reloads the file by itself; show what the app will now receive.
  setTimeout(async () => {
    try {
      const res = await fetch('http://localhost:4010/app-config');
      console.log(await res.text());
    } catch {
      console.log('(mock API is not running: start it with "node fieldpulse-demo.js start")');
    }
  }, 2000);
}

switch (cmd) {
  case 'start': {
    console.log('Mock API: http://localhost:4010  (emulator reaches it at http://10.0.2.2:4010)');
    console.log('Keep this window open. Press Ctrl+C to stop.\n');
    const child = spawn('npx', ['--yes', '@stoplight/prism-cli@5', 'mock', '-h', '0.0.0.0', '-p', '4010', SPEC], {
      stdio: 'inherit',
      shell: process.platform === 'win32',
    });
    child.on('exit', (code) => process.exit(code ?? 0));
    break;
  }
  case 'kill-switch':
    setConfig('1.0.0', false);
    break;
  case 'force-update':
    setConfig('99.0.0', true);
    break;
  case 'normal':
    setConfig('1.0.0', true);
    break;
  default:
    console.log('usage: node fieldpulse-demo.js start | kill-switch | force-update | normal');
    process.exit(1);
}
