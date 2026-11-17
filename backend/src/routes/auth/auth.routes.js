const express = require('express');
const AuthController = require('../../controllers/auth/auth.controller');
const AuthMiddleware = require('../../middleware/auth/auth.middleware');

const router = express.Router();

router.post('/login', AuthController.login);
router.get('/me', AuthMiddleware.authenticate, AuthController.me);
router.post('/logout', AuthMiddleware.authenticate, AuthController.logout);

module.exports = router;
