'use strict';

const express = require('express');

const userService = require('./user.service');
const asyncHandler = require('../../utils/asyncHandler');
const { sendSuccess } = require('../../utils/response');
const { requireAuth } = require('../../middlewares/auth');
const { validate } = require('../../middlewares/validate');
const { onboardingSchema } = require('./user.validation');

const router = express.Router();

router.post(
  '/onboarding',
  requireAuth,
  validate(onboardingSchema),
  asyncHandler(async (req, res) => {
    const user = await userService.submitOnboarding(req.user, req.body);
    return sendSuccess(res, { user: user.toPublicJSON() });
  }),
);

module.exports = router;
