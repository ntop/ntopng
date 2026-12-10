// Moved pages: keep the old URLs (GUI links, old releases, search engines) alive with a stub that redirects to the new page.
// Map in .vitepress/nav.json "redirects": { "old/path": "new/path[#anchor]", "old/path#old-anchor": "new/path#anchor" },
// paths without .html: an "#old-anchor" key sends that deep link elsewhere. Runs after `vitepress build` (npm postbuild).
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs'
import { dirname, join, relative } from 'node:path'
const { redirects = {} } = JSON.parse(readFileSync('.vitepress/nav.json', 'utf8'))
const pages = {}
for (const [key, to] of Object.entries(redirects)) {
  const [from, anchor] = key.split('#')
  const [page, hash = ''] = to.split('#')
  if (!existsSync(join('dist', `${page}.html`))) throw new Error(`redirect ${key} -> ${to}: target page not built`)
  const file = join('dist', `${from}.html`)
  const url = `${relative(dirname(file), join('dist', page))}.html${hash ? '#' + hash : ''}`
  pages[from] ??= { file, url: null, anchors: {} }
  if (anchor) pages[from].anchors['#' + anchor] = url
  else pages[from].url = url
}
for (const [from, { file, url, anchors }] of Object.entries(pages)) {
  if (!url) throw new Error(`redirect ${from}: only anchor entries, add the page entry`)
  const [base, hash = ''] = url.split('#')
  mkdirSync(dirname(file), { recursive: true })
  // a mapped old anchor wins; otherwise the old anchor is kept, so deep links work when the section kept its id
  const js = `var a=${JSON.stringify(anchors)},h=location.hash;location.replace(a[h]||(${JSON.stringify(base)}+(h||${JSON.stringify(hash ? '#' + hash : '')})))`
  writeFileSync(file, `<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>Moved</title><link rel="canonical" href="${url}"><meta http-equiv="refresh" content="0; url=${url}"><script>${js}</script></head><body><a href="${url}">This page has moved</a></body></html>\n`)
}
console.log(`redirects: ${Object.keys(pages).length} stubs written`)
