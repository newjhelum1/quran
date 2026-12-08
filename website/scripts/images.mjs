// Makes the website's phone images in public/img/phones/ from shots/framed/.
// Run: npm run images
//
// Phones: real captures of the app (1080×2400) in shots/device/, given a clean status bar
// (scripts/cleanbar.py → shots/ready/) and set in a real phone frame (scripts/frame.py →
// shots/framed/, 2048×3072). See shots/README.md. Here each framed phone is cropped to the
// phone and its shadow, and resized. The logo, favicons and social image in public/ are
// made once and kept as they are.
import sharp from 'sharp';
import { mkdirSync, readdirSync, rmSync } from 'node:fs';
import { join } from 'node:path';

const OUT = 'public/img/phones';
const FRAMED = 'shots/framed';
const PHONE = { left: 265, top: 30, width: 1510, height: 3040 }; // the phone inside the 2048×3072 frame

rmSync(OUT, { recursive: true, force: true });
mkdirSync(OUT, { recursive: true });
for (const f of readdirSync(FRAMED).filter((f) => f.endsWith('.png')).sort()) {
  const name = f.replace('.png', '');
  const phone = await sharp(join(FRAMED, f)).extract(PHONE).toBuffer();
  await sharp(phone).resize(720).webp({ quality: 84, alphaQuality: 90, effort: 6 }).toFile(join(OUT, `${name}.webp`));
  await sharp(phone).resize(360).webp({ quality: 82, alphaQuality: 90, effort: 6 }).toFile(join(OUT, `${name}-sm.webp`));
  console.log(name);
}
