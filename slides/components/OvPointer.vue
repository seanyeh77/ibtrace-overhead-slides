<script setup>
import { useClicks } from '../utils/clicks.js'

// Overview deck: how libibtrace gets between UCP and UCT. Sources in seanyeh77/ibtrace, src/libibtrace:
// hooks/uct.c uct_iface_open() (calls the real one, then ibt_uct_hook()), uct_table.c ibt_uct_hook() (fills
// g_iface[n].real[] first, then writes the slots), hooks/uct.c k_ops (17 operations).
// The table is uct_iface_t.ops of type uct_iface_ops_t (UCX uct/api/tl.h); uct_mm_* is the shared memory transport.
// Step 0: UCP calls through the table. 1: when the table is reached. 2: old pointer saved. 3: field rewritten.
// 4: a call afterwards.
const clk = useClicks('OvPointer')
const on = (k) => ({ opacity: clk.value >= k ? 1 : 0 })
const off = (k) => ({ opacity: clk.value < k ? 1 : 0 })
const when = [
  { at: 1, t: ['UCX calls', 'uct_iface_open'] },
  { at: 1, t: ['real function', 'makes the table'] },
  { at: 2, t: ['libibtrace saves', 'old pointers'] },
  { at: 3, t: ['libibtrace writes', 'its own pointers'] },
].map((b, i) => ({ ...b, x: i * 325, w: 289 }))
const TY = 44, TH = 92
const Y = 216, HD = 48, RH = 52
const T = { x: 200, w: 560 }
const fields = ['ep_am_short', 'ep_am_bcopy', 'ep_pending_add']
const ry = (i) => Y + HD + i * RH
const row = ry(0) + RH / 2
const BH = HD + 3 * RH
const LY = 480
</script>

<template>
  <svg class="dg ovpt" viewBox="-2 -2 1268 652" width="1268" height="652">
    <defs>
      <marker id="ovpt-arw" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto">
        <path d="M0 0 L10 5 L0 10 z" fill="#333333" />
      </marker>
    </defs>

    <text x="0" y="24" class="cap fade" :style="on(1)">once per interface, inside MPI_Init</text>
    <g v-for="(b, i) in when" :key="i" class="fade" :style="on(b.at)">
      <rect :x="b.x" :y="TY" :width="b.w" :height="TH" class="bx" :class="[i > 1 ? 'add' : 'prog', { cur: clk === b.at }]" />
      <text v-for="(t, j) in b.t" :key="j" :x="b.x + b.w / 2" :y="TY + 38 + j * 32" text-anchor="middle" :class="t.startsWith('uct_') ? 'mono' : 'lab'">{{ t }}</text>
      <line v-if="i" class="ln" :x1="b.x - 36" :x2="b.x - 2" :y1="TY + TH / 2" :y2="TY + TH / 2" marker-end="url(#ovpt-arw)" />
    </g>

    <text :x="T.x" :y="Y - 16" class="cap">table of function pointers: uct_iface_ops_t</text>
    <rect x="0" :y="Y" width="130" :height="BH" class="bx prog" />
    <text x="65" :y="row + 8" text-anchor="middle" class="lab">UCP</text>
    <rect :x="T.x" :y="Y" :width="T.w" :height="BH" class="bx rec" />
    <text :x="T.x + 16" :y="Y + 33" class="cap">field</text>
    <text :x="T.x + 240" :y="Y + 33" class="cap">address of</text>
    <g v-for="(f, i) in fields" :key="f">
      <line class="rule" :x1="T.x" :x2="T.x + T.w" :y1="ry(i)" :y2="ry(i)" />
      <text :x="T.x + 16" :y="ry(i) + 35" class="mono">{{ f }}</text>
      <text :x="T.x + 240" :y="ry(i) + 35" class="mono fade" :style="off(3)">uct_mm_{{ f }}</text>
      <text :x="T.x + 240" :y="ry(i) + 35" class="mono hot fade" :style="on(3)">trace_{{ f.slice(3) }}</text>
    </g>
    <line class="rule" :x1="T.x + 228" :x2="T.x + 228" :y1="Y" :y2="Y + BH" />
    <rect x="970" :y="Y" width="294" :height="BH" class="bx lib" />
    <text x="1117" :y="Y + 33" text-anchor="middle" class="lab">UCT</text>
    <text x="1117" :y="row + 8" text-anchor="middle" class="mono">uct_mm_ep_am_short</text>

    <line class="ln" x1="130" :x2="T.x - 2" :y1="row" :y2="row" marker-end="url(#ovpt-arw)" />
    <line class="ln fade" :style="off(3)" :x1="T.x + T.w" x2="968" :y1="row" :y2="row" marker-end="url(#ovpt-arw)" />

    <g class="fade" :style="on(2)">
      <rect :x="T.x" :y="LY" width="640" height="156" class="bx add" :class="{ cur: clk === 2 || clk === 4 }" />
      <text :x="T.x + 16" :y="LY + 36" class="lab">libibtrace</text>
      <text :x="T.x + 16" :y="LY + 128" class="mono" :class="{ hot: clk === 2 }">real[AM_SHORT] = uct_mm_ep_am_short</text>
    </g>
    <g class="fade" :style="on(3)">
      <text :x="T.x + 16" :y="LY + 84" class="mono">trace_am_short(...)</text>
      <path class="ln nofill" :d="`M${T.x + T.w} ${row}H820V${LY - 2}`" marker-end="url(#ovpt-arw)" />
    </g>
    <g class="fade" :style="on(4)">
      <path class="ln nofill" :d="`M840 ${LY + 120}H1117V${Y + BH + 2}`" marker-end="url(#ovpt-arw)" />
      <text x="1101" :y="LY + 104" text-anchor="end" class="cap">saved pointer</text>
    </g>
  </svg>
</template>

<style scoped>
.ovpt { display: block; overflow: visible; font-family: "Source Sans 3", "Noto Sans TC", sans-serif; }
.lab { font-size: 24px; font-weight: 600; fill: var(--tb-ink); }
.cap { font-size: 24px; fill: var(--tb-mut); }
.mono { font-size: 24px; font-family: var(--tb-mono); fill: var(--tb-ink); white-space: pre; }
.hot { fill: var(--tb-teal); }
.bx { stroke: #1a1a1a; stroke-width: 2; transition: stroke var(--mo-fade) var(--mo-ease), stroke-width var(--mo-fade) var(--mo-ease); }
.prog { fill: #e7e7e7; }
.add { fill: #adf0c7; }
.lib { fill: #6eea9e; }
.rec { fill: #ffffff; }
.cur { stroke: var(--tb-teal); stroke-width: 4; }
.rule { stroke: #1a1a1a; stroke-width: 1; }
.ln { stroke: #333333; stroke-width: 2; }
.nofill { fill: none; }
.fade { transition: opacity var(--mo-fade) var(--mo-ease), fill var(--mo-fade) var(--mo-ease); }
</style>
