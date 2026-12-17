// Rider component (Milestone 3, section 3.4 e–g).
const router = require('express').Router();
const { T, proc, rows, one } = require('../db');
const { ah, flash, report } = require('../lib/http');
const fmt = require('../lib/format');

const myId = req => req.session.user.id;
const myDelivery = (req, id) => one('SELECT * FROM dbo.My_Active_Deliveries(@r) WHERE delivery_id = @d', { r: T.int(myId(req)), d: T.int(id) });

// ======================================================================== 3.4 e, f — home: availability and active deliveries
router.get('/', ah(async (req, res) => {
  const [profile, deliveries] = await Promise.all([
    one('SELECT * FROM dbo.h_RiderProfile(@r)', { r: T.int(myId(req)) }),
    rows('SELECT * FROM dbo.My_Active_Deliveries(@r) ORDER BY assigned_at', { r: T.int(myId(req)) })
  ]);
  res.render('rider/home', { title: 'My deliveries', profile, deliveries });
}));

router.post('/availability', ah(async (req, res) => {
  const available = req.body.is_available === '1';
  const { code } = await proc('Set_Rider_Availability', { rider_id: T.int(myId(req)), is_available: T.bit(available) });
  report(req, 'Set_Rider_Availability', code, { available });
  res.redirect('/rider');
}));

router.post('/deliveries/:id/:step(pickup|deliver)', ah(async (req, res) => {
  const d = await myDelivery(req, req.params.id);
  if (!d) {
    flash(req, 'error', 'This delivery is not one of your active deliveries any more. Refresh the page.');
    return res.redirect('/rider');
  }
  const action = req.params.step === 'pickup' ? 'Mark_Picked_Up' : 'Mark_Delivered';
  const { code } = await proc(action, { delivery_id: T.int(d.delivery_id) });
  report(req, action, code, { delivery: d.delivery_id, address: d.address_description });
  res.redirect('/rider');
}));

// ======================================================================== 3.4 g — my performance
router.get('/performance', ah(async (req, res) => {
  const okDate = s => /^\d{4}-\d{2}-\d{2}$/.test(s || '');
  let from = okDate(req.query.from) ? req.query.from : `${new Date().getFullYear()}-01-01`;
  let to = okDate(req.query.to) ? req.query.to : fmt.today();
  if (from > to) { [from, to] = [to, from]; flash(req, 'info', 'The start date was after the end date, so the two were swapped.'); }
  const p = { r: T.int(myId(req)), f: T.date(from), t: T.date(to) };
  const [profile, earnings, ratings, history, zones] = await Promise.all([
    one('SELECT * FROM dbo.h_RiderProfile(@r)', { r: p.r }),
    one('SELECT * FROM dbo.My_Earnings(@r, @f, @t)', p),
    one('SELECT * FROM dbo.My_Rating_Summary(@r)', { r: p.r }),
    rows('SELECT * FROM dbo.My_Delivery_History(@r, @f, @t) ORDER BY assigned_at DESC', p),
    rows('SELECT * FROM ZoneDeliveryPerformance')
  ]);
  // How fast am I: my average tracking time in the period, next to my zone's average.
  const timed = history.filter(h => h.status === 'Delivered' && h.tracking_time !== null);
  const myAvg = timed.length ? timed.reduce((s, h) => s + h.tracking_time, 0) / timed.length : null;
  const zone = zones.find(z => z.zone_name === profile.zone_name);
  res.render('rider/performance', {
    title: 'My performance', profile, earnings, ratings, history, myAvg,
    zoneAvg: zone ? zone.avg_tracking_time : null, range: { from, to }
  });
}));

module.exports = router;
