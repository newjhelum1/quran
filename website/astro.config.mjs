import { defineConfig } from 'astro/config';

// `site` feeds canonical URLs and social preview links: Rafeeq's, or the Quran app's with
// BRAND=quran (npm run build:quran, src/data/brand.ts).
export default defineConfig({
  site: process.env.BRAND === 'quran' ? 'https://quran.bvoir.com' : 'https://rafeeq.teamsazen.com',
  output: 'static',
  trailingSlash: 'never',
  build: { format: 'file' },
  prefetch: { prefetchAll: true, defaultStrategy: 'viewport' },
  image: {
    responsiveStyles: true,
  },
});
