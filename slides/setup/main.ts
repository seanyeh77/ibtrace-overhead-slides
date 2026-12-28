import { defineAppSetup } from '@slidev/types'
import { applyAccent, storedAccent } from '../utils/accent'
import '../utils/copy.js'

// Navigation direction for the advise deck's view transitions: <html data-nav-dir="forward|back">.
// Set before the route resolves, so the CSS for ::view-transition-* can pick the direction.
export default defineAppSetup(({ router }) => {
  // the viewer's accent (custom-nav-controls.vue), or the default 青 #027874
  applyAccent(storedAccent(), true)
  router.beforeEach((to, from) => {
    const a = Number(from.params.no), b = Number(to.params.no)
    if (Number.isFinite(a) && Number.isFinite(b) && a !== b)
      document.documentElement.dataset.navDir = b > a ? 'forward' : 'back'
  })
})
