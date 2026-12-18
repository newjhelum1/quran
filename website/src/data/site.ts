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
