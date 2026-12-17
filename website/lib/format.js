// Formatting helpers available in every page.
// Dates and times come from SQL Server as "wall clock" values in the UTC fields of a Date
// (the connection uses useUTC), so they are always read with the getUTC* methods.

const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const DAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const pad = n => String(n).padStart(2, '0');
const isDate = d => d instanceof Date && !isNaN(d);

function money(v) {
  if (v === null || v === undefined || v === '') return '—';
  return 'EGP ' + Number(v).toLocaleString('en-US', { minimumFractionDigits: 2, maximumFractionDigits: 2 });
}

function num(v, digits = 0) {
  if (v === null || v === undefined || v === '') return '—';
  return Number(v).toLocaleString('en-US', { minimumFractionDigits: digits, maximumFractionDigits: digits });
}

// yyyy-mm-dd, for <input type="date">
function isoDate(d) {
  if (!isDate(d)) return '';
  return `${d.getUTCFullYear()}-${pad(d.getUTCMonth() + 1)}-${pad(d.getUTCDate())}`;
}

function date(d) {
  if (!isDate(d)) return '—';
  return `${d.getUTCDate()} ${MONTHS[d.getUTCMonth()]} ${d.getUTCFullYear()}`;
}

function time(d) {
  if (!isDate(d)) return '—';
  return `${pad(d.getUTCHours())}:${pad(d.getUTCMinutes())}`;
}

function dateTime(d) {
  if (!isDate(d)) return '—';
  return `${DAYS[d.getUTCDay()]} ${date(d)}, ${time(d)}`;
}

function minutes(v) {
  if (v === null || v === undefined) return '—';
  const m = Math.round(Number(v));
  if (m < 60) return `${m} min`;
  return `${Math.floor(m / 60)} h ${pad(m % 60)} min`;
}

function stars(v) {
  if (v === null || v === undefined) return '';
  const n = Math.round(Number(v));
  return '★'.repeat(n) + '☆'.repeat(Math.max(0, 5 - n));
}

function rating(v) {
  return v === null || v === undefined ? 'No ratings yet' : Number(v).toFixed(1);
}

// Opening hours: equal opening and closing hours mean open all day.
function hours(open, close) {
  if (!isDate(open) || !isDate(close)) return '—';
  if (time(open) === time(close)) return 'Open 24 hours';
  return `${time(open)} – ${time(close)}`;
}

function today(base = new Date()) {
  return `${base.getFullYear()}-${pad(base.getMonth() + 1)}-${pad(base.getDate())}`;
}

function daysAgo(n) {
  const d = new Date();
  d.setDate(d.getDate() - n);
  return today(d);
}

function esc(s) {
  return String(s === null || s === undefined ? '' : s)
    .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;').replace(/'/g, '&#39;');
}

// A coloured status label, e.g. Pending (amber), Active (green), Suspended (red).
function badge(status, label) {
  if (status === null || status === undefined) return '';
  const cls = 'b-' + String(status).toLowerCase().replace(/[^a-z]+/g, '-');
  return `<span class="badge ${cls}">${esc(label || status)}</span>`;
}

function initials(name) {
  return String(name || '?').split(/\s+/).filter(Boolean).slice(0, 2).map(w => w[0].toUpperCase()).join('');
}

// A stable colour for a name, used for business / product tiles.
function tint(name) {
  // Enamel-sign colours of the "Cairo after dusk" palette (docs/design.md).
  const palette = ['#14213D', '#B0244F', '#1D7468', '#A88232', '#2D5C9E', '#5A2347', '#C27A1A', '#3F4E7A'];
  let h = 0;
  for (const ch of String(name || '')) h = (h * 31 + ch.charCodeAt(0)) >>> 0;
  return palette[h % palette.length];
}

// Width (0–100) of a bar for a value compared with the largest value.
function pct(v, max) {
  if (!max || !v) return 0;
  return Math.max(2, Math.round((Number(v) / Number(max)) * 100));
}

module.exports = { money, num, isoDate, date, time, dateTime, minutes, stars, rating, hours, today, daysAgo, esc, badge, initials, tint, pct };
