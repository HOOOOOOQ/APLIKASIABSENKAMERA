'use strict';

const nodemailer = require('nodemailer');
const env = require('../config/env');
const logger = require('../config/logger');

let transporter = null;

function getTransporter() {
  if (transporter) return transporter;
  if (!env.SMTP_HOST) return null;
  transporter = nodemailer.createTransport({
    host: env.SMTP_HOST,
    port: env.SMTP_PORT,
    secure: env.SMTP_SECURE === 'true',
    auth: env.SMTP_USER ? { user: env.SMTP_USER, pass: env.SMTP_PASS } : undefined,
  });
  return transporter;
}

/**
 * Mengirim email. Bila SMTP tidak dikonfigurasi (development), isi email
 * dicetak ke log dan fungsi mengembalikan { delivered: false }.
 */
async function sendMail({ to, subject, html, text }) {
  const mailer = getTransporter();
  if (!mailer) {
    logger.warn(`[MAIL-DEV] Kepada: ${to}\nSubjek: ${subject}\n${text || html}`);
    return { delivered: false, dev: true };
  }
  await mailer.sendMail({ from: env.SMTP_FROM, to, subject, html, text });
  return { delivered: true, dev: false };
}

module.exports = { sendMail };
