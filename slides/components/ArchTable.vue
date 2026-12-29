<script setup>
import { useClicks } from '../utils/clicks.js'

// Archetype E: a condition-and-result table revealed row by row. The header is there from the start;
// each row slides in on its click (at, default: its position, so row 1 on click 1). A row that has not
// come yet is absent, not dimmed. The row that just arrived can get the soft accent background (hot).
// Styles come from the shared table rules (.tb-main table), so it looks like every other table.
//
// Props
//   head   ['程式', '做什麼', ...]
//   rows   [['MG', '...'], ...]: cells may hold inline HTML (code, KaTeX from tex())
//   at     [click per row] (default 1, 2, 3, ...); rows sharing a number arrive together
//   num    column indexes that hold numbers (right-aligned, tabular figures)
//   hot    true: the newest row has the soft accent background until the next click
//   id     key for useClicks when one slide has two tables
//
// Example: <ArchTable :head="['項目', '實測']" :rows="[['包裝', '23 ns'], ['讀計數器', '99 ns']]" :num="[1]" />
const props = defineProps({
  head: { type: Array, required: true },
  rows: { type: Array, required: true },
  at: { type: Array, default: null },
  num: { type: Array, default: () => [] },
  hot: { type: Boolean, default: false },
  id: { type: String, default: '' },
})
const clk = useClicks('ArchTable:' + props.id + ':' + props.head.join('|'))
const when = (i) => (props.at ? props.at[i] : i + 1)
const shown = (i) => clk.value >= when(i)
const isHot = (i) => props.hot && clk.value === when(i)
</script>

<template>
  <table class="arch-table">
    <thead>
      <tr><th v-for="(h, j) in head" :key="j" :class="{ num: num.includes(j) }">{{ h }}</th></tr>
    </thead>
    <tbody>
      <tr v-for="(r, i) in rows" :key="i" class="row" :class="{ in: shown(i), hot: isHot(i) }">
        <td v-for="(c, j) in r" :key="j" :class="{ num: num.includes(j) }" v-html="c" />
      </tr>
    </tbody>
  </table>
</template>

<style scoped>
/* Each cell draws its own lines (separate borders), so a row that has not come yet takes its lines
   with it instead of leaving an empty grid; the table keeps its height, nothing below moves. */
.arch-table { border-collapse: separate !important; border-spacing: 0; border: none !important; }
.arch-table th, .arch-table td { border: none !important; border-right: 1px solid var(--tb-rule) !important;
  border-bottom: 1px solid var(--tb-rule) !important; }
.arch-table th:first-child, .arch-table td:first-child { border-left: 1px solid var(--tb-rule) !important; }
.arch-table th { border-top: 1px solid var(--tb-rule) !important; }
.row { opacity: 0; transform: translateX(-24px);
  transition: opacity var(--mo-fade) var(--mo-ease), transform var(--mo-move) var(--mo-ease); }
.row.in { opacity: 1; transform: none; }
.row td { transition: background-color var(--mo-fade) var(--mo-ease); }
.arch-table .row.hot td { background-color: var(--tb-teal-soft) !important; }
</style>
