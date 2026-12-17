// Customer component (Milestone 3, sections 3.5 and 3.6).
const router = require('express').Router();
const db = require('../db');
const { T, proc, rows, one } = db;
const { ah, flash, report, check, rules, filled } = require('../lib/http');
const { partEta, leftText } = require('../lib/eta');
const fmt = require('../lib/format');

const myId = req => req.session.user.id;
const C = req => ({ c: T.int(myId(req)) });
const profileOf = req => one('SELECT * FROM dbo.h_CustomerProfile(@c)', C(req));
const myOrder = (req, id) => one('SELECT * FROM dbo.My_Order_History(@c) WHERE order_id = @o', { ...C(req), o: T.int(id) });
const myAddress = (req, id) => one('SELECT * FROM dbo.h_MyAddresses(@c) WHERE address_id = @a', { ...C(req), a: T.int(id) });
const activeCartId = async req => (await one('SELECT dbo.h_MyActiveCart(@c) AS cart_id', C(req))).cart_id;
const safeBack = (req, fallback) => (typeof req.body.back === 'string' && req.body.back.startsWith('/customer') ? req.body.back : fallback);

// Ratings for many businesses at once (BusinessRatingsSummary).
async function ratingsMap() {
  const list = await rows('SELECT * FROM BusinessRatingsSummary');
  return Object.fromEntries(list.map(r => [r.business_id, r]));
}

// ======================================================================== 3.5 a — home
router.get('/', ah(async (req, res) => {
  const [profile, recommended, orders, vouchers, cartId] = await Promise.all([
    profileOf(req),
    rows('SELECT * FROM dbo.Recommended_Products(@c)', C(req)),
    rows("SELECT * FROM dbo.My_Order_History(@c) WHERE status IN ('Placed', 'In Progress') ORDER BY order_date DESC", C(req)),
    rows('SELECT * FROM dbo.h_MyVouchers(@c) ORDER BY expiry_date', C(req)),
    activeCartId(req)
  ]);
  const cartItems = cartId ? await rows('SELECT * FROM dbo.h_CartItems(@k)', { k: T.int(cartId) }) : [];
  res.render('customer/home', { title: 'Home', profile, recommended, orders, vouchers, cartId, cartItems });
}));

// ======================================================================== 3.6 a — browse and business page
router.get('/browse', ah(async (req, res) => {
  const q = typeof req.query.q === 'string' ? req.query.q.trim().slice(0, 100) : '';
  const category = typeof req.query.category === 'string' ? req.query.category.slice(0, 50) : '';
  const [profile, categories, ratings] = await Promise.all([profileOf(req), rows('SELECT * FROM h_ProductCategories ORDER BY category'), ratingsMap()]);
  let results = null, mode = null;
  if (q) {
    mode = 'search';
    results = await rows('SELECT * FROM dbo.Search_Platform(@c, @q) ORDER BY priority, business_name', { ...C(req), q: T.str(q, 100) });
  } else if (category && profile.active_address_id) {
    mode = 'category';
    results = await rows('SELECT * FROM dbo.Nearby_Businesses_By_Category(@a, @cat) ORDER BY same_zone DESC, zone_avg_delivery_time, business_name',
      { a: T.int(profile.active_address_id), cat: T.str(category, 50) });
  }
  if (results) {
    const details = await Promise.all(results.map(r => one('SELECT * FROM dbo.h_BusinessDetails(@b)', { b: T.int(r.business_id) })));
    results = results.map((r, i) => ({ ...r, details: details[i], rating: ratings[r.business_id] }));
  }
  res.render('customer/browse', { title: 'Browse businesses', profile, categories, q, category, mode, results });
}));

router.get('/business/:id', ah(async (req, res) => {
  const b = T.int(req.params.id);
  const [details, products, rating, profile, favProducts, favBusinesses, cartId] = await Promise.all([
    one('SELECT * FROM dbo.h_BusinessDetails(@b)', { b }),
    rows('SELECT * FROM dbo.h_BusinessProducts(@b) ORDER BY category, product_name', { b }),
    one('SELECT * FROM BusinessRatingsSummary WHERE business_id = @b', { b }),
    profileOf(req),
    rows('SELECT product_id FROM dbo.My_Favorites(@c)', C(req)),
    rows('SELECT business_id FROM dbo.h_MyFavoriteBusinesses(@c)', C(req)),
    activeCartId(req)
  ]);
  if (!details || details.status !== 'Active') {
    flash(req, 'error', 'This business is not open on the platform right now. Choose another one.');
    return res.redirect('/customer/browse');
  }
  const cartItems = cartId ? await rows('SELECT product_id, quantity FROM dbo.h_CartItems(@k)', { k: T.int(cartId) }) : [];
  const inCart = Object.fromEntries(cartItems.map(i => [i.product_id, i.quantity]));
  const categories = [...new Set(products.map(p => p.category))];
  res.render('customer/business', {
    title: details.business_name, details, products, categories, rating, profile, inCart, cartId,
    favProducts: new Set(favProducts.map(f => f.product_id)), isFavBusiness: favBusinesses.some(f => f.business_id === details.business_id)
  });
}));

// ======================================================================== 3.6 b — favorites
router.get('/favorites', ah(async (req, res) => {
  const [products, businesses, recommended] = await Promise.all([
    rows('SELECT * FROM dbo.My_Favorites(@c) ORDER BY product_name', C(req)),
    rows('SELECT * FROM dbo.h_MyFavoriteBusinesses(@c) ORDER BY business_name', C(req)),
    rows('SELECT * FROM dbo.Recommended_Products(@c)', C(req))
  ]);
  res.render('customer/favorites', { title: 'Favorites', products, businesses, recommended });
}));

router.post('/favorites/toggle', ah(async (req, res) => {
  const type = req.body.item_type === 'Business' ? 'Business' : 'Product';
  const before = type === 'Business'
    ? await one('SELECT business_id FROM dbo.h_MyFavoriteBusinesses(@c) WHERE business_id = @i', { ...C(req), i: T.int(req.body.item_id) })
    : await one('SELECT product_id FROM dbo.My_Favorites(@c) WHERE product_id = @i', { ...C(req), i: T.int(req.body.item_id) });
  const { code } = await proc('Toggle_Favorite', { customer_id: T.int(myId(req)), item_id: T.int(req.body.item_id), item_type: T.str(type, 20) });
  report(req, 'Toggle_Favorite', code, { name: (req.body.name || 'The item').slice(0, 100), added: !before });
  res.redirect(safeBack(req, '/customer/favorites'));
}));

// ======================================================================== 3.5 d — cart
router.post('/cart/create', ah(async (req, res) => {
  const { code } = await proc('Create_Cart', { customer_id: T.int(myId(req)) });
  report(req, 'Create_Cart', code);
  res.redirect(safeBack(req, '/customer/cart'));
}));

router.post('/cart/add', ah(async (req, res) => {
  const back = safeBack(req, '/customer/browse');
  if (!check(req, [rules.required('product_id', 'The product'), rules.number('quantity', 'The quantity', { min: 1, max: 10, integer: true })])) return res.redirect(back);
  let cartId = await activeCartId(req);
  let created = false;
  if (!cartId) {
    // No cart for the active address yet: create it first (Create_Cart), then add the product.
    const made = await proc('Create_Cart', { customer_id: T.int(myId(req)) });
    if (!report(req, 'Create_Cart', made.code)) return res.redirect(back);
    cartId = await activeCartId(req);
    created = true;
  }
  const { code } = await proc('Add_To_Cart', { cart_id: T.int(cartId), product_id: T.int(req.body.product_id), quantity: T.int(req.body.quantity), notes: T.str(req.body.notes, 255) });
  const name = (req.body.name || 'The product').slice(0, 100);
  if (report(req, 'Add_To_Cart', code, { name }) && created) {
    req.session.flash.text = `A new cart was created for your active address and ${name} was added to it.`;
  }
  res.redirect(back);
}));

router.post('/cart/remove', ah(async (req, res) => {
  const cartId = await activeCartId(req);
  if (!cartId) { flash(req, 'error', 'You have no active cart.'); return res.redirect('/customer/cart'); }
  const { code } = await proc('Remove_From_Cart', { cart_id: T.int(cartId), product_id: T.int(req.body.product_id) });
  report(req, 'Remove_From_Cart', code, { name: (req.body.name || 'The product').slice(0, 100) });
  res.redirect('/customer/cart');
}));

// ======================================================================== 3.5 e — checkout (preview + confirm)
router.get('/cart', ah(async (req, res) => {
  const [profile, cartId, vouchers, cards, zones] = await Promise.all([
    profileOf(req), activeCartId(req),
    rows('SELECT * FROM dbo.h_MyVouchers(@c) ORDER BY expiry_date', C(req)),
    rows('SELECT * FROM dbo.h_MyCards(@c) ORDER BY card_id', C(req)),
    rows('SELECT * FROM h_ZoneList')
  ]);
  const items = cartId ? await rows('SELECT * FROM dbo.h_CartItems(@k) ORDER BY business_name, product_name', { k: T.int(cartId) }) : [];

  // How the total is built: each business's products, one delivery fee per business, then the voucher.
  const zone = zones.find(z => z.zone_id === profile.active_zone_id);
  const fee = zone ? Number(zone.delivery_fee) : 0;
  const groups = [];
  for (const it of items) {
    let g = groups.find(x => x.business_id === it.business_id);
    if (!g) { g = { business_id: it.business_id, business_name: it.business_name, items: [], subtotal: 0 }; groups.push(g); }
    g.items.push(it);
    g.subtotal += Number(it.line_total);
  }
  const details = await Promise.all(groups.map(g => one('SELECT * FROM dbo.h_BusinessDetails(@b)', { b: T.int(g.business_id) })));
  groups.forEach((g, i) => { g.details = details[i]; });
  const subtotal = groups.reduce((s, g) => s + g.subtotal, 0);
  const fees = groups.length * fee;

  const voucherId = vouchers.some(v => String(v.voucher_id) === String(req.query.voucher)) ? Number(req.query.voucher) : null;
  const discount = voucherId ? Number((await one('SELECT dbo.Calculate_Voucher_Discount(@v, @s) AS d', { v: T.int(voucherId), s: T.dec(subtotal) })).d) : 0;
  const total = subtotal + fees - discount;
  const method = ['Cash', 'Card', 'Wallet'].includes(req.query.method) ? req.query.method : 'Cash';
  const cardId = cards.some(c => String(c.card_id) === String(req.query.card)) ? Number(req.query.card) : (cards[0] ? cards[0].card_id : null);

  const problems = [];
  if (items.some(i => !i.is_available)) problems.push('Some products are no longer available. Remove them before checking out.');
  groups.forEach(g => {
    if (g.details && g.details.status !== 'Active') problems.push(`${g.business_name} is not active right now. Remove its products.`);
    else if (g.details && !g.details.is_open_now) problems.push(`${g.business_name} is closed right now (open ${fmt.hours(g.details.opening_hour, g.details.closing_hour)}).`);
  });
  if (profile.account_status === 'Blacklisted') problems.push('Your account is blacklisted, so you cannot check out. Contact support.');

  res.render('customer/cart', {
    title: 'My cart', profile, cartId, items, groups, fee, subtotal, fees, discount, total,
    vouchers, voucherId, cards, cardId, method, problems
  });
}));

router.post('/cart/checkout', ah(async (req, res) => {
  const b = req.body;
  const back = `/customer/cart?voucher=${encodeURIComponent(b.voucher_id || '')}&method=${encodeURIComponent(b.payment_method || '')}&card=${encodeURIComponent(b.card_id || '')}`;
  const list = [rules.oneOf('payment_method', 'a payment method', ['Cash', 'Card', 'Wallet'])];
  if (b.payment_method === 'Card') list.push(rules.required('card_id', 'A saved card'));
  if (!check(req, list)) return res.redirect(back);
  const cartId = await activeCartId(req);
  if (!cartId) { flash(req, 'error', 'You have no active cart. Create one and add products first.'); return res.redirect('/customer/cart'); }
  const { code } = await proc('Checkout_Cart', {
    cart_id: T.int(cartId), voucher_id: T.int(b.voucher_id), payment_method: T.str(b.payment_method, 20),
    card_id: T.int(b.payment_method === 'Card' ? b.card_id : null)
  });
  if (code === 0) {
    const order = await one('SELECT TOP 1 order_id FROM dbo.My_Order_History(@c) ORDER BY order_id DESC', C(req));
    report(req, 'Checkout_Cart', 0, { order: order ? order.order_id : '' });
    return res.redirect('/customer/orders' + (order ? `#order-${order.order_id}` : ''));
  }
  report(req, 'Checkout_Cart', code);
  res.redirect(back);
}));

// ======================================================================== 3.6 c, d, e — my orders
router.get('/orders', ah(async (req, res) => {
  const [orders, zonePerf, addresses, now] = await Promise.all([
    rows('SELECT * FROM dbo.My_Order_History(@c) ORDER BY order_date DESC', C(req)),
    rows('SELECT * FROM ZoneDeliveryPerformance'),
    rows('SELECT * FROM dbo.h_MyAddresses(@c) ORDER BY is_active DESC, address_id', C(req)),
    db.now()
  ]);
  const zoneAvg = Object.fromEntries(zonePerf.map(z => [z.zone_name, z.avg_tracking_time]));
  const parts = await Promise.all(orders.map(o => rows('SELECT * FROM dbo.h_OrderSubOrders(@o) ORDER BY suborder_id', { o: T.int(o.order_id) })));
  orders.forEach((o, i) => {
    o.parts = parts[i].map(p => {
      const eta = partEta(p, o.order_date, zoneAvg[o.zone_name], now);
      return { ...p, eta, etaText: leftText(eta) };
    });
    const etas = o.parts.filter(p => p.eta).map(p => p.eta);
    o.eta = etas.length ? etas.reduce((a, b) => (b.at > a.at ? b : a)) : null;
    o.etaText = leftText(o.eta);
    o.refundable = Number(o.total_amount) - Number(o.refunded_amount || 0);
    o.cancellable = o.status !== 'Cancelled' && o.status !== 'Delivered' && !o.parts.some(p => p.status === 'Picked Up' || p.status === 'Delivered');
  });
  const open = req.query.open ? Number(req.query.open) : null;
  res.render('customer/orders', { title: 'My orders', orders, addresses, open });
}));

router.post('/orders/:id/cancel', ah(async (req, res) => {
  const o = await myOrder(req, req.params.id);
  if (!o) { flash(req, 'error', 'This order is not one of yours.'); return res.redirect('/customer/orders'); }
  const amount = Number(o.total_amount) - Number(o.refunded_amount || 0);
  const { code } = await proc('Cancel_Order', { order_id: T.int(o.order_id) });
  const refund = amount <= 0 ? '' : o.payment_method === 'Cash'
    ? `You will not be charged the EGP ${amount.toFixed(2)} you were going to pay in cash.`
    : `EGP ${amount.toFixed(2)} was refunded to your wallet.`;
  report(req, 'Cancel_Order', code, { order: o.order_id, refund });
  res.redirect(`/customer/orders?open=${o.order_id}#order-${o.order_id}`);
}));

router.post('/orders/:id/reorder', ah(async (req, res) => {
  const o = await myOrder(req, req.params.id);
  if (!o) { flash(req, 'error', 'This order is not one of yours.'); return res.redirect('/customer/orders'); }
  if (!check(req, [rules.required('address_id', 'The address to deliver to')])) return res.redirect('/customer/orders');
  const a = await myAddress(req, req.body.address_id);
  if (!a) { flash(req, 'error', 'Choose one of your own addresses.'); return res.redirect('/customer/orders'); }
  const { code } = await proc('Reorder', { order_id: T.int(o.order_id), address_id: T.int(a.address_id) });
  if (report(req, 'Reorder', code, { order: o.order_id, address: a.description })) return res.redirect('/customer/cart');
  res.redirect(`/customer/orders?open=${o.order_id}#order-${o.order_id}`);
}));

// Feedback and rider rating are only for parts of my own orders.
async function myPart(req) {
  const o = await myOrder(req, req.body.order_id);
  if (!o) return null;
  return one('SELECT * FROM dbo.h_OrderSubOrders(@o) WHERE suborder_id = @s', { o: T.int(o.order_id), s: T.int(req.body.suborder_id) });
}

router.post('/orders/feedback', ah(async (req, res) => {
  const back = `/customer/orders?open=${encodeURIComponent(req.body.order_id)}#order-${encodeURIComponent(req.body.order_id)}`;
  const part = await myPart(req);
  if (!part) { flash(req, 'error', 'This order is not one of yours.'); return res.redirect('/customer/orders'); }
  if (!check(req, [rules.required('headline', 'A headline'), rules.number('rating', 'The rating', { min: 1, max: 5, integer: true })])) return res.redirect(back);
  const { code } = await proc('Submit_Feedback', { suborder_id: T.int(part.suborder_id), headline: T.str(req.body.headline, 100), description: T.str(req.body.description, 500), rating: T.int(req.body.rating) });
  report(req, 'Submit_Feedback', code, { name: part.business_name });
  res.redirect(back);
}));

router.post('/orders/rate', ah(async (req, res) => {
  const back = `/customer/orders?open=${encodeURIComponent(req.body.order_id)}#order-${encodeURIComponent(req.body.order_id)}`;
  const part = await myPart(req);
  if (!part) { flash(req, 'error', 'This order is not one of yours.'); return res.redirect('/customer/orders'); }
  if (!check(req, [rules.number('rider_rating', 'The rating', { min: 1, max: 5, integer: true })])) return res.redirect(back);
  const { code } = await proc('Rate_Rider', { suborder_id: T.int(part.suborder_id), rider_rating: T.int(req.body.rider_rating) });
  report(req, 'Rate_Rider', code, { name: part.rider_name || 'your rider', stars: Number(req.body.rider_rating) });
  res.redirect(back);
}));

// ======================================================================== 3.5 b, c — addresses and cards
router.get('/addresses', ah(async (req, res) => {
  const [addresses, cards, zones] = await Promise.all([
    rows('SELECT * FROM dbo.h_MyAddresses(@c) ORDER BY is_active DESC, address_id', C(req)),
    rows('SELECT * FROM dbo.h_MyCards(@c) ORDER BY card_id', C(req)),
    rows('SELECT * FROM h_ZoneList ORDER BY zone_name')
  ]);
  const editing = req.query.edit ? addresses.find(a => String(a.address_id) === String(req.query.edit)) || null : null;
  res.render('customer/addresses', { title: 'Addresses & cards', addresses, cards, zones, editing });
}));

router.post('/addresses', ah(async (req, res) => {
  if (!check(req, [rules.required('description', 'The address description'), rules.required('zone_id', 'The zone')])) return res.redirect('/customer/addresses');
  const { code } = await proc('Add_Customer_Address', { customer_id: T.int(myId(req)), description: T.str(req.body.description, 150), zone_id: T.int(req.body.zone_id) });
  report(req, 'Add_Customer_Address', code);
  res.redirect('/customer/addresses');
}));

router.post('/addresses/:id/update', ah(async (req, res) => {
  const back = `/customer/addresses?edit=${encodeURIComponent(req.params.id)}`;
  if (!check(req, [rules.required('description', 'The address description'), rules.required('zone_id', 'The zone')])) return res.redirect(back);
  const { code } = await proc('Update_Delete_Customer_Address', {
    customer_id: T.int(myId(req)), address_id: T.int(req.params.id), description: T.str(req.body.description, 150),
    zone_id: T.int(req.body.zone_id), action: T.str('Update', 20)
  });
  if (report(req, 'Update_Delete_Customer_Address', code, { deleted: false })) return res.redirect('/customer/addresses');
  res.redirect(back);
}));

router.post('/addresses/:id/delete', ah(async (req, res) => {
  const { code } = await proc('Update_Delete_Customer_Address', {
    customer_id: T.int(myId(req)), address_id: T.int(req.params.id), description: T.str(null, 150), zone_id: T.int(null), action: T.str('Delete', 20)
  });
  report(req, 'Update_Delete_Customer_Address', code, { deleted: true });
  res.redirect('/customer/addresses');
}));

router.post('/addresses/:id/activate', ah(async (req, res) => {
  const { code } = await proc('Change_Active_Address', { customer_id: T.int(myId(req)), new_address_id: T.int(req.params.id) });
  report(req, 'Change_Active_Address', code);
  res.redirect(safeBack(req, '/customer/addresses'));
}));

router.post('/cards', ah(async (req, res) => {
  req.body.card_no = String(req.body.card_no || '').replace(/\s/g, '');
  if (!check(req, [rules.card('card_no'), rules.required('card_holder_name', 'The name on the card'),
    rules.date('expiration_date', 'The expiry date', { notPast: true })])) return res.redirect('/customer/addresses');
  const { code } = await proc('Add_Card', { customer_id: T.int(myId(req)), card_no: T.char(req.body.card_no, 16), card_holder_name: T.str(req.body.card_holder_name, 100), expiration_date: T.date(req.body.expiration_date) });
  report(req, 'Add_Card', code, { last4: req.body.card_no.slice(-4) });
  res.redirect('/customer/addresses');
}));

module.exports = router;
