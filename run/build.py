#!/usr/bin/env python3
"""Build a standalone page that assembles+runs a 6502asm.com-style .asm file."""
import json
import sys
from pathlib import Path

TEMPLATE = """<!doctype html>
<html><head><meta charset="utf-8"><title>6502 run</title>
<style>
 body{background:#111;color:#ccc;font-family:monospace;margin:14px}
 .widget{width:520px}
 textarea.code{width:520px;height:90px;background:#000;color:#6f6;font-size:11px}
 canvas.screen{width:480px;height:480px;image-rendering:pixelated;background:#000;border:2px solid #444;display:block}
 .messages{background:#000;color:#6f6;font-size:12px;white-space:pre-wrap;max-height:120px;overflow:auto}
 .notes{display:none}
 input{font-family:monospace}
</style></head><body>
<div class="widget">
 <div class="buttons">
  <input type="button" value="Assemble" class="assembleButton"/>
  <input type="button" value="Run" class="runButton"/>
  <input type="button" value="Reset" class="resetButton"/>
 </div>
 <textarea class="code"></textarea>
 <canvas class="screen" width="160" height="160"></canvas>
 <div class="messages"><pre><code></code></pre></div>
 <div class="notes" style="display:none"></div>
</div>
<script src="jquery-1.7.2.min.js"></script>
<script src="assembler.js"></script>
<script>
var SOURCE = __SOURCE__;
var KEYS = __KEYS__;
function sendKey(ch) {
  $(document).trigger(jQuery.Event('keypress', {which: ch, charCode: ch}));
}
$(document).ready(function () {
  $('.code').val(SOURCE);
  setTimeout(function () { $('.assembleButton').click(); }, 50);
  setTimeout(function () { $('.runButton').click(); }, 150);
  KEYS.forEach(function (k) { setTimeout(function () { sendKey(k[1]); }, k[0]); });
});
</script>
</body></html>
"""


def build(asm_path: Path, keys: list, out_path: Path) -> None:
    source = asm_path.read_text()
    html = (
        TEMPLATE
        .replace("__SOURCE__", json.dumps(source))
        .replace("__KEYS__", json.dumps(keys))
    )
    out_path.write_text(html)


if __name__ == "__main__":
    asm = Path(sys.argv[1])
    out = Path(sys.argv[2])
    keys = json.loads(sys.argv[3]) if len(sys.argv) > 3 else []
    build(asm, keys, out)
    print(f"wrote {out}")
