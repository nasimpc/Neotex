const jwt = require('jsonwebtoken');
const User = require('../models/user');
const { JWT_SECRET_KEY } = process.env;

//  Middleware for verifying JWT and attaching user to the request
async function authenticate(req, res, next) {
    const authHeader = req.get('Authorization');

    if (!authHeader) {
        return res.status(401).json({ success: false, message: 'No token provided' });
    }

    try {
        const decodedToken = jwt.verify(authHeader, JWT_SECRET_KEY);
        const currentUser = await User.findByPk(decodedToken.userId);

        if (!currentUser) {
            return res.status(404).json({ success: false, message: 'User not found' });
        }

        req.user = currentUser;
        next();
    } catch (error) {
        console.error('Authentication failed:', error.message);
        return res.status(401).json({ success: false, message: 'Invalid or expired token' });
    }
}

module.exports = { authenticate };
