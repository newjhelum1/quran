// After `BRAND=quran astro build`: makes dist/ the Quran app's site. Rafeeq's own files that
// public/ copied in (its icon, favicons, share image and every device's screens) come out, and
// the brand's own (brands/<brand>/website/public) go in at the same paths.
import { cpSync, rmSync, existsSync } from 'node:fs';

const brand = process.argv[2];
const own = `../brands/${brand}/website/public`;
if (!existsSync(own)) throw new Error(`No ${own}`);
for (const path of ['img', 'favicon.svg', 'favicon.ico', 'favicon.png', 'favicon-96.png', 'favicon-192.png', 'apple-touch-icon.png', 'og.png', 'robots.txt', 'sitemap.xml']) {
  rmSync(`dist/${path}`, { recursive: true, force: true });
}
cpSync(own, 'dist', { recursive: true });
console.log(`dist/ is now ${brand}'s site`);
