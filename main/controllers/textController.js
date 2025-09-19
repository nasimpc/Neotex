const Database = require('../models/database');
const User = require('../models/user');
const axios = require('axios');

const emojiMap = {
    0: "😢",
    1: "😊",
    2: "😍",
    3: "😠",
    4: "😱",
    5: "😲"
};

const emojify = async (req, res) => {
    try {
        const { user } = req;
        const { text } = req.body;

        if (!text) {
            return res.status(400).json({ message: 'Text is required' });
        }

        const emojiServiceUrl = process.env.EMOJI_SERVICE_URL || 'http://localhost:3001';
        // Call Emoji service API for emoji prediction
        const response = await axios.post(`${emojiServiceUrl}/emojify`, { text });

        const predictedEmoji = emojiMap[Number(response.data.prediction)];
        const finalText = text + predictedEmoji;

        // Save to database
        const savedText = await user.createDatabase({
            userId: user.id,
            text: finalText
        });

        res.status(201).json({ prediction: savedText });
    } catch (error) {
        console.error('Emojify Error:', error.message);
        res.status(500).json({ message: 'Prediction failed' });
    }
};

const sentiment = async (req, res) => {
    try {
        const { text } = req.body;
        if (!text) {
            return res.status(400).json({ message: 'Text is required' });
        }
        const sentimentServiceUrl = process.env.SENTIMENT_SERVICE_URL || 'http://localhost:8080';
        const response = await axios.post(
            `${sentimentServiceUrl}/predict`,
            JSON.stringify(text),
            {
                headers: { 'Content-Type': 'application/json' }
            }
        );
        res.status(200).json({ sentiment: response.data });
    } catch (error) {
        console.error('Sentiment Error:', error.message);
        res.status(500).json({ message: 'Prediction failed' });
    }
};


const getTexts = async (req, res) => {
    try {
        const userId = req.user?.id;

        const user = await User.findByPk(userId);
        if (!user) return res.status(404).json({ message: 'User not found' });

        const texts = await user.getDatabases();
        res.status(200).json({ allTexts: texts });
    } catch (err) {
        console.error('GetTexts Error:', err.message);
        res.status(500).json({ message: 'Failed to retrieve texts' });
    }
};

// DELETE /texts/:id
const deleteText = async (req, res) => {
    try {
        const { id } = req.params;

        const deletedCount = await Database.destroy({ where: { id } });

        if (deletedCount === 0) {
            return res.status(404).json({ message: 'Text not found' });
        }

        res.status(200).json({ message: 'Successfully deleted' });
    } catch (err) {
        console.error('DeleteText Error:', err.message);
        res.status(500).json({ message: 'Failed to delete text' });
    }
};

module.exports = {
    emojify,
    sentiment,
    getTexts,
    deleteText
};
