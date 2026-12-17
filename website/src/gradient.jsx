// The living night-sky gradient (ShaderGradient by ruucm, MIT).
// Any element with data-gradient="hero" | "auth" | "band" | "ambient" gets a WebGL gradient behind its
// content. Without WebGL, or before it loads, the element keeps its CSS gradient, so nothing breaks.
import { createRoot } from 'react-dom/client';
import { ShaderGradientCanvas, ShaderGradient } from '@shadergradient/react';

// Cairo by night: deep indigo, a violet-rose glow and warm amber street light. No grain.
const NIGHT = { color1: '#20245A', color2: '#8E3E8C', color3: '#F0A04B' };
const BASE = {
  type: 'plane', uAmplitude: 1, uFrequency: 5.5, positionX: -1.4, positionY: 0, positionZ: 0,
  rotationX: 0, rotationY: 10, cAzimuthAngle: 180, cPolarAngle: 90, cDistance: 3.6, cameraZoom: 1,
  reflection: 0.1, lightType: '3d', grain: 'off'
};

const PRESETS = {
  // Start page: the widest, most alive sky.
  hero: { ...BASE, ...NIGHT, uSpeed: 0.14, uStrength: 2.6, uDensity: 1.1, rotationZ: 50, brightness: 1.1, pixelDensity: 1 },
  // Login and registration.
  auth: { ...BASE, ...NIGHT, uSpeed: 0.12, uStrength: 2.6, uDensity: 1.1, rotationZ: 130, brightness: 1.1, pixelDensity: 1 },
  // The greeting band of each home page.
  band: { ...BASE, ...NIGHT, uSpeed: 0.1, uStrength: 2.4, uDensity: 1.2, rotationZ: 70, brightness: 1.1, pixelDensity: 1 },
  // Behind every signed-in page: darker and slower, so text stays easy to read.
  ambient: { ...BASE, color1: '#141842', color2: '#45286F', color3: '#7E3A5E', uSpeed: 0.05, uStrength: 1.8, uDensity: 0.9, rotationZ: 30, brightness: 0.9, pixelDensity: 0.6 }
};

function webglWorks() {
  try {
    const c = document.createElement('canvas');
    return !!(window.WebGLRenderingContext && (c.getContext('webgl2') || c.getContext('webgl')));
  } catch (e) {
    return false;
  }
}

function mount(el) {
  const { pixelDensity, ...preset } = PRESETS[el.dataset.gradient] || PRESETS.band;
  const still = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
  const layer = document.createElement('div');
  layer.className = 'gradient-layer';
  layer.setAttribute('aria-hidden', 'true');
  el.prepend(layer);
  createRoot(layer).render(
    <ShaderGradientCanvas style={{ position: 'absolute', inset: 0 }} pixelDensity={pixelDensity} fov={45} lazyLoad={false}>
      <ShaderGradient control="props" animate={still ? 'off' : 'on'} {...preset} />
    </ShaderGradientCanvas>
  );
  requestAnimationFrame(() => setTimeout(() => layer.classList.add('is-ready'), 350));
}

if (webglWorks()) document.querySelectorAll('[data-gradient]').forEach(mount);
