// Small helpers shared by all routes.
const { explain } = require('./messages');

// Lets async route handlers pass their errors to Express.
const ah = fn => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

function flash(req, type, text) {
  req.session.flash = { type, text };
}

// Shows the result of a procedure call as a message on the next page.
// Returns true when the call succeeded.
function report(req, action, code, values = {}) {
  const { ok, text } = explain(action, code, values);
  flash(req, ok ? 'success' : 'error', text);
  if (!ok) keepForm(req);
  return ok;
}

// Keeps what the user typed (never passwords or card numbers) so a form can be filled again after an error.
function keepForm(req) {
  const values = {};
  for (const [k, v] of Object.entries(req.body || {})) if (!/password|card_no/i.test(k)) values[k] = v;
  req.session.form = values;
}

// Checks done before calling the database. Returns the list of problems (empty = fine).
function check(req, rules) {
  const errors = [];
  for (const rule of rules) {
    const msg = rule(req.body || {});
    if (msg) errors.push(msg);
  }
  if (errors.length) {
    flash(req, 'error', errors.join(' '));
    keepForm(req);
  }
  return errors.length === 0;
}

const filled = v => v !== undefined && v !== null && String(v).trim() !== '';
const rules = {
  required: (field, label) => b => (filled(b[field]) ? null : `${label} is required.`),
  phone: (field, label = 'The phone number', optional = false) => b =>
    (!filled(b[field]) && optional) || /^\d{11}$/.test(String(b[field] || '').trim()) ? null : `${label} must be exactly 11 digits.`,
  card: field => b => (/^\d{16}$/.test(String(b[field] || '').replace(/\s/g, '')) ? null : 'The card number must be exactly 16 digits.'),
  email: field => b => (/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(String(b[field] || '').trim()) ? null : 'Enter a valid email address, like name@mail.com.'),
  number: (field, label, { min, max, integer, optional } = {}) => b => {
    if (!filled(b[field])) return optional ? null : `${label} is required.`;
    const n = Number(b[field]);
    if (!Number.isFinite(n)) return `${label} must be a number.`;
    if (integer && !Number.isInteger(n)) return `${label} must be a whole number.`;
    if (min !== undefined && n < min) return `${label} must be at least ${min}.`;
    if (max !== undefined && n > max) return `${label} must be at most ${max}.`;
    return null;
  },
  date: (field, label, { optional, notFuture, notPast } = {}) => b => {
    if (!filled(b[field])) return optional ? null : `${label} is required.`;
    if (!/^\d{4}-\d{2}-\d{2}$/.test(b[field]) || isNaN(new Date(b[field]))) return `${label} is not a valid date.`;
    const today = new Date().toISOString().slice(0, 10);
    if (notFuture && b[field] > today) return `${label} cannot be in the future.`;
    if (notPast && b[field] < today) return `${label} cannot be in the past.`;
    return null;
  },
  time: (field, label) => b => (/^\d{2}:\d{2}(:\d{2})?$/.test(String(b[field] || '')) ? null : `${label} must be a time like 09:30.`),
  range: (from, to) => b => (filled(b[from]) && filled(b[to]) && b[from] > b[to] ? 'The start date must be on or before the end date.' : null),
  match: (a, b2, label) => b => (b[a] === b[b2] ? null : `${label} do not match.`),
  oneOf: (field, label, values) => b => (values.includes(b[field]) ? null : `Choose ${label}.`)
};

module.exports = { ah, flash, report, keepForm, check, rules, filled };
