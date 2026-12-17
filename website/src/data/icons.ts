// Inline SVGs shared by the page and its components.
export const playSvg = `<svg viewBox="0 0 24 24" aria-hidden="true"><path class="pl-b" d="M3.2 1.8 13.4 12 3.2 22.2c-.3-.2-.5-.6-.5-1.1V2.9c0-.5.2-.9.5-1.1z"/><path class="pl-g" d="M3.2 1.8c.4-.3 1-.3 1.6 0L16.6 8.6 13.4 12z"/><path class="pl-r" d="M13.4 12l3.2 3.4-11.8 6.8c-.6.3-1.2.3-1.6 0z"/><path class="pl-y" d="M16.6 8.6l3.7 2.1c1 .6 1 2 0 2.6l-3.7 2.1-3.2-3.4z"/></svg>`;
// The App Store's own icon: a white A of three strokes on its blue rounded square.
export const appStoreSvg = `<svg viewBox="0 0 24 24" aria-hidden="true"><defs><linearGradient id="as-blue" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1BC3FB"/><stop offset="1" stop-color="#1D6FF2"/></linearGradient></defs><rect width="24" height="24" rx="5.4" fill="url(#as-blue)"/><g fill="none" stroke="#fff" stroke-width="1.75" stroke-linecap="round"><path d="M12.9 5.6 7.3 15.3M11.1 5.6l6.9 12M5.4 15.3h8.4M15.9 15.3h2.7M6.4 17.1l-.7 1.2"/></g></svg>`;
// The arrow on every download button.
export const downSvg = `<svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 4v11m0 0-4.5-4.5M12 15l4.5-4.5M5 20h14"/></svg>`;
export const githubSvg = `<svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="M12 .5a11.5 11.5 0 0 0-3.6 22.4c.6.1.8-.3.8-.6v-2c-3.2.7-3.9-1.5-3.9-1.5-.5-1.3-1.3-1.7-1.3-1.7-1-.7.1-.7.1-.7 1.2.1 1.8 1.2 1.8 1.2 1 1.8 2.8 1.3 3.5 1 .1-.8.4-1.3.7-1.6-2.6-.3-5.3-1.3-5.3-5.7 0-1.3.5-2.3 1.2-3.1-.1-.3-.5-1.5.1-3.1 0 0 1-.3 3.2 1.2a11 11 0 0 1 5.8 0c2.2-1.5 3.2-1.2 3.2-1.2.6 1.6.2 2.8.1 3.1.8.8 1.2 1.9 1.2 3.1 0 4.4-2.7 5.4-5.3 5.7.4.4.8 1.1.8 2.2v3.3c0 .3.2.7.8.6A11.5 11.5 0 0 0 12 .5z"/></svg>`;

// Eight-point star: two squares 45° apart, like the app's star pattern.
const starPath = (c: number, outer: number) => {
  const inner = outer * 0.765;
  const pts = Array.from({ length: 16 }, (_, i) => {
    const a = (i * Math.PI) / 8 - Math.PI / 2, r = i % 2 ? inner : outer;
    return `${(c + r * Math.cos(a)).toFixed(1)} ${(c + r * Math.sin(a)).toFixed(1)}`;
  });
  return `<path d="M${pts.join('L')}Z"/>`;
};
export const star = starPath(26, 24);

// Line icons for the feature list (24×24, drawn with currentColor).
const line = (d: string) => `<svg viewBox="0 0 24 24" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${d}</svg>`;
export const icons = {
  home: line('<path d="M3 11.5 12 4l9 7.5"/><path d="M5.5 9.5V20h13V9.5"/><path d="M10 20v-5h4v5"/>'),
  namaz: line('<path d="M4 20h16"/><path d="M6 20v-6a6 6 0 0 1 12 0v6"/><path d="M12 4v4"/>'),
  hijri: line('<rect x="3.5" y="5" width="17" height="15" rx="3"/><path d="M3.5 10h17M8 3v4M16 3v4"/><path d="M14.5 13.2a2.6 2.6 0 1 0 0 4.6 3.2 3.2 0 0 1 0-4.6z"/>'),
  names: line('<path d="M12 3.5 14.2 8l4.9.7-3.5 3.4.8 4.9L12 14.7 7.6 17l.8-4.9L4.9 8.7 9.8 8z"/>'),
  language: line('<path d="M4 6h9M8.5 4v2M6 6c.5 3 2.5 5.5 5 6.5M11 6c-.5 3-2.5 6-6 7.5"/><path d="M13 20l4-9 4 9M14.5 17h5"/>'),
  ayah: line('<rect x="3.5" y="4.5" width="17" height="15" rx="3"/><circle cx="9" cy="10" r="1.6"/><path d="M20.5 15.5 15 10l-8.5 9.5"/>'),
  mushaf: line('<path d="M12 6.5C10 5 7 4.5 4 5v13.5c3-.5 6 0 8 1.5 2-1.5 5-2 8-1.5V5c-3-.5-6 0-8 1.5z"/><path d="M12 6.5V20"/>'),
  search: line('<circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/>'),
  bell: line('<path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z"/><path d="M10 20.5a2 2 0 0 0 4 0"/>'),
  mail: line('<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M3 7l9 6 9-6"/>'),
  code: line('<path d="M8 8l-4 4 4 4M16 8l4 4-4 4M13.5 5l-3 14"/>'),
  watch: line('<rect x="6.5" y="6" width="11" height="12" rx="3"/><path d="M9 6l.6-3h4.8l.6 3M9 18l.6 3h4.8l.6-3M12 9.5V12l1.6 1"/>'),
  devices: line('<rect x="2.5" y="4.5" width="14" height="10" rx="1.5"/><path d="M6 18h7"/><rect x="15.5" y="9" width="6" height="11" rx="1.5"/>'),
  compass: line('<circle cx="12" cy="12" r="8.5"/><path d="M15.5 8.5l-2 5-5 2 2-5z"/>'),
  play: line('<circle cx="12" cy="12" r="8.5"/><path d="M10 8.5v7l6-3.5z"/>'),
  bookmark: line('<path d="M7 4h10v16l-5-3.5L7 20z"/>'),
  clock: line('<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>'),
  moon: line('<path d="M19 14.5A7.5 7.5 0 0 1 9.5 5a7.5 7.5 0 1 0 9.5 9.5z"/>'),
  offline: line('<path d="M12 20a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3zM8.5 14.5a5 5 0 0 1 7 0M5.5 11.5a9 9 0 0 1 13 0"/>'),
  theme: line('<circle cx="12" cy="12" r="8"/><path d="M12 4a8 8 0 0 0 0 16z" fill="currentColor"/>'),
};
export const chevron = (dir: 'left' | 'right') => line(dir === 'left' ? '<path d="M15 5l-7 7 7 7"/>' : '<path d="M9 5l7 7-7 7"/>');
