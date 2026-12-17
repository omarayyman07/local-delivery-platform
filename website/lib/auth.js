// Pages of a user type open only for a signed-in user of that type (Milestone 3, 3.1 c).
const LOGIN = { admin: '/login/admin', partner: '/login/partner', rider: '/login/rider', customer: '/login/customer' };

function requireRole(role) {
  return (req, res, next) => {
    const user = req.session.user;
    if (!user) {
      req.session.flash = { type: 'info', text: 'Please log in to continue.' };
      return res.redirect(LOGIN[role]);
    }
    if (user.role !== role) {
      req.session.flash = { type: 'error', text: 'That page belongs to another type of account. You were taken back to your home page.' };
      return res.redirect('/' + user.role);
    }
    // Signed-in pages are never cached, so "Back" after logging out does not show private data.
    res.set('Cache-Control', 'no-store');
    next();
  };
}

// Admin pages that only a Super Admin may open; hidden from Zone Admins in the menu as well.
function requireSuperAdmin(req, res, next) {
  if (req.session.user && req.session.user.isSuper) return next();
  req.session.flash = { type: 'error', text: req.method === 'GET' ? 'Only a Super Admin can open that page.' : 'Only a Super Admin can do this.' };
  res.redirect('/admin');
}

module.exports = { requireRole, requireSuperAdmin };
