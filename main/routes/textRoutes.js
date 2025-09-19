const express = require('express');
const router = express.Router();

const textController = require('../controllers/textController');
const userAuthentication = require('../middleware/authentication');

router.post('/emojify', userAuthentication.authenticate, textController.emojify);
router.post('/sentiment', textController.sentiment);
router.get('/get-texts', userAuthentication.authenticate, textController.getTexts);
router.delete('/delete-text/:id', userAuthentication.authenticate, textController.deleteText);

module.exports = router;