import { defineConfig } from 'vite'

// SINGLE_FILE=<deck>, set by finish_deck.py of the slidev-decks skill: the whole deck in one HTML file that opens
// without a server. An ordinary build changes nothing here. (No slide search in these decks, so no slideIndex().)
export default defineConfig(async () => {
  if (!process.env.SINGLE_FILE) return {}
  const { viteSingleFile } = await import('vite-plugin-singlefile')
  return { plugins: [viteSingleFile({ removeViteModuleLoader: true })], build: { assetsInlineLimit: 1e8 } }
})
