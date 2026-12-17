// Start page, login, registration, logout and password change.
const router = require('express').Router();
const { T, proc, one, rows, sql } = require('../db');
const { ah, flash, report, check, rules, keepForm } = require('../lib/http');

const ROLES = {
  admin: { label: 'Admin', login: 'AdminLoginValidation', register: null },
  partner: { label: 'Partner', login: 'PartnerLoginValidation', register: 'Partner_Register' },
  rider: { label: 'Rider', login: 'RiderLoginValidation', register: 'Rider_Register' },
  customer: { label: 'Customer', login: 'CustomerLoginValidation', register: 'Customer_Register' }
};

function roleOr404(req, res, needsRegister) {
  const role = ROLES[req.params.role];
  if (!role || (needsRegister && !role.register)) {
    res.status(404).render('error', { title: 'Page not found', message: 'This page does not exist. Use the start page to log in or register.' });
    return null;
  }
  return role;
}

router.get('/', (req, res) => {
  if (req.session.user) return res.redirect('/' + req.session.user.role);
  res.render('start', { title: 'Welcome' });
});

// ---------------------------------------------------------------- login
router.get('/login/:role', (req, res) => {
  const role = roleOr404(req, res, false);
  if (!role) return;
  if (req.session.user) return res.redirect('/' + req.session.user.role);
  res.render('login', { title: `${role.label} login`, roleKey: req.params.role, role });
});

router.post('/login/:role', ah(async (req, res, next) => {
  const role = roleOr404(req, res, false);
  if (!role) return;
  const back = `/login/${req.params.role}`;
  if (!check(req, [rules.required('username', 'Your username'), rules.required('password', 'Your password')])) return res.redirect(back);

  const params = { u: T.str(req.body.username, 30), p: T.str(req.body.password, 30) };
  const result = await one(`SELECT dbo.${role.login}(@u, @p) AS ok`, params);
  if (!result || !result.ok) {
    flash(req, 'error', 'Wrong username or password. Check them and try again.');
    keepForm(req);
    return res.redirect(back);
  }
  const id = (await one('SELECT dbo.h_GetUserId(@u) AS id', { u: params.u })).id;
  const user = { id, role: req.params.role, username: req.body.username.trim() };

  if (user.role === 'admin') {
    const a = await one('SELECT * FROM dbo.h_AdminProfile(@id)', { id: T.int(id) });
    Object.assign(user, { name: a.admin_name, adminRole: a.role, isSuper: a.role === 'Super Admin', zoneId: a.zone_id, zoneName: a.zone_name });
  } else if (user.role === 'rider') {
    const r = await one('SELECT * FROM dbo.h_RiderProfile(@id)', { id: T.int(id) });
    user.name = r.rider_name;
  } else if (user.role === 'customer') {
    const c = await one('SELECT * FROM dbo.h_CustomerProfile(@id)', { id: T.int(id) });
    user.name = c.customer_name;
  } else {
    user.name = (await one('SELECT dbo.h_UserName(@id) AS name', { id: T.int(id) })).name;
  }

  req.session.regenerate(err => {
    if (err) return next(err);
    req.session.user = user;
    req.session.flash = { type: 'success', text: `Welcome back, ${user.name.split(' ')[0]}!` };
    res.redirect('/' + user.role);
  });
}));

// ---------------------------------------------------------------- registration
router.get('/register/:role', ah(async (req, res) => {
  const role = roleOr404(req, res, true);
  if (!role) return;
  if (req.session.user) return res.redirect('/' + req.session.user.role);
  const zones = req.params.role === 'rider' ? await rows('SELECT * FROM h_ZoneList ORDER BY zone_name') : [];
  res.render('register', { title: `Register as a ${role.label.toLowerCase()}`, roleKey: req.params.role, role, zones });
}));

router.post('/register/:role', ah(async (req, res) => {
  const role = roleOr404(req, res, true);
  if (!role) return;
  const back = `/register/${req.params.role}`;
  const b = req.body;
  const list = [
    rules.required('first_name', 'First name'), rules.required('last_name', 'Last name'),
    rules.required('username', 'Username'), rules.email('email'),
    rules.required('password', 'Password'), rules.match('password', 'password_repeat', 'The two passwords'),
    rules.phone('phone'), rules.date('dob', 'The date of birth', { optional: true, notFuture: true })
  ];
  if (req.params.role === 'rider') {
    list.push(rules.required('vehicle_type', 'Vehicle type'), rules.required('plate_no', 'Plate number'),
      rules.required('license_no', 'License number'), rules.required('zone_id', 'Your zone'));
  }
  if (!check(req, list)) return res.redirect(back);

  const params = {
    first_name: T.str(b.first_name, 30), middle_name: T.str(b.middle_name, 30), last_name: T.str(b.last_name, 30),
    username: T.str(b.username, 30), password: T.str(b.password, 30), email: T.str(b.email, 100),
    phone: T.char(b.phone, 11), dob: T.date(b.dob)
  };
  if (req.params.role === 'rider') {
    Object.assign(params, {
      vehicle_type: T.str(b.vehicle_type, 30), plate_no: T.str(b.plate_no, 15),
      license_no: T.str(b.license_no, 20), zone_id: T.int(b.zone_id)
    });
  }
  const { code } = await proc(role.register, params);
  if (report(req, role.register, code, { name: b.first_name.trim() })) return res.redirect(`/login/${req.params.role}`);
  res.redirect(back);
}));

// ---------------------------------------------------------------- logout
router.post('/logout', (req, res) => {
  req.session.destroy(() => {
    res.clearCookie('connect.sid');
    res.redirect('/');
  });
});

// ---------------------------------------------------------------- change password (every user type)
function signedIn(req, res, next) {
  if (req.session.user) return next();
  req.session.flash = { type: 'info', text: 'Please log in to continue.' };
  res.redirect('/');
}

router.get('/account', signedIn, (req, res) => {
  res.set('Cache-Control', 'no-store');
  res.render('account', { title: 'My account' });
});

router.post('/account/password', signedIn, ah(async (req, res) => {
  if (!check(req, [rules.required('old_password', 'Your current password'), rules.required('new_password', 'The new password'),
    rules.match('new_password', 'new_password_repeat', 'The two new passwords')])) return res.redirect('/account');
  const b = req.body;
  const result = await proc('Change_Password', {
    user_id: T.int(req.session.user.id), old_password: T.str(b.old_password, 30),
    new_password: T.str(b.new_password, 30), new_password_repeat: T.str(b.new_password_repeat, 30)
  }, { success: sql.Bit });
  const code = result.code === 0 && result.output.success ? 0 : (result.code || -1);
  report(req, 'Change_Password', code);
  res.redirect('/account');
}));

module.exports = router;
