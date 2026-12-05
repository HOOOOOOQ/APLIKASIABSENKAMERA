'use strict';

/** Format respons sukses standar: { success: true, data }. */
function sendSuccess(res, data = null, statusCode = 200) {
  return res.status(statusCode).json({ success: true, data });
}

module.exports = { sendSuccess };
