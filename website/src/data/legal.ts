// The privacy policy and terms the site shows (English): Rafeeq's own, from the app's legal.json,
// or the Quran app's, made from them with bVoir as its publisher and both contact addresses.
import content from '../../../android/app/src/main/assets/legal.json';
import { quran } from './brand';

type Doc = { title: string; updated: string; sections: { title: string; body: string }[] };

const emails = 'infoBvoir@gmail.com or support@teamsazen.com';

// Whole sentences first, then the app's name, so every sentence still reads right.
const sentences: [string, string][] = [
  ['Rafeeq is a free, open-source Islamic companion maintained by the Rafeeq team (Sazen). This policy covers the app and rafeeq.teamsazen.com.',
    'Quran: Qibla & Prayer Times (the Quran app) is a free Islamic app published by bVoir and built on Rafeeq, an open-source project by Sazen. This policy covers the app and quran.bvoir.com.'],
  ['These terms cover the official Rafeeq app and website, maintained by the Rafeeq team (Sazen).',
    'These terms cover the Quran: Qibla & Prayer Times app and quran.bvoir.com, published by bVoir and built on Rafeeq, an open-source project by Sazen.'],
  ['claim to represent the Rafeeq team without permission', 'claim to represent bVoir without permission'],
  ['Rafeeq source code is available under the MIT License, including reuse of all or part of the code with the required notices. These service terms do not restrict rights granted by that license. The Rafeeq name, logos, app icons and branded artwork are not licensed as branding for your own published app; use your own identity unless permission is granted. Third-party texts, translations, fonts, audio and other content retain their own rights. Contributions to the official free app are welcome.',
    'The app is built on Rafeeq, whose source code is available under the MIT License; its notices are kept in the app. The Quran app’s name, logos, app icons and artwork belong to bVoir and are not licensed for your own app. Third-party texts, translations, fonts, audio and other content retain their own rights.'],
  ['as Rafeeq develops', 'as the app develops'],
  ['Contact us at support@teamsazen.com', `Contact us at ${emails}`],
  ['Contact support@teamsazen.com', `Contact ${emails}`],
  ['email support@teamsazen.com', `email ${emails}`],
  ['Using Rafeeq', 'Using the Quran app'],
];

function brand(doc: Doc): Doc {
  const fix = (text: string) => {
    for (const [from, to] of sentences) text = text.split(from).join(to);
    return text.replace(/Rafeeq(?!,| is built|, an open-source| whose)/g, 'the Quran app').replace(/(^|[.!?]\s+)the Quran app/g, '$1The Quran app');
  };
  return { ...doc, sections: doc.sections.map((s) => ({ title: fix(s.title), body: fix(s.body) })) };
}

export function legal(kind: 'privacy' | 'terms'): Doc {
  const doc = content[kind].en as Doc;
  return quran ? brand(doc) : doc;
}
