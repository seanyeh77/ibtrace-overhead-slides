<script setup>
import { useSlideContext } from '@slidev/client'

// ibtrace architecture as of 2026-12 (overview deck): ArchDiagram plus the MPI layer.
// libibtrace intercepts MPI (C and Fortran entry points), UCP, UCT and verbs calls.
// Click 0: the call stack and the NIC. Click 1: libibtrace. Click 2: ring and ibmon.
const { $clicks } = useSlideContext()
const on = (k) => ({ opacity: $clicks.value >= k ? 1 : 0 })

const C = { outer: '#aeacac', inner: '#e7e7e7', svc: '#adf0c7', bar: '#6eea9e', ink: '#1a1a1a', line: '#333333' }
const box = (x, y, w, h, fill) => ({ x, y, width: w, height: h, fill, stroke: C.ink, 'stroke-width': 2 })
</script>

<template>
  <svg class="chart arch2" viewBox="0 0 1340 880" width="1340" height="880">
    <defs>
      <marker id="arw2" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="9" markerHeight="9" orient="auto-start-reverse">
        <path d="M0,0 L10,5 L0,10 z" :fill="C.line" />
      </marker>
    </defs>

    <rect v-bind="box(0, 0, 1340, 750, C.outer)" />
    <text x="18" y="34" class="a-lab">Compute node</text>

    <rect v-bind="box(24, 52, 736, 568, C.inner)" />
    <text x="42" y="86" class="a-lab">MPI rank</text>

    <rect v-bind="box(60, 104, 260, 60, C.svc)" />
    <text x="190" y="142" text-anchor="middle" class="a-t">MPI program</text>
    <rect v-bind="box(60, 204, 260, 60, C.svc)" />
    <text x="190" y="242" text-anchor="middle" class="a-t">MPI library</text>
    <rect v-bind="box(60, 304, 260, 60, C.svc)" />
    <text x="190" y="342" text-anchor="middle" class="a-t">UCP</text>
    <rect v-bind="box(60, 404, 260, 60, C.svc)" />
    <text x="190" y="442" text-anchor="middle" class="a-t">UCT</text>
    <rect v-bind="box(140, 524, 180, 60, C.svc)" />
    <text x="230" y="562" text-anchor="middle" class="a-t">verbs</text>

    <line x1="190" y1="164" x2="190" y2="202" :stroke="C.line" stroke-width="2" marker-end="url(#arw2)" />
    <line x1="190" y1="264" x2="190" y2="302" :stroke="C.line" stroke-width="2" marker-end="url(#arw2)" />
    <line x1="190" y1="364" x2="190" y2="402" :stroke="C.line" stroke-width="2" marker-end="url(#arw2)" />
    <line x1="230" y1="464" x2="230" y2="522" :stroke="C.line" stroke-width="2" marker-end="url(#arw2)" />
    <text x="242" y="502" class="a-s">rc_verbs</text>
    <line x1="230" y1="584" x2="230" y2="658" :stroke="C.line" stroke-width="2" marker-end="url(#arw2)" />
    <line x1="90" y1="464" x2="90" y2="658" :stroke="C.line" stroke-width="2" marker-end="url(#arw2)" />
    <text x="100" y="502" class="a-s">rc_mlx5</text>

    <rect v-bind="box(60, 660, 1232, 60, C.bar)" />
    <text x="676" y="698" text-anchor="middle" class="a-t">HCA with port counters</text>

    <line x1="676" y1="722" x2="676" y2="812" :stroke="C.line" stroke-width="2" marker-start="url(#arw2)" marker-end="url(#arw2)" />
    <text x="690" y="776" class="a-s">InfiniBand link</text>
    <rect v-bind="box(556, 814, 240, 60, C.inner)" />
    <text x="676" y="852" text-anchor="middle" class="a-t">Peer node</text>

    <g class="c-bar" :style="on(1)">
      <rect v-bind="box(470, 204, 270, 380, C.svc)" />
      <text x="605" y="384" text-anchor="middle" class="a-t">libibtrace</text>
      <text x="605" y="420" text-anchor="middle" class="a-s">LD_PRELOAD</text>
      <line x1="320" y1="234" x2="470" y2="234" :stroke="C.line" stroke-width="2" />
      <text x="395" y="220" text-anchor="middle" class="a-s">intercept</text>
      <line x1="320" y1="334" x2="470" y2="334" :stroke="C.line" stroke-width="2" />
      <line x1="320" y1="434" x2="470" y2="434" :stroke="C.line" stroke-width="2" />
      <line x1="320" y1="554" x2="470" y2="554" :stroke="C.line" stroke-width="2" />
    </g>

    <g class="c-bar" :style="on(2)">
      <rect v-bind="box(850, 394, 210, 80, C.bar)" />
      <text x="955" y="428" text-anchor="middle" class="a-t">ring</text>
      <text x="955" y="458" text-anchor="middle" class="a-s">shared memory</text>
      <line x1="740" y1="434" x2="848" y2="434" :stroke="C.line" stroke-width="2" marker-end="url(#arw2)" />
      <text x="795" y="418" text-anchor="middle" class="a-s">write</text>

      <rect v-bind="box(1120, 52, 196, 568, C.inner)" />
      <text x="1136" y="86" class="a-lab">Monitor</text>
      <rect v-bind="box(1140, 404, 160, 60, C.svc)" />
      <text x="1220" y="442" text-anchor="middle" class="a-t">ibmon</text>
      <line x1="1060" y1="434" x2="1138" y2="434" :stroke="C.line" stroke-width="2" marker-end="url(#arw2)" />
      <text x="1090" y="418" text-anchor="middle" class="a-s">read</text>
      <line x1="1220" y1="658" x2="1220" y2="466" :stroke="C.line" stroke-width="2" marker-end="url(#arw2)" />
      <text x="1208" y="570" text-anchor="end" class="a-s">sample</text>
    </g>
  </svg>
</template>

<style scoped>
.arch2 .a-t { font-size: 24px; font-family: var(--tb-mono); }
.arch2 .a-s { font-size: 22px; font-family: var(--tb-mono); }
.arch2 .a-lab { font-size: 24px; font-weight: 600; }
.c-bar { transition: opacity var(--mo-fade) var(--mo-ease); }
</style>
