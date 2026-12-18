// Which app this build is for: Rafeeq (rafeeq.teamsazen.com, `npm run build`) or the Quran app
// by bVoir (quran.bvoir.com, `npm run build:quran`, which sets BRAND=quran). The Quran app's own
// files (icon, favicons, screens) are in brands/quran/website/public and go over public/.
export const quran = process.env.BRAND === 'quran';
