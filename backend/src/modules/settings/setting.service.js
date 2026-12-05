'use strict';

const Setting = require('./setting.model');

/** Ambil pengaturan sekolah (dokumen dibuat dengan nilai default bila belum ada). */
async function getOrCreate() {
  let settings = await Setting.findOne({ key: 'school' });
  if (!settings) settings = await Setting.create({ key: 'school' });
  return settings;
}

module.exports = { getOrCreate };
