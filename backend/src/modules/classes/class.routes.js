'use strict';

const express = require('express');

const Class = require('./class.model');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');

const router = express.Router();

/** Daftar kelas aktif — dipakai saat onboarding akun (tanpa autentikasi). */
router.get(
  '/',
  asyncHandler(async (req, res) => {
    const classes = await Class.find({ isActive: true }).sort({ name: 1 });
    return sendSuccess(res, { classes: classes.map((item) => item.toPublicJSON()) });
  }),
);

module.exports = router;
