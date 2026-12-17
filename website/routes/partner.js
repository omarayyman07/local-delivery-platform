// Partner component (Milestone 3, section 3.4 a–d).
const router = require('express').Router();
const { T, proc, rows, one } = require('../db');
const { ah, flash, report, check, rules, filled } = require('../lib/http');
const fmt = require('../lib/format');

const myId = req => req.session.user.id;
const myBusiness = req => one('SELECT * FROM dbo.h_MyBusiness(@p)', { p: T.int(myId(req)) });
const myProduct = (req, id) => one('SELECT * FROM dbo.h_MyProducts(@p) WHERE product_id = @id', { p: T.int(myId(req)), id: T.int(id) });

// Pages that need a business send the partner to register one first.
async function needBusiness(req, res) {
  const biz = await myBusiness(req);
  if (!biz) {
    flash(req, 'info', 'Register your business first. Then you can add products and see your performance.');
    res.redirect('/partner');
  }
  return biz;
}

// ======================================================================== 3.4 b — my business
router.get('/', ah(async (req, res) => {
  const [biz, zones] = await Promise.all([myBusiness(req), rows('SELECT * FROM h_ZoneList ORDER BY zone_name')]);
  const phones = biz ? await rows('SELECT * FROM dbo.h_BusinessPhones(@b)', { b: T.int(biz.business_id) }) : [];
  const products = biz ? await rows('SELECT * FROM dbo.h_MyProducts(@p)', { p: T.int(myId(req)) }) : [];
  res.render('partner/home', { title: 'My business', biz, phones, zones, products });
}));

router.post('/business', ah(async (req, res) => {
  const b = req.body;
  const list = [
    rules.required('name', 'The business name'), rules.required('zone_id', 'The zone'),
    rules.time('opening_hour', 'The opening hour'), rules.time('closing_hour', 'The closing hour'),
    rules.number('expected_delivery_time', 'The delivery time', { min: 1, integer: true }),
    rules.phone('phone', 'The phone number', true),
    rules.oneOf('business_type', 'restaurant or pharmacy', ['Restaurant', 'Pharmacy'])
  ];
  if (b.business_type === 'Restaurant') list.push(rules.required('cuisine_type', 'The cuisine type'), rules.required('food_category', 'The food category'));
  if (b.business_type === 'Pharmacy') list.push(rules.required('pharmacy_type', 'The pharmacy type'));
  if (!check(req, list)) return res.redirect('/partner');
  const restaurant = b.business_type === 'Restaurant';
  const { code } = await proc('Register_Business', {
    partner_id: T.int(myId(req)), name: T.str(b.name, 100), description: T.str(b.description, 255),
    link_website: T.str(b.link_website, 255), zone_id: T.int(b.zone_id),
    opening_hour: T.time(b.opening_hour), closing_hour: T.time(b.closing_hour),
    expected_delivery_time: T.int(b.expected_delivery_time), phone: T.char(b.phone, 11),
    business_type: T.str(b.business_type, 20),
    cuisine_type: T.str(restaurant ? b.cuisine_type : null, 50), food_category: T.str(restaurant ? b.food_category : null, 50),
    pharmacy_type: T.str(restaurant ? null : b.pharmacy_type, 50)
  });
  report(req, 'Register_Business', code, { name: b.name.trim() });
  res.redirect('/partner');
}));

router.post('/business/info', ah(async (req, res) => {
  const biz = await needBusiness(req, res);
  if (!biz) return;
  const b = req.body;
  const list = [rules.phone('phone', 'The new phone number', true)];
  if (filled(b.opening_hour)) list.push(rules.time('opening_hour', 'The opening hour'));
  if (filled(b.closing_hour)) list.push(rules.time('closing_hour', 'The closing hour'));
  if (!check(req, list)) return res.redirect('/partner');
  // Empty fields keep their current value.
  const { code } = await proc('Update_Business_Info', {
    business_id: T.int(biz.business_id), opening_hour: T.time(b.opening_hour), closing_hour: T.time(b.closing_hour),
    phone: T.char(b.phone, 11), link_website: T.str(b.link_website, 255)
  });
  report(req, 'Update_Business_Info', code);
  res.redirect('/partner');
}));

// ======================================================================== 3.4 c — my products
router.get('/products', ah(async (req, res) => {
  const biz = await needBusiness(req, res);
  if (!biz) return;
  const products = await rows('SELECT * FROM dbo.h_MyProducts(@p) ORDER BY is_available DESC, category, product_name', { p: T.int(myId(req)) });
  const editing = req.query.edit ? products.find(p => String(p.product_id) === String(req.query.edit)) || null : null;
  const categories = [...new Set(products.map(p => p.category))].sort();
  res.render('partner/products', { title: 'My products', biz, products, editing, categories });
}));

router.post('/products', ah(async (req, res) => {
  const biz = await needBusiness(req, res);
  if (!biz) return;
  const b = req.body;
  const isNew = !filled(b.product_id);
  const back = isNew ? '/partner/products' : `/partner/products?edit=${encodeURIComponent(b.product_id)}`;
  if (!isNew && !(await myProduct(req, b.product_id))) { flash(req, 'error', 'This product is not one of yours.'); return res.redirect('/partner/products'); }
  if (!check(req, [rules.required('name', 'The product name'), rules.required('category', 'The category'),
    rules.number('price', 'The price', { min: 0.01 })])) return res.redirect(back);
  const { code } = await proc('Upsert_Product', {
    business_id: T.int(biz.business_id), product_id: T.int(isNew ? null : b.product_id), name: T.str(b.name, 100),
    description: T.str(b.description, 255), category: T.str(b.category, 50), price: T.dec(b.price),
    is_available: T.bit(b.is_available === '1')
  });
  if (report(req, 'Upsert_Product', code, { name: b.name.trim(), isNew })) return res.redirect('/partner/products');
  res.redirect(back);
}));

router.post('/products/:id/status', ah(async (req, res) => {
  const p = await myProduct(req, req.params.id);
  if (!p) { flash(req, 'error', 'This product is not one of yours.'); return res.redirect('/partner/products'); }
  const available = req.body.is_available === '1';
  const { code } = await proc('Toggle_Product_Status', { product_id: T.int(p.product_id), is_available: T.bit(available) });
  report(req, 'Toggle_Product_Status', code, { name: p.product_name, available });
  res.redirect('/partner/products');
}));

router.post('/products/:id/promotion', ah(async (req, res) => {
  const p = await myProduct(req, req.params.id);
  if (!p) { flash(req, 'error', 'This product is not one of yours.'); return res.redirect('/partner/products'); }
  const discount = req.body.remove ? '0' : req.body.discount_amount;
  req.body.discount_amount = discount;
  const max = Number(p.price) / 2;
  const n = Number(discount);
  if (!filled(discount) || !Number.isFinite(n) || n < 0 || n > max) {
    flash(req, 'error', `The discount must be between 0 and 50% of the price (at most EGP ${max.toFixed(2)} for ${p.product_name}). Enter a smaller amount.`);
    return res.redirect('/partner/products');
  }
  const { code } = await proc('Set_Product_Promotion', { product_id: T.int(p.product_id), discount_amount: T.dec(discount) });
  report(req, 'Set_Product_Promotion', code, { name: p.product_name, discount: Number(discount).toFixed(2) });
  res.redirect('/partner/products');
}));

// ======================================================================== 3.4 d — performance
router.get('/performance', ah(async (req, res) => {
  const biz = await needBusiness(req, res);
  if (!biz) return;
  const okDate = s => /^\d{4}-\d{2}-\d{2}$/.test(s || '');
  let from = okDate(req.query.from) ? req.query.from : `${new Date().getFullYear()}-01-01`;
  let to = okDate(req.query.to) ? req.query.to : fmt.today();
  if (from > to) { [from, to] = [to, from]; flash(req, 'info', 'The start date was after the end date, so the two were swapped.'); }
  const [sales, feedback] = await Promise.all([
    rows('SELECT * FROM dbo.BusinessSalesReport(@b, @f, @t) ORDER BY revenue_per_product DESC', { b: T.int(biz.business_id), f: T.date(from), t: T.date(to) }),
    one('SELECT * FROM dbo.BusinessFeedbackOverview(@b)', { b: T.int(biz.business_id) })
  ]);
  const total = sales.reduce((s, r) => ({ units: s.units + r.units_sold, revenue: s.revenue + Number(r.revenue_per_product) }), { units: 0, revenue: 0 });
  res.render('partner/performance', { title: 'Performance', biz, sales, feedback, total, range: { from, to } });
}));

module.exports = router;
