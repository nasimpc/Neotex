require('dotenv').config();
const express = require('express');
const sequelize = require('./util/database');

const app = express();

const PORT = process.env.PORT || 3000;

const User = require('./models/user');
const Database = require('./models/database');

// Import routes
const userRoutes = require('./routes/userRoutes');
const textRoutes = require('./routes/textRoutes');
const Databases = require('./models/database');

// Middleware
app.use(express.json());
app.use(express.static('public'));

// Database associations
User.hasMany(Database);
Databases.belongsTo(User, { constraints: true, onDelete: 'CASCADE' });

// Route handling
app.use('/text', textRoutes);
app.use('/user', userRoutes);
app.get('/', (req, res) => {
    res.sendFile('intro.html', { root: 'views' });
});

app.get('/reset-password', (req, res) => {
    res.sendFile('reset-password.html', { root: 'views' });
});


// Initializing server with DB sync
async function initiate() {
    try {
        await sequelize.sync();
        app.listen(PORT, () => {
            console.log(`Server is running at ${PORT}`);
        });
    } catch (error) {
        console.error('Failed to start server:', error);
        process.exit(1);
    }
}
initiate();
