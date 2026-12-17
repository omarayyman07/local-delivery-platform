// Builds the browser files into public/ (run: npm run build).
// The built files are committed, so `npm start` works without building.
const fs = require('fs');
const path = require('path');
const esbuild = require('esbuild');

const root = __dirname;
const out = p => path.join(root, 'public', p);
const nm = p => path.join(root, 'node_modules', p);

function copy(from, to) {
  fs.mkdirSync(path.dirname(to), { recursive: true });
  fs.copyFileSync(from, to);
}

(async () => {
  const common = { bundle: true, minify: true, sourcemap: false, target: ['chrome110', 'edge110', 'firefox115', 'safari16'], legalComments: 'linked', logLevel: 'info' };

  // Smooth scrolling, page animations and form helpers — on every page.
  await esbuild.build({ ...common, entryPoints: [path.join(root, 'src/app.js')], outfile: out('js/app.js'), format: 'iife' });

  // The moving dusk gradient (React + three.js) — only on pages that show it.
  await esbuild.build({
    ...common,
    entryPoints: [path.join(root, 'src/gradient.jsx')],
    outfile: out('js/gradient.js'),
    format: 'iife',
    jsx: 'automatic',
    define: { 'process.env.NODE_ENV': '"production"' }
  });

  // Fonts (served locally, no internet needed at demo time).
  copy(nm('@fontsource-variable/bricolage-grotesque/files/bricolage-grotesque-latin-opsz-normal.woff2'), out('fonts/bricolage-grotesque.woff2'));
  copy(nm('@fontsource-variable/figtree/files/figtree-latin-wght-normal.woff2'), out('fonts/figtree.woff2'));
  copy(nm('@fontsource-variable/figtree/files/figtree-latin-wght-italic.woff2'), out('fonts/figtree-italic.woff2'));
  copy(nm('lenis/dist/lenis.css'), out('css/lenis.css'));
  console.log('Built public/js/app.js, public/js/gradient.js, fonts and lenis.css');
})().catch(err => { console.error(err); process.exit(1); });
