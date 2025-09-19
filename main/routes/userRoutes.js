const express = require('express');
const router = express.Router();

const userController = require('../controllers/userController');
const userAuthentication = require('../middleware/authentication');

// Auth routes
router.post('/signin', userController.login);

// User management routes
router.post('/add-user', userController.addUser);

router.get('/', userController.getMainpage);

module.exports = router;