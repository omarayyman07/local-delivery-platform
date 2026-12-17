// Team 59 — Local Business Delivery and Fulfillment Management System (Milestone 3 website)
// Start with:  npm start   then open http://localhost:3000
const path = require('path');
const express = require('express');
const session = require('express-session');
const config = require('./config');
const db = require('./db');
const fmt = require('./lib/format');
const nav = require('./lib/nav');
const { requireRole } = require('./lib/auth');

// Changes whenever the browser files are rebuilt, so browsers never use an old cached copy.
const fs = require('fs');
const assetVersion = () => ['js/app.js', 'js/gradient.js', 'css/style.css']
  .map(f => { try { return fs.statSync(path.join(__dirname, 'public', f)).mtimeMs; } catch (e) { return 0; } })
  .reduce((a, b) => Math.max(a, b), 0).toString(36);

const app = express();
app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));
app.disable('x-powered-by');

app.use(express.urlencoded({ extended: false }));
app.use(express.static(path.join(__dirname, 'public')));
app.use(session({
  secret: config.sessionSecret,
  resave: false,
  saveUninitialized: false,
  cookie: { httpOnly: true, sameSite: 'lax' }
}));

// Values every page can use.
app.use((req, res, next) => {
  res.locals.user = req.session.user || null;
  res.locals.flash = req.session.flash || null;
  const form = req.session.form || {};
  res.locals.old = (name, fallback = '') => (form[name] !== undefined ? form[name] : fallback);
  delete req.session.flash;
  delete req.session.form;
  res.locals.fmt = fmt;
  res.locals.path = req.path;
  res.locals.v = assetVersion();
  res.locals.icon = nav.icon;
  res.locals.menu = nav.menu(res.locals.user);
  res.locals.activeHref = nav.activeHref(res.locals.menu, req.baseUrl + req.path);
  next();
});

app.use('/', require('./routes/public'));
app.use('/admin', requireRole('admin'), require('./routes/admin'));
app.use('/partner', requireRole('partner'), require('./routes/partner'));
app.use('/rider', requireRole('rider'), require('./routes/rider'));
app.use('/customer', requireRole('customer'), require('./routes/customer'));

app.use((req, res) => {
  res.status(404).render('error', { title: 'Page not found', message: 'This page does not exist. Use the menu to get back on track.' });
});

// Unexpected errors: the user sees a plain explanation, the details go to the console only.
app.use((err, req, res, next) => { // eslint-disable-line no-unused-vars
  console.error(new Date().toISOString(), req.method, req.originalUrl, '\n', err);
  const dbDown = /connect|login|network|instance|ODBC/i.test(String(err && err.message));
  res.status(500).render('error', {
    title: dbDown ? 'Cannot reach the database' : 'Something went wrong',
    message: dbDown
      ? 'The website cannot reach the database right now. Make sure SQL Server is running and the database exists, then try again.'
      : 'We could not complete this request. Go back and try again; if it keeps happening, refresh the page.'
  });
});

app.listen(config.port, () => {
  console.log(`Team 59 website running at http://localhost:${config.port}`);
  db.getPool().catch(err => console.error('Database connection failed:', err.message));
});
