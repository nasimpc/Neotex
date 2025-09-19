const User = require('../models/user');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');

const secretKey = process.env.JWT_SECRET_KEY;

// Serve the homepage
exports.getMainpage = (req, res) => {
    res.sendFile('main.html', { root: 'views' });
};

// Helper function to validate inputs
function isInvalid(input) {
    return !input || input.trim().length === 0;
}

// Helper function to generate JWT
function generateAccessToken(userId, name) {
    return jwt.sign({ userId, name }, secretKey);
}

// Controller to create a new user
exports.addUser = async (req, res) => {
    try {
        const { name, email, password } = req.body;

        if (isInvalid(name) || isInvalid(email) || isInvalid(password)) {
            return res.status(400).json({ error: 'Name, email, or password is missing' });
        }

        const existingUser = await User.findOne({ where: { email } });
        if (existingUser) {
            return res.status(409).json({ error: 'User already exists with this email' });
        }

        const hashedPassword = await bcrypt.hash(password, 10);
        const newUser = await User.create({ name, email, password: hashedPassword });

        const token = generateAccessToken(newUser.id, newUser.name);
        return res.status(201).json({ message: 'User created successfully', token });

    } catch (err) {
        console.error('Add user error:', err);
        return res.status(500).json({ error: 'Internal server error' });
    }
};

// Controller to log in a user
exports.login = async (req, res) => {
    try {
        const { email, password } = req.body;

        if (isInvalid(email) || isInvalid(password)) {
            return res.status(400).json({ success: false, message: 'Email or password is missing' });
        }

        const user = await User.findOne({ where: { email } });
        if (!user) {
            return res.status(404).json({ success: false, message: 'User not found' });
        }

        const match = await bcrypt.compare(password, user.password);
        if (!match) {
            return res.status(401).json({ success: false, message: 'Password is incorrect' });
        }

        const token = generateAccessToken(user.id, user.name);
        return res.status(200).json({ success: true, message: 'Login successful', token });

    } catch (err) {
        console.error('Login error:', err);
        return res.status(500).json({ success: false, error: 'Internal server error' });
    }
};

