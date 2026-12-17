// Estimated arrival of the parts of an order that are still on the way (Milestone 3, 3.6 c).
// It uses only data the database already has:
//   - the business's expected_delivery_time: what the business promises from order to door;
//   - the zone's real average delivery time (ZoneDeliveryPerformance.avg_tracking_time):
//     how long riders in that zone really take from pickup to the door.
// Rules:
//   Picked up   -> arrival = pickup time + the zone's real average delivery time.
//   Not yet     -> arrival = the later of (order time + the business's promise)
//                  and (now + the zone's real average delivery time), because the rider
//                  still has to pick it up and ride to the customer.
// All times are "wall clock" Dates read with getUTC* (see lib/format.js).

const addMin = (d, m) => new Date(d.getTime() + Math.round(m) * 60000);

function partEta(part, orderDate, zoneAvg, now) {
  if (part.status === 'Delivered' || part.status === 'Cancelled') return null;
  const promise = Number(part.expected_delivery_time) || 30;
  const travel = zoneAvg !== null && zoneAvg !== undefined ? Math.max(1, Math.round(Number(zoneAvg))) : Math.max(5, Math.round(promise / 2));
  const travelWhy = zoneAvg !== null && zoneAvg !== undefined
    ? `riders in your zone take about ${travel} min from pickup to the door`
    : `about half of the business's ${promise}-minute promise for the ride`;
  let at, why;
  if (part.status === 'Picked Up' && part.picked_up_at) {
    at = addMin(part.picked_up_at, travel);
    why = `Picked up; ${travelWhy}.`;
  } else {
    const promised = addMin(orderDate, promise);
    const earliest = addMin(now, travel);
    if (promised >= earliest) {
      at = promised;
      why = `The business promises delivery within ${promise} min of your order.`;
    } else {
      at = earliest;
      why = `Waiting for pickup; ${travelWhy}.`;
    }
  }
  const left = Math.round((at - now) / 60000);
  // More than 10 minutes past the estimate: say so honestly instead of "any minute now".
  return { at, left, late: left < -10, why };
}

// Words for the time left: "in about 12 min", "any minute now", "running late".
function leftText(eta) {
  if (!eta) return '';
  if (eta.late) return 'running late';
  if (eta.left <= 1) return 'any minute now';
  if (eta.left < 60) return `in about ${eta.left} min`;
  const h = Math.floor(eta.left / 60), m = eta.left % 60;
  return `in about ${h} h ${m ? m + ' min' : ''}`.trim();
}

module.exports = { partEta, leftText };
