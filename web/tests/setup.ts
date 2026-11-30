import '@testing-library/jest-dom';
import { MarqueeConfig } from '@joycostudio/marquee';

// Marquee tidak bisa mengukur lebar di jsdom, jadi matikan warning-nya.
MarqueeConfig.disableWarnings = true;

// Hindari request jaringan saat test UI dirender.
globalThis.fetch = (async () => ({
  ok: true,
  status: 200,
  json: async () => ({ data: [] }),
})) as unknown as typeof fetch;

// jsdom tidak menyediakan API browser yang dipakai komponen Joyco.
if (!window.matchMedia) {
  window.matchMedia = ((query: string) => ({
    matches: false,
    media: query,
    onchange: null,
    addListener: () => {},
    removeListener: () => {},
    addEventListener: () => {},
    removeEventListener: () => {},
    dispatchEvent: () => false,
  })) as unknown as typeof window.matchMedia;
}

if (!globalThis.ResizeObserver) {
  globalThis.ResizeObserver = class {
    observe() {}
    unobserve() {}
    disconnect() {}
  } as unknown as typeof ResizeObserver;
}

if (!Element.prototype.animate) {
  Element.prototype.animate = (() => ({
    cancel() {},
    pause() {},
    play() {},
    reverse() {},
    finish() {},
    playbackRate: 1,
    currentTime: 0,
    effect: { getComputedTiming: () => ({ progress: 0 }) },
  })) as unknown as typeof Element.prototype.animate;
}
