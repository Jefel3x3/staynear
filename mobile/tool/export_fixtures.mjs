/**
 * Copies the website's demo data into the app, so both show the same listings,
 * people and chats.
 *
 * Run from the repository root after changing anything in src/services/mock/fixtures
 * or src/constants/locations.ts:
 *
 *   node mobile/tool/export_fixtures.mjs
 *
 * It loads the TypeScript fixtures through Vite (which resolves the `@/` imports),
 * writes mobile/assets/demo/*.json and copies the listing photos. Dates are written as
 * they were at export time, together with `exportedAt`; the app shifts them on load so
 * "2 h ago" stays true whenever it is opened.
 */
import fs from 'node:fs'
import path from 'node:path'
import { fileURLToPath } from 'node:url'
import { createServer } from 'vite'

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..')
const out = path.join(root, 'mobile', 'assets', 'demo')

const server = await createServer({
  root,
  configFile: path.join(root, 'vite.config.ts'),
  logLevel: 'error',
  server: { middlewareMode: true, hmr: false, ws: false },
  appType: 'custom',
})

try {
  const activity = await server.ssrLoadModule('/src/services/mock/fixtures/activity.ts')
  const { propertyFixtures } = await server.ssrLoadModule('/src/services/mock/fixtures/properties.ts')
  const { userFixtures } = await server.ssrLoadModule('/src/services/mock/fixtures/users.ts')
  const { DEMO_IDS, DEMO_PASSWORD } = await server.ssrLoadModule('/src/services/mock/demoAccounts.ts')
  const locations = await server.ssrLoadModule('/src/constants/locations.ts')

  // Photos live under /images/properties on the website and under assets/ in the app.
  const assetPath = (url) => (typeof url === 'string' && url.startsWith('/images/') ? `assets${url}` : url)
  const properties = propertyFixtures.map((p) => ({
    ...p,
    photos: p.photos.map((ph) => ({ ...ph, url: assetPath(ph.url), thumbUrl: assetPath(ph.thumbUrl) })),
  }))
  const notifications = activity.notificationFixtures.map((n) => ({
    ...n,
    actor: n.actor && { ...n.actor, avatarUrl: assetPath(n.actor.avatarUrl) },
    place: n.place && { ...n.place, photoUrl: assetPath(n.place.photoUrl) },
  }))

  const fixtures = {
    exportedAt: new Date().toISOString(),
    demo: { ids: DEMO_IDS, password: DEMO_PASSWORD },
    users: userFixtures,
    properties,
    conversations: activity.conversationFixtures,
    messages: activity.messageFixtures,
    inquiries: activity.inquiryFixtures,
    notifications,
    reports: activity.reportFixtures,
    reviews: activity.reviewFixtures,
    verifications: activity.verificationFixtures,
    favorites: activity.favoriteFixtures,
    recentlyViewed: activity.recentlyViewedFixtures,
  }
  const places = {
    country: locations.COUNTRY,
    cities: locations.CITIES,
    landmarks: locations.LANDMARKS,
    radiusOptions: locations.RADIUS_OPTIONS,
  }

  fs.mkdirSync(out, { recursive: true })
  fs.writeFileSync(path.join(out, 'fixtures.json'), JSON.stringify(fixtures, null, 1) + '\n')
  fs.writeFileSync(path.join(out, 'places.json'), JSON.stringify(places, null, 1) + '\n')

  const photosFrom = path.join(root, 'public', 'images', 'properties')
  const photosTo = path.join(root, 'mobile', 'assets', 'images', 'properties')
  fs.mkdirSync(photosTo, { recursive: true })
  let copied = 0
  for (const name of fs.readdirSync(photosFrom)) {
    fs.copyFileSync(path.join(photosFrom, name), path.join(photosTo, name))
    copied++
  }

  console.log(
    `Wrote ${properties.length} listings, ${userFixtures.length} people, ${fixtures.conversations.length} chats, ` +
      `${fixtures.messages.length} messages, ${fixtures.inquiries.length} inquiries, ${notifications.length} notifications; ` +
      `${places.cities.length} cities, ${places.landmarks.length} landmarks; copied ${copied} photo files.`,
  )
} finally {
  await server.close()
}
