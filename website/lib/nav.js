// The menu of each user type and the small line icons used across the website.

const ICONS = {
  home: '<path d="M3 11l9-7 9 7v9a1 1 0 0 1-1 1h-5v-6h-6v6H4a1 1 0 0 1-1-1z"/>',
  check: '<path d="M4 12l5 5L20 6"/>',
  store: '<path d="M4 9l2-5h12l2 5M4 9h16v11H4zM9 20v-6h6v6"/>',
  users: '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20c.8-3.5 3.4-5.5 6.5-5.5s5.7 2 6.5 5.5"/><circle cx="17" cy="9" r="2.5"/><path d="M16 14.5c2.6.2 4.6 2 5.4 5"/>',
  ticket: '<path d="M3 8a2 2 0 0 0 2-2h14a2 2 0 0 0 2 2v8a2 2 0 0 0-2 2H5a2 2 0 0 0-2-2zM14 6v12"/>',
  map: '<path d="M3 6l6-2 6 2 6-2v14l-6 2-6-2-6 2zM9 4v14M15 6v14"/>',
  chart: '<path d="M4 20V10M10 20V4M16 20v-7M22 20H2"/>',
  coins: '<ellipse cx="12" cy="6" rx="8" ry="3"/><path d="M4 6v6c0 1.7 3.6 3 8 3s8-1.3 8-3V6M4 12v6c0 1.7 3.6 3 8 3s8-1.3 8-3v-6"/>',
  bike: '<circle cx="6" cy="17" r="3.5"/><circle cx="18" cy="17" r="3.5"/><path d="M6 17l4-8h5l3 8M9 6h3"/>',
  tag: '<path d="M3 12V4h8l10 10-8 8zM7.5 7.5h.01"/>',
  shield: '<path d="M12 3l8 3v6c0 4.5-3.4 8-8 9-4.6-1-8-4.5-8-9V6z"/>',
  box: '<path d="M3 7l9-4 9 4v10l-9 4-9-4zM3 7l9 4 9-4M12 11v10"/>',
  star: '<path d="M12 3l2.8 5.8 6.2.9-4.5 4.4 1 6.3L12 17.5 6.5 20.4l1-6.3L3 9.7l6.2-.9z"/>',
  search: '<circle cx="11" cy="11" r="6.5"/><path d="M20 20l-4.2-4.2"/>',
  cart: '<path d="M3 4h2l2.4 11h10.8L21 7H6.2"/><circle cx="9" cy="19.5" r="1.3"/><circle cx="17" cy="19.5" r="1.3"/>',
  receipt: '<path d="M5 3h14v18l-3-2-2 2-2-2-2 2-2-2-3 2zM9 8h6M9 12h6"/>',
  heart: '<path d="M12 20s-7.5-4.6-7.5-10A4.3 4.3 0 0 1 12 7a4.3 4.3 0 0 1 7.5 3c0 5.4-7.5 10-7.5 10z"/>',
  pin: '<path d="M12 21s-6.5-6-6.5-11a6.5 6.5 0 0 1 13 0c0 5-6.5 11-6.5 11z"/><circle cx="12" cy="10" r="2.3"/>',
  key: '<circle cx="8" cy="15" r="4"/><path d="M11 12l9-9M17 6l3 3M14 9l2 2"/>',
  logout: '<path d="M15 4h4a1 1 0 0 1 1 1v14a1 1 0 0 1-1 1h-4M10 16l-4-4 4-4M6 12h10"/>',
  clock: '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
  alert: '<path d="M12 3l9.5 17h-19zM12 10v4M12 17.5h.01"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  card: '<rect x="3" y="5.5" width="18" height="13" rx="2"/><path d="M3 10h18M7 15h4"/>',
  trend: '<path d="M3 17l6-6 4 4 8-8M15 7h6v6"/>'
};

function icon(name, size = 18) {
  return `<svg class="ic" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICONS[name] || ''}</svg>`;
}

function menu(user) {
  if (!user) return [];
  switch (user.role) {
    case 'admin': return [
      { section: 'Overview' },
      { href: '/admin', label: 'Dashboard', icon: 'home' },
      { section: 'Governance' },
      { href: '/admin/approvals', label: 'Business approvals', icon: 'check' },
      { href: '/admin/businesses', label: 'Businesses', icon: 'store' },
      { href: '/admin/customers', label: 'Customers & blacklist', icon: 'users' },
      { href: '/admin/vouchers', label: 'Vouchers', icon: 'ticket' },
      ...(user.isSuper ? [{ href: '/admin/admins', label: 'Admins', icon: 'shield' }] : []),
      { href: '/admin/zones', label: 'Zones & fees', icon: 'map' },
      { section: 'Insights' },
      { href: '/admin/insights/zones', label: 'Zone comparison', icon: 'chart' },
      { href: '/admin/insights/revenue', label: 'Revenue of a day', icon: 'coins' },
      { href: '/admin/insights/riders', label: 'Riders', icon: 'bike' },
      { href: '/admin/insights/market', label: 'Market', icon: 'trend' }
    ];
    case 'partner': return [
      { href: '/partner', label: 'My business', icon: 'store' },
      { href: '/partner/products', label: 'My products', icon: 'box' },
      { href: '/partner/performance', label: 'Performance', icon: 'chart' }
    ];
    case 'rider': return [
      { href: '/rider', label: 'My deliveries', icon: 'bike' },
      { href: '/rider/performance', label: 'My performance', icon: 'chart' }
    ];
    case 'customer': return [
      { href: '/customer', label: 'Home', icon: 'home' },
      { href: '/customer/browse', label: 'Browse businesses', icon: 'search' },
      { href: '/customer/cart', label: 'My cart', icon: 'cart' },
      { href: '/customer/orders', label: 'My orders', icon: 'receipt' },
      { href: '/customer/favorites', label: 'Favorites', icon: 'heart' },
      { href: '/customer/addresses', label: 'Addresses & cards', icon: 'pin' }
    ];
    default: return [];
  }
}

// The menu item that matches the current page (the longest matching link wins).
function activeHref(items, path) {
  // A business page belongs to browsing.
  if (path.startsWith('/customer/business/')) path = '/customer/browse';
  let best = null;
  for (const it of items) {
    if (!it.href) continue;
    if (path === it.href || path.startsWith(it.href + '/')) {
      if (!best || it.href.length > best.length) best = it.href;
    }
  }
  return best;
}

module.exports = { icon, menu, activeHref };
