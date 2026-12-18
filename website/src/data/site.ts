import { quran } from './brand';

const rafeeq = {
  name: 'Rafeeq',
  fullName: 'Rafeeq',
  tagline: 'Your Muslim Companion',
  byline: 'Qur’an · Prayer · Qibla',
  description:
    'Rafeeq is a free, open-source Islamic app: the Holy Qur’an with translations and recitations, accurate prayer times, Qibla, Hijri calendar, Namaz guide and more, in English and Urdu.',
  url: 'https://rafeeq.teamsazen.com',
  email: 'support@teamsazen.com',
  emails: ['support@teamsazen.com'],
  playId: 'com.satechdev.rafeeqapp',
  playStoreUrl: 'https://play.google.com/store/apps/details?id=com.satechdev.rafeeqapp',
  // Rafeeq on the App Store: iPhone, iPad, the Mac (where it opens the Mac App Store) and the Watch.
  appStoreUrl: 'https://apps.apple.com/app/id6848578331' as string | null,
  githubUrl: 'https://github.com/teamsazen/Rafeeq' as string | null,
  // Which stores the app is live on. A store that is not opens the Coming soon popup instead
  // (Base.astro); set it true the day the app goes live there.
  live: { ios: false, mac: false, android: true },
  privacyUrl: '/privacy',
  termsUrl: '/terms',
  supportUrl: '/support',
  downloadUrl: '/download',
  studioUrl: 'https://teamsazen.com',
  studioName: 'Sazen',
  platforms: 'Android, iOS, iPadOS, macOS, watchOS',
  themeColor: '#FBF8F1',
};

// The Quran app: published by bVoir, built from Rafeeq. Android only for now.
const quranApp: typeof rafeeq = {
  name: 'Quran',
  fullName: 'Quran: Qibla & Prayer Times',
  tagline: 'Qibla & Prayer Times',
  byline: 'Qibla · Prayer Times',
  description:
    'Quran: Qibla & Prayer Times is a free Islamic app by bVoir: the Holy Qur’an with translations and recitations, the 16 Line IndoPak mushaf, accurate prayer times, Qibla, Hijri calendar and Namaz guide, in English and Urdu.',
  url: 'https://quran.bvoir.com',
  email: 'infoBvoir@gmail.com',
  emails: ['infoBvoir@gmail.com', 'support@teamsazen.com'],
  playId: 'com.bvoir.quran.qibla.prayer.times.indopak.hijri.calendar.namaz',
  playStoreUrl: 'https://play.google.com/store/apps/details?id=com.bvoir.quran.qibla.prayer.times.indopak.hijri.calendar.namaz',
  appStoreUrl: null,
  githubUrl: null,
  live: { ios: false, mac: false, android: false },
  privacyUrl: '/privacy',
  termsUrl: '/terms',
  supportUrl: '/support',
  downloadUrl: '/download',
  studioUrl: 'https://www.bvoir.com',
  studioName: 'bVoir',
  platforms: 'Android',
  themeColor: '#F5F7FD',
};

export const site = quran ? quranApp : rafeeq;

export const nav = quran
  ? [
      { href: '/#screens', label: 'Screens' },
      { href: '/#quran', label: 'Qur’an' },
      { href: '/#prayer', label: 'Prayer' },
      { href: '/#features', label: 'Features' },
      { href: '/support', label: 'Support' },
    ]
  : [
      { href: '/#devices', label: 'Devices' },
      { href: '/#inside', label: 'Screens' },
      { href: '/#quran', label: 'Qur’an' },
      { href: '/#prayer', label: 'Prayer' },
      { href: '/#qibla', label: 'Qibla' },
      { href: '/#features', label: 'Features' },
    ];

// The three downloads, the same on every page: iPhone & iPad and the Mac on the App Store,
// Android on Google Play. `soon` is true until the app is live on that store.
export const downloads = [
  { key: 'ios', title: 'iPhone & iPad', store: 'App Store', note: quran ? 'iOS and iPadOS 17 or later' : 'iOS and iPadOS 17 or later, with the Apple Watch app', url: site.appStoreUrl },
  { key: 'mac', title: 'Mac', store: 'Mac App Store', note: 'macOS 14 Sonoma or later', url: site.appStoreUrl },
  { key: 'android', title: 'Android', store: 'Google Play', note: 'Android 7 or later', url: site.playStoreUrl },
].map((d) => {
  const soon = !site.live[d.key as keyof typeof site.live] || !d.url;
  return { ...d, soon, href: soon ? '#coming-soon' : (d.url as string) };
});
