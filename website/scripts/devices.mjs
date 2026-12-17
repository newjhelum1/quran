// Makes the website's Mac, iPad and Watch images in public/img/{mac,ipad,watch}/ from the App
// Store captures (../store/appstore-listing/assets). Run: node scripts/devices.mjs
import sharp from 'sharp';
import { mkdirSync } from 'node:fs';

const SRC = '../store/appstore-listing/assets';
const sets = {
  mac: { names: ['home', 'quran', 'reader', 'prayer', 'hijri', 'asma', 'namaz', 'sixteen'], big: 1600, small: 900 },
  ipad: { names: ['home', 'hijri', 'sixteen', 'reader'], big: 1300, small: 700 },
  watch: { names: ['today', 'qibla'], big: 416, small: 240 },
};
for (const [device, { names, big, small }] of Object.entries(sets)) {
  mkdirSync(`public/img/${device}`, { recursive: true });
  for (const name of names) {
    const src = `${SRC}/${device}/${name}.png`;
    await sharp(src).resize(big).webp({ quality: 84, effort: 6 }).toFile(`public/img/${device}/${name}.webp`);
    await sharp(src).resize(small).webp({ quality: 80, effort: 6 }).toFile(`public/img/${device}/${name}-sm.webp`);
    console.log(device, name);
  }
}
