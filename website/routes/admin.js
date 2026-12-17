// Admin component (Milestone 3, sections 3.2 and 3.3).
const router = require('express').Router();
const { T, proc, rows, one } = require('../db');
const { ah, flash, report, check, rules } = require('../lib/http');
const { requireSuperAdmin } = require('../lib/auth');
const fmt = require('../lib/format');

const me = req => req.session.user;
const yearStart = () => `${new Date().getFullYear()}-01-01`;

// A date range from the query string, with sensible defaults (start of the year .. today).
function range(req) {
  const ok = s => /^\d{4}-\d{2}-\d{2}$/.test(s || '');
  let from = ok(req.query.from) ? req.query.from : yearStart();
  let to = ok(req.query.to) ? req.query.to : fmt.today();
  let note = null;
  if (from > to) { [from, to] = [to, from]; note = 'The start date was after the end date, so the two were swapped.'; }
  return { from, to, note };
}

// ======================================================================== 3.3 a — home & dashboard
router.get('/', ah(async (req, res) => {
  const [profile, health, mismatches, pending, suspended, blacklisted] = await Promise.all([
    one('SELECT * FROM dbo.h_AdminProfile(@id)', { id: T.int(me(req).id) }),
    one('SELECT * FROM dbo.Platform_Health_Snapshot()'),
    rows('SELECT * FROM dbo.Reconcile_Order_Totals() ORDER BY order_id'),
    rows('SELECT * FROM PendingBusinessApprovals'),
    rows('SELECT * FROM h_SuspendedBusinesses'),
    rows('SELECT * FROM h_BlacklistedCustomers')
  ]);
  res.render('admin/home', { title: 'Dashboard', profile, health, mismatches, pending, suspended, blacklisted });
}));

// ======================================================================== 3.2 b — approvals
router.get('/approvals', ah(async (req, res) => {
  const pending = await rows('SELECT * FROM PendingBusinessApprovals ORDER BY business_id');
  res.render('admin/approvals', { title: 'Business approvals', pending });
}));

router.post('/approvals/:id/:decision(approve|reject)', ah(async (req, res) => {
  const biz = await one('SELECT business_name FROM PendingBusinessApprovals WHERE business_id = @id', { id: T.int(req.params.id) });
  const action = req.params.decision === 'approve' ? 'Approve_Business' : 'Reject_Business';
  const { code } = await proc(action, { business_id: T.int(req.params.id), admin_id: T.int(me(req).id) });
  report(req, action, code, { name: biz ? biz.business_name : 'The business' });
  res.redirect('/admin/approvals');
}));

// ======================================================================== 3.2 c — businesses
router.get('/businesses', ah(async (req, res) => {
  const status = ['Pending', 'Active', 'Suspended', 'Rejected'].includes(req.query.status) ? req.query.status : '';
  const type = ['Restaurant', 'Pharmacy'].includes(req.query.type) ? req.query.type : '';
  const [list, suspended, all] = await Promise.all([
    rows(`SELECT * FROM allBusinessProfiles
          WHERE (@status IS NULL OR status = @status) AND (@type IS NULL OR business_type = @type)
          ORDER BY business_name`, { status: T.str(status, 20), type: T.str(type, 20) }),
    rows('SELECT * FROM h_SuspendedBusinesses'),
    rows('SELECT status, business_type FROM allBusinessProfiles')
  ]);
  const reasons = Object.fromEntries(suspended.map(s => [s.business_id, s.suspension_reason]));
  const counts = { '': all.length };
  for (const b of all) counts[b.status] = (counts[b.status] || 0) + 1;
  res.render('admin/businesses', { title: 'Businesses', list, reasons, status, type, counts });
}));

router.post('/businesses/:id/suspend', ah(async (req, res) => {
  const back = req.get('Referer') || '/admin/businesses';
  if (!check(req, [rules.required('reason', 'The reason for the suspension')])) return res.redirect(back);
  const biz = await one('SELECT business_name FROM allBusinessProfiles WHERE business_id = @id', { id: T.int(req.params.id) });
  const { code } = await proc('Suspend_Business', { business_id: T.int(req.params.id), admin_id: T.int(me(req).id), reason: T.str(req.body.reason, 255) });
  report(req, 'Suspend_Business', code, { name: biz ? biz.business_name : 'The business' });
  res.redirect(back);
}));

router.post('/businesses/:id/reinstate', requireSuperAdmin, ah(async (req, res) => {
  const biz = await one('SELECT business_name FROM allBusinessProfiles WHERE business_id = @id', { id: T.int(req.params.id) });
  const { code } = await proc('Reinstate_Business', { business_id: T.int(req.params.id), super_admin_id: T.int(me(req).id) });
  report(req, 'Reinstate_Business', code, { name: biz ? biz.business_name : 'The business' });
  res.redirect(req.get('Referer') || '/admin/businesses');
}));

// ======================================================================== 3.2 d — admins (Super Admin only)
router.get('/admins', requireSuperAdmin, ah(async (req, res) => {
  const [admins, zones] = await Promise.all([
    rows('SELECT * FROM h_AdminList ORDER BY role DESC, admin_name'),
    rows('SELECT * FROM h_ZoneList ORDER BY zone_name')
  ]);
  res.render('admin/admins', { title: 'Admins', admins, zones });
}));

router.post('/admins', requireSuperAdmin, ah(async (req, res) => {
  const b = req.body;
  const list = [
    rules.required('first_name', 'First name'), rules.required('last_name', 'Last name'), rules.required('username', 'Username'),
    rules.email('email'), rules.required('password', 'Password'), rules.phone('phone'),
    rules.date('dob', 'The date of birth', { optional: true, notFuture: true }),
    rules.oneOf('role', 'a role', ['Super Admin', 'Zone Admin'])
  ];
  if (b.role === 'Zone Admin') list.push(rules.required('zone_id', 'The zone of a Zone Admin'));
  if (!check(req, list)) return res.redirect('/admin/admins');
  const zone = b.role === 'Zone Admin' ? await one('SELECT zone_name FROM h_ZoneList WHERE zone_id = @z', { z: T.int(b.zone_id) }) : null;
  const { code } = await proc('Create_Admin', {
    first_name: T.str(b.first_name, 30), middle_name: T.str(b.middle_name, 30), last_name: T.str(b.last_name, 30),
    username: T.str(b.username, 30), password: T.str(b.password, 30), email: T.str(b.email, 100),
    phone: T.char(b.phone, 11), dob: T.date(b.dob), role: T.str(b.role, 20),
    zone_id: T.int(b.role === 'Zone Admin' ? b.zone_id : null), super_admin_id: T.int(me(req).id)
  });
  report(req, 'Create_Admin', code, { name: `${b.first_name} ${b.last_name}`, role: b.role, zone: zone && zone.zone_name });
  res.redirect('/admin/admins');
}));

router.post('/admins/assign', requireSuperAdmin, ah(async (req, res) => {
  if (!check(req, [rules.required('admin_id', 'The Zone Admin'), rules.required('zone_id', 'The zone')])) return res.redirect('/admin/admins');
  const [admin, zone] = await Promise.all([
    one('SELECT admin_name FROM h_AdminList WHERE admin_id = @a', { a: T.int(req.body.admin_id) }),
    one('SELECT zone_name FROM h_ZoneList WHERE zone_id = @z', { z: T.int(req.body.zone_id) })
  ]);
  const { code } = await proc('Assign_Admin_Zone', { admin_id: T.int(req.body.admin_id), zone_id: T.int(req.body.zone_id), super_admin_id: T.int(me(req).id) });
  report(req, 'Assign_Admin_Zone', code, { name: admin ? admin.admin_name : 'The admin', zone: zone ? zone.zone_name : 'the zone' });
  res.redirect('/admin/admins');
}));

// ======================================================================== 3.2 e — vouchers
router.get('/vouchers', ah(async (req, res) => {
  const [vouchers, customers] = await Promise.all([
    rows('SELECT * FROM ActiveVouchers ORDER BY expiry_date, promo_code'),
    rows('SELECT * FROM h_CustomerList ORDER BY customer_name')
  ]);
  const names = Object.fromEntries(customers.map(c => [c.customer_id, c.customer_name]));
  res.render('admin/vouchers', { title: 'Vouchers', vouchers, customers, names });
}));

router.post('/vouchers', ah(async (req, res) => {
  const b = req.body;
  const list = [
    rules.required('customer_id', 'The customer'), rules.required('promo_code', 'The promo code'),
    rules.oneOf('is_percentage', 'whether the voucher is a percentage or a fixed amount', ['1', '0']),
    rules.date('expiry_date', 'The expiry date', { notPast: true })
  ];
  list.push(b.is_percentage === '1' ? rules.number('amount', 'The percentage', { min: 1, max: 100 }) : rules.number('amount', 'The amount', { min: 0.01 }));
  if (!check(req, list)) return res.redirect('/admin/vouchers');
  const c = await one('SELECT customer_name FROM h_CustomerList WHERE customer_id = @c', { c: T.int(b.customer_id) });
  const code = (await proc('Issue_Voucher', {
    customer_id: T.int(b.customer_id), promo_code: T.str(b.promo_code.toUpperCase(), 30), is_percentage: T.bit(b.is_percentage),
    amount: T.dec(b.amount), expiry_date: T.date(b.expiry_date), admin_id: T.int(me(req).id)
  })).code;
  report(req, 'Issue_Voucher', code, { code: b.promo_code.trim().toUpperCase(), name: c ? c.customer_name : 'the customer' });
  res.redirect('/admin/vouchers');
}));

// ======================================================================== 3.2 f — customers & blacklist
router.get('/customers', ah(async (req, res) => {
  const [customers, blacklisted] = await Promise.all([
    rows('SELECT * FROM h_CustomerList ORDER BY customer_name'),
    rows('SELECT * FROM h_BlacklistedCustomers ORDER BY customer_name')
  ]);
  res.render('admin/customers', { title: 'Customers & blacklist', customers, blacklisted });
}));

router.post('/customers/blacklist', ah(async (req, res) => {
  if (!check(req, [rules.required('customer_id', 'The customer'), rules.required('reason', 'The reason')])) return res.redirect('/admin/customers');
  const c = await one('SELECT customer_name FROM h_CustomerList WHERE customer_id = @c', { c: T.int(req.body.customer_id) });
  const { code } = await proc('Blacklist_Customer', { customer_id: T.int(req.body.customer_id), admin_id: T.int(me(req).id), reason: T.str(req.body.reason, 255) });
  report(req, 'Blacklist_Customer', code, { name: c ? c.customer_name : 'The customer' });
  res.redirect('/admin/customers');
}));

router.post('/customers/:id/lift', ah(async (req, res) => {
  const c = await one('SELECT customer_name FROM h_CustomerList WHERE customer_id = @c', { c: T.int(req.params.id) });
  const { code } = await proc('Lift_Customer_Blacklist', { customer_id: T.int(req.params.id), admin_id: T.int(me(req).id) });
  report(req, 'Lift_Customer_Blacklist', code, { name: c ? c.customer_name : 'the customer' });
  res.redirect('/admin/customers');
}));

// ======================================================================== 3.3 b — zones & fees
router.get('/zones', ah(async (req, res) => {
  const [zones, perZone] = await Promise.all([
    rows('SELECT * FROM h_ZoneList ORDER BY zone_name'),
    rows('SELECT * FROM BusinessesPerZone')
  ]);
  const counts = Object.fromEntries(perZone.map(z => [z.zone_id, z.business_count]));
  res.render('admin/zones', { title: 'Zones & fees', zones, counts });
}));

router.post('/zones', requireSuperAdmin, ah(async (req, res) => {
  if (!check(req, [rules.required('zone_name', 'The zone name'), rules.number('delivery_fee', 'The delivery fee', { min: 0 })])) return res.redirect('/admin/zones');
  const { code } = await proc('Create_Zone', { zone_name: T.str(req.body.zone_name, 50), delivery_fee: T.dec(req.body.delivery_fee), super_admin_id: T.int(me(req).id) });
  report(req, 'Create_Zone', code, { name: req.body.zone_name.trim(), fee: Number(req.body.delivery_fee).toFixed(2) });
  res.redirect('/admin/zones');
}));

router.post('/zones/:id/fee', requireSuperAdmin, ah(async (req, res) => {
  if (!check(req, [rules.number('new_fee', 'The new delivery fee', { min: 0 })])) return res.redirect('/admin/zones');
  const z = await one('SELECT zone_name FROM h_ZoneList WHERE zone_id = @z', { z: T.int(req.params.id) });
  const { code } = await proc('Update_Zone_Fee', { zone_id: T.int(req.params.id), new_fee: T.dec(req.body.new_fee), super_admin_id: T.int(me(req).id) });
  report(req, 'Update_Zone_Fee', code, { name: z ? z.zone_name : 'the zone', fee: Number(req.body.new_fee).toFixed(2) });
  res.redirect('/admin/zones');
}));

// ======================================================================== 3.3 c — zone comparison
router.get('/insights/zones', ah(async (req, res) => {
  const r = range(req);
  if (r.note) flash(req, 'info', r.note);
  const [zones, perZone, speed] = await Promise.all([
    rows('SELECT * FROM h_ZoneList ORDER BY zone_name'),
    rows('SELECT * FROM BusinessesPerZone'),
    rows('SELECT * FROM ZoneDeliveryPerformance')
  ]);
  const reports = await Promise.all(zones.map(z =>
    one('SELECT * FROM dbo.ZoneOrderReport(@z, @f, @t)', { z: T.int(z.zone_id), f: T.date(r.from), t: T.date(r.to) })));
  const biz = Object.fromEntries(perZone.map(z => [z.zone_id, z.business_count]));
  const spd = Object.fromEntries(speed.map(z => [z.zone_id, z]));
  const table = zones.map((z, i) => {
    const rep = reports[i] || {};
    return {
      zone_id: z.zone_id, zone_name: z.zone_name, fee: z.delivery_fee,
      businesses: biz[z.zone_id] || 0,
      orders: rep.number_of_orders || 0, avg_order: rep.avg_order_total, commission: Number(rep.platform_commission || 0),
      deliveries: spd[z.zone_id] ? spd[z.zone_id].delivery_count : 0,
      speed: spd[z.zone_id] ? spd[z.zone_id].avg_tracking_time : null
    };
  });
  // Strongest zone: most commission, then most orders. Needs help: fewest orders, then slowest deliveries.
  const ranked = table.slice().sort((a, b) => b.commission - a.commission || b.orders - a.orders);
  const strongest = ranked[0] && ranked[0].orders > 0 ? ranked[0] : null;
  const weak = table.slice().sort((a, b) => a.orders - b.orders || (Number(b.speed) || 0) - (Number(a.speed) || 0))[0] || null;
  res.render('admin/insights-zones', { title: 'Zone comparison', range: r, table, strongest, weak: weak === strongest ? null : weak });
}));

// ======================================================================== 3.3 d — revenue of a day
router.get('/insights/revenue', ah(async (req, res) => {
  const days = await rows('SELECT TOP 10 order_day FROM h_OrderDays ORDER BY order_day DESC');
  const day = /^\d{4}-\d{2}-\d{2}$/.test(req.query.date || '') ? req.query.date : (days[0] ? fmt.isoDate(days[0].order_day) : fmt.today());
  const report = await rows('SELECT * FROM dbo.Daily_Revenue_Report(@d) ORDER BY zone_name, business_type', { d: T.date(day) });
  const totals = report.reduce((t, r) => ({
    suborders: t.suborders + r.number_of_suborders, gross: t.gross + Number(r.gross_sales),
    fees: t.fees + Number(r.delivery_fees), commission: t.commission + Number(r.platform_commission)
  }), { suborders: 0, gross: 0, fees: 0, commission: 0 });
  res.render('admin/insights-revenue', { title: 'Revenue of a day', day, days, report, totals });
}));

// ======================================================================== 3.3 e — riders
router.get('/insights/riders', ah(async (req, res) => {
  const r = range(req);
  if (r.note) flash(req, 'info', r.note);
  const [top, all] = await Promise.all([
    rows('SELECT * FROM dbo.TopRiders(@f, @t) ORDER BY rider_rank', { f: T.date(r.from), t: T.date(r.to) }),
    rows('SELECT * FROM RiderPerformanceSummary ORDER BY completed_deliveries DESC, rider_name')
  ]);
  // Falling behind: no completed deliveries yet, or an average rating under 3.5 stars.
  const behind = all.filter(x => x.completed_deliveries === 0 || (x.avg_rating !== null && Number(x.avg_rating) < 3.5));
  res.render('admin/insights-riders', { title: 'Riders', range: r, top, all, behind });
}));

// ======================================================================== 3.3 f — market
router.get('/insights/market', ah(async (req, res) => {
  const [products, ratings] = await Promise.all([
    rows('SELECT * FROM TopSellingProducts ORDER BY units_sold DESC, product_id'),
    rows('SELECT * FROM BusinessRatingsSummary')
  ]);
  const rated = ratings.filter(x => x.ratings_count > 0);
  const loved = rated.filter(x => Number(x.avg_rating) >= 4).sort((a, b) => b.avg_rating - a.avg_rating || b.ratings_count - a.ratings_count);
  const avoided = rated.filter(x => Number(x.avg_rating) < 3).sort((a, b) => a.avg_rating - b.avg_rating);
  const unrated = ratings.filter(x => !x.ratings_count);
  res.render('admin/insights-market', { title: 'Market', products, ratings: rated.sort((a, b) => b.avg_rating - a.avg_rating), loved, avoided, unrated });
}));

module.exports = router;
