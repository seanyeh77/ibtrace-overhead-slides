import { defineAppSetup } from '@slidev/types'

// Navigation direction for the advise deck's view transitions: <html data-nav-dir="forward|back">.
// Set before the route resolves, so the CSS for ::view-transition-* can pick the direction.
export default defineAppSetup(({ router }) => {
  router.beforeEach((to, from) => {
    const a = Number(from.params.no), b = Number(to.params.no)
    if (Number.isFinite(a) && Number.isFinite(b) && a !== b)
      document.documentElement.dataset.navDir = b > a ? 'forward' : 'back'
  })
})
