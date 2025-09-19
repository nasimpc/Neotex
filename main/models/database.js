const Sequelize = require('sequelize');

const sequelize = require('../util/database');
const Databases = sequelize.define('Databases', {
    id: {
        type: Sequelize.INTEGER,
        autoIncrement: true,
        allowNull: false,
        primaryKey: true
    },
    text: Sequelize.STRING,
})

module.exports = Databases;