'use strict';

/** Deteksi platform & nama perangkat dari User-Agent. */
function detectPlatform(userAgent = '') {
  if (/android/i.test(userAgent)) return 'android';
  if (/iphone|ipad|ipod/i.test(userAgent)) return 'ios';
  if (/windows|macintosh|linux|x11/i.test(userAgent)) return 'web';
  if (/smartabsen/i.test(userAgent)) return 'mobile';
  return 'unknown';
}

function parseDeviceName(userAgent = '') {
  if (!userAgent) return 'Perangkat tidak dikenal';

  if (/android/i.test(userAgent)) {
    const model = /;\s*([^;)]+?)\s+Build/i.exec(userAgent) || /;\s*([^;)]+?)\)/.exec(userAgent);
    const version = /Android\s([\d.]+)/i.exec(userAgent);
    const name = model ? model[1].trim() : 'Android';
    return version ? `${name} • Android ${version[1]}` : name;
  }

  if (/iphone|ipad|ipod/i.test(userAgent)) {
    const version = /OS\s([\d_]+)/i.exec(userAgent);
    const device = /ipad/i.test(userAgent) ? 'iPad' : 'iPhone';
    return version ? `${device} • iOS ${version[1].replace(/_/g, '.')}` : device;
  }

  const smartAbsen = /SmartAbsen\/([\d.]+)/i.exec(userAgent);
  if (smartAbsen) return `SmartAbsen Mobile v${smartAbsen[1]}`;

  const browser = /Edg\/|Chrome\/|Firefox\/|Safari\//.exec(userAgent);
  if (browser) {
    const name = { 'Edg/': 'Edge', 'Chrome/': 'Chrome', 'Firefox/': 'Firefox', 'Safari/': 'Safari' }[
      browser[0]
    ];
    return `${name} • ${detectPlatform(userAgent)}`;
  }

  return 'Perangkat tidak dikenal';
}

module.exports = { detectPlatform, parseDeviceName };
