<script setup>
// from: what the previous part left us with, one sentence, shown above the question.
// question: the question this part answers, usually the one the previous part left open.
defineProps({ number: [String, Number], chapter: String, question: String, from: String })
</script>

<template>
  <div class="slidev-layout tb-section">
    <div class="tb-chap">{{ chapter }}</div>
    <div class="sec-num">{{ number }}</div>
    <div class="sec-body">
      <div v-if="from" class="sec-from"><span>目前知道</span>{{ from }}</div>
      <div v-if="question" class="sec-q"><span>這一部分回答</span>{{ question }}</div>
      <slot />
    </div>
  </div>
</template>
