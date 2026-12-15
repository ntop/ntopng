import DefaultTheme from 'vitepress/theme'
import { h, onMounted, watch, nextTick } from 'vue'
import { useRoute } from 'vitepress'
import mediumZoom from 'medium-zoom'
import './style.css'

const SHOP_URL = 'https://shop.ntop.org/'
const SHOP_LABEL = 'Get a License'
const CART_ICON = '<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="9" cy="21" r="1"/><circle cx="20" cy="21" r="1"/><path d="M1 1h4l2.7 13.4a2 2 0 0 0 2 1.6h9.7a2 2 0 0 0 2-1.6L23 6H6"/></svg>'

// Umami events for the funnel steps that leave the docs (the Umami script itself is loaded in config.mts)
const KEY_STEPS: [RegExp, string][] = [
  [/^\/pricing\//, 'pricing-click'],
  [/^\/trial\//, 'trial-click'],
  [/^\/support\/need-help\/contacts\//, 'contact-click'],
  [/^\/(support\/documentation\/software-installation|ntopng-for-windows)\//, 'install-click'],
]
const track = (name: string, data: Record<string, string>) => {
  try { (window as unknown as { umami?: { track: (n: string, d?: object) => void } }).umami?.track(name, data) } catch { /* analytics must never break the docs */ }
}
const trackClicks = () => document.addEventListener('click', (e) => {
  const el = (e.target as Element).closest<HTMLElement>('a[href], button.copy')
  if (!el) return
  const page = location.pathname
  if (el.matches('button.copy')) return track('copy-code', { where: 'docs', page })
  const a = el as HTMLAnchorElement
  const u = new URL(a.href, location.href)
  const label = (a.getAttribute('aria-label') || a.textContent || '').trim().replace(/\s+/g, ' ').slice(0, 60)
  const where = a.closest('.VPNav') ? 'docs-nav' : a.closest('.custom-block') ? 'docs-offer' : 'docs'
  if (u.host === 'shop.ntop.org') return track('shop-click', { label, where, page })
  const key = u.host === 'www.ntop.org' && KEY_STEPS.find(([re]) => re.test(u.pathname))
  if (key) track(key[1], { label, where, page })
})

export default {
  extends: DefaultTheme,
  // always visible in the navbar, also on phones (the other links collapse in the menu)
  Layout: () => h(DefaultTheme.Layout, null, {
    'nav-bar-content-after': () => h('a', { class: 'shop-cta', href: SHOP_URL, target: '_blank', rel: 'noopener', title: SHOP_LABEL, 'aria-label': SHOP_LABEL }, [
      h('span', { class: 'shop-cta-icon', innerHTML: CART_ICON }),
      h('span', { class: 'shop-cta-text' }, SHOP_LABEL),
    ]),
  }),
  setup() {
    const route = useRoute()
    const init = () => mediumZoom('.vp-doc figure img, .vp-doc p > img', { background: 'rgba(0,0,0,.85)' })
    onMounted(init)
    onMounted(trackClicks)
    watch(() => route.path, () => nextTick(init))
  },
}
