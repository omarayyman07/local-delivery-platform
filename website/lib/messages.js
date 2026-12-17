// Turns the return code of a Milestone 2 procedure into the message the user sees
// (Milestone 3, Table 3.1): it names the problem in the user's words and says how to fix it.
// The website never shows a raw SQL error or a bare error code.

const GENERIC = {
  '-1': 'Some of the information is missing or not valid. Check the form and try again.',
  '-2': 'This already exists. Use a different value.',
  '-3': 'You are not allowed to do this with your account.',
  '-4': 'This cannot be done right now because of its current status. Refresh the page and check it.',
  '-5': 'This business does not deliver to your active address. Change your active address or choose another business.',
  '-6': 'You can order at most 10 of one product. Lower the quantity.',
  '-7': 'The payment cannot be made. Choose another payment method.',
  '-8': 'No rider is available in your zone right now. Try again in a few minutes.',
  '-9': 'There is nothing to process yet.'
};

const ACCOUNT_INVALID =
  'Some details are not valid. First name, last name, username, password and email are required, ' +
  'the phone must be exactly 11 digits and the date of birth cannot be in the future. Fix them and try again.';
const ACCOUNT_DUPLICATE = 'This username or email is already registered. Choose another one, or log in instead.';

// ok: the success message (a string or a function of the values passed by the page).
const ACTIONS = {
  Customer_Register: { ok: v => `Welcome, ${v.name}! Your customer account is ready. Log in to start ordering.`, '-1': ACCOUNT_INVALID, '-2': ACCOUNT_DUPLICATE },
  Partner_Register: { ok: v => `Welcome, ${v.name}! Your partner account is ready. Log in and register your business.`, '-1': ACCOUNT_INVALID, '-2': ACCOUNT_DUPLICATE },
  Rider_Register: {
    ok: v => `Welcome, ${v.name}! Your rider account is ready. Log in and switch yourself to available.`,
    '-1': ACCOUNT_INVALID + ' Vehicle type, plate number, license number and zone are also required.',
    '-2': 'This username, email, plate number or license number is already registered. Check them or log in instead.'
  },
  Change_Password: {
    ok: 'Your password was changed. Use the new one next time you log in.',
    '-1': 'The password was not changed: the current password is wrong, the two new passwords do not match, or the new password is the same as the current one.'
  },
  Create_Admin: {
    ok: v => `The admin ${v.name} was created as ${v.role}${v.zone ? ' for ' + v.zone : ''}.`,
    '-1': 'Check the admin details: a Zone Admin needs a zone and a Super Admin must not have one. ' + ACCOUNT_INVALID,
    '-2': ACCOUNT_DUPLICATE,
    '-3': 'Only a Super Admin can create admins.'
  },
  Approve_Business: {
    ok: v => `${v.name} is approved and now Active on the platform.`,
    '-1': 'This business could not be found. Refresh the page.',
    '-3': 'You can only review businesses in your own zone.',
    '-4': 'This business is no longer waiting for approval. Someone may have reviewed it already; refresh the page.'
  },
  Reject_Business: {
    ok: v => `${v.name} was rejected. The partner can correct the details and register again.`,
    '-1': 'This business could not be found. Refresh the page.',
    '-3': 'You can only review businesses in your own zone.',
    '-4': 'This business is no longer waiting for approval. Someone may have reviewed it already; refresh the page.'
  },
  Suspend_Business: {
    ok: v => `${v.name} is suspended. Its open orders were cancelled and refunded and its products are hidden.`,
    '-1': 'Write the reason for the suspension, then try again.',
    '-3': 'You can only suspend businesses in your own zone.',
    '-4': 'Only an Active business can be suspended. Refresh the page to see its current status.'
  },
  Reinstate_Business: {
    ok: v => `${v.name} is Active again. Its products stay hidden until the partner re-enables them.`,
    '-1': 'This business could not be found. Refresh the page.',
    '-3': 'Only a Super Admin can reinstate a business.',
    '-4': 'Only a Suspended business can be reinstated. Refresh the page to see its current status.'
  },
  Create_Zone: {
    ok: v => `The zone ${v.name} was created with a delivery fee of EGP ${v.fee}.`,
    '-1': 'Enter a zone name and a delivery fee of 0 or more.',
    '-2': 'A zone with this name already exists. Choose another name.',
    '-3': 'Only a Super Admin can create zones.'
  },
  Update_Zone_Fee: {
    ok: v => `The delivery fee of ${v.name} is now EGP ${v.fee}. New orders use it right away.`,
    '-1': 'Enter a delivery fee of 0 or more.',
    '-3': 'Only a Super Admin can change delivery fees.'
  },
  Assign_Admin_Zone: {
    ok: v => `${v.name} now manages ${v.zone}.`,
    '-1': 'Choose a Zone Admin and a zone. Super Admins do not have a zone.',
    '-3': 'Only a Super Admin can assign admins to zones.'
  },
  Issue_Voucher: {
    ok: v => `The voucher ${v.code} was issued to ${v.name}.`,
    '-1': 'Check the voucher: a promo code, an amount above 0 (a percentage must be between 1 and 100) and an expiry date from today on.',
    '-2': 'This promo code already exists. Choose another code.',
    '-3': 'This customer is blacklisted, so they cannot receive vouchers.'
  },
  Blacklist_Customer: {
    ok: v => `${v.name} is blacklisted. Their open orders were cancelled and refunded and their unused vouchers removed.`,
    '-1': 'Write the reason for blacklisting this customer, then try again.',
    '-3': 'You can only blacklist customers who have an address in your zone.',
    '-4': 'This customer is already blacklisted.'
  },
  Lift_Customer_Blacklist: {
    ok: v => `The blacklist on ${v.name} was lifted. Their account is Active again.`,
    '-3': 'Only the admin who blacklisted this customer can lift it.',
    '-4': 'This customer is not blacklisted any more. Refresh the page.'
  },
  Register_Business: {
    ok: v => `${v.name} was sent for approval. An admin of the zone will review it soon.`,
    '-1': 'Check the business details: a name, a zone, opening and closing hours, a delivery time above 0 minutes, an 11-digit phone, and the cuisine type and food category (restaurant) or the pharmacy type (pharmacy).',
    '-2': 'You already have a business. You can register again only if it was rejected.',
    '-3': 'Only partners can register a business.'
  },
  Update_Business_Info: {
    ok: 'Your business information was updated.',
    '-1': 'The phone number must be exactly 11 digits.',
    '-2': 'This phone number is already saved for your business.'
  },
  Upsert_Product: {
    ok: v => (v.isNew ? `${v.name} was added to your products.` : `${v.name} was updated.`),
    '-1': 'Check the product: a name, a category and a price above 0 are required, and the current discount cannot be more than half of the new price.',
    '-3': 'This product belongs to another business.',
    '-4': 'Your business is suspended, so products cannot be changed until an admin reinstates it.'
  },
  Toggle_Product_Status: {
    ok: v => `${v.name} is now ${v.available ? 'available' : 'hidden from customers'}.`,
    '-1': 'This product could not be found. Refresh the page.',
    '-4': 'Your business is suspended, so products cannot be made available until an admin reinstates it.'
  },
  Set_Product_Promotion: {
    ok: v => (Number(v.discount) > 0 ? `${v.name} now has a discount of EGP ${v.discount}.` : `The discount on ${v.name} was removed.`),
    '-1': 'The discount must be between 0 and 50% of the price. Enter a smaller amount.'
  },
  Add_Customer_Address: {
    ok: 'The address was added and is now your active address.',
    '-1': 'Write a description of the address and choose its zone.'
  },
  Update_Delete_Customer_Address: {
    ok: v => (v.deleted ? 'The address was deleted.' : 'The address was updated.'),
    '-1': 'Write a description of the address and choose its zone.',
    '-3': 'This address is not yours.',
    '-4': 'This address cannot be changed now: an order to it is still on its way, or (when deleting) one of your carts uses it.'
  },
  Change_Active_Address: {
    ok: 'Your active address was changed. New carts and orders will use it.',
    '-3': 'This address is not yours.'
  },
  Add_Card: {
    ok: v => `The card ending in ${v.last4} was saved.`,
    '-1': 'Enter a 16-digit card number, the name on the card and an expiry date that has not passed.',
    '-2': 'This card is already saved.'
  },
  Create_Cart: {
    ok: 'Your cart is ready. Browse businesses and add products.',
    '-1': 'You have no active address. Add an address first.',
    '-2': 'Your active address already has a cart. Keep using that cart.',
    '-3': 'Your account is blacklisted, so you cannot create a cart. Contact support.'
  },
  Add_To_Cart: {
    ok: v => `${v.name} was added to your cart.`,
    '-1': 'Choose a quantity of at least 1.',
    '-4': 'This product cannot be added now: it is unavailable, its business is not active, or your cart belongs to an address that is not active.',
    '-5': 'This business does not deliver to your active address. Change your active address or choose another business.',
    '-6': 'You can have at most 10 of one product in your cart. Lower the quantity.'
  },
  Remove_From_Cart: {
    ok: v => `${v.name} was removed from your cart.`,
    '-1': 'This product is not in your cart any more. Refresh the page.',
    '-4': 'This cart cannot be changed: it was checked out or it belongs to an address that is not active.'
  },
  Checkout_Cart: {
    ok: v => `Your order #${v.order} was placed. Track it in My orders.`,
    '-1': 'Choose a payment method. If you use a voucher, make sure it has not expired.',
    '-3': 'You cannot check out: your account is blacklisted or the voucher is not yours. Contact support or remove the voucher.',
    '-4': 'The cart cannot be checked out right now: a product or business is unavailable or closed at this hour, the voucher was already used, or the cart belongs to an address that is not active. Review your cart and try again.',
    '-5': 'Some products come from businesses outside the zone of your active address. Remove them or change your active address.',
    '-7': 'The payment cannot be made: your wallet balance is not enough, or the card is missing or expired. Choose Cash or another card.',
    '-8': 'No rider is available in your zone right now. Try again in a few minutes.',
    '-9': 'Your cart is empty. Add products before checking out.'
  },
  Cancel_Order: {
    ok: v => `Order #${v.order} was cancelled.${v.refund ? ' ' + v.refund : ''}`,
    '-1': 'This order could not be found. Refresh the page.',
    '-4': 'This order cannot be cancelled because it is already cancelled or a part of it was already picked up.'
  },
  Reorder: {
    ok: v => `The available products of order #${v.order} were copied into a new cart for ${v.address}, which is now your active address. Review the cart and check out.`,
    '-1': 'This order could not be found. Refresh the page.',
    '-2': 'This address already has an open cart. Check it out or empty it first, then reorder.',
    '-3': 'You cannot reorder: your account is blacklisted or the address is not yours.',
    '-5': 'This address is in a different zone from the original order. Choose an address in the same zone.',
    '-9': 'None of the products of this order are available any more, so there is nothing to reorder.'
  },
  Submit_Feedback: {
    ok: v => `Thank you! Your review of ${v.name} was posted.`,
    '-1': 'Write a headline and choose a rating from 1 to 5 stars.',
    '-2': 'You already reviewed this part of the order.',
    '-4': 'You can review a part of an order only after it is delivered.'
  },
  Rate_Rider: {
    ok: v => `Thank you! You rated ${v.name} ${v.stars} star${v.stars === 1 ? '' : 's'}.`,
    '-1': 'Choose a rating from 1 to 5 stars.',
    '-2': 'You already rated the rider of this delivery.',
    '-4': 'You can rate the rider only after the delivery is completed.'
  },
  Toggle_Favorite: {
    ok: v => (v.added ? `${v.name} was added to your favorites.` : `${v.name} was removed from your favorites.`),
    '-1': 'This item could not be found. Refresh the page.'
  },
  Set_Rider_Availability: {
    ok: v => (v.available ? 'You are now available. New deliveries in your zone can be assigned to you.' : 'You are now unavailable. No new deliveries will be assigned to you.'),
    '-1': 'Choose available or unavailable.',
    '-3': 'Only riders can change their availability.'
  },
  Mark_Picked_Up: {
    ok: v => `Delivery #${v.delivery} is picked up. Head to ${v.address}.`,
    '-1': 'This delivery could not be found. Refresh the page.',
    '-4': 'This delivery is not waiting for pickup any more. Refresh the page.'
  },
  Mark_Delivered: {
    ok: v => `Delivery #${v.delivery} is delivered. Well done!`,
    '-1': 'This delivery could not be found. Refresh the page.',
    '-4': 'Mark the delivery as picked up before marking it delivered.'
  }
};

function explain(action, code, values = {}) {
  const table = ACTIONS[action] || {};
  if (code === 0) {
    const ok = table.ok;
    return { ok: true, text: typeof ok === 'function' ? ok(values) : ok || 'Done.' };
  }
  const key = String(code);
  return { ok: false, text: table[key] || GENERIC[key] || 'Something went wrong. Please try again.' };
}

module.exports = { explain };
