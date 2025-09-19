const token = localStorage.getItem('token');
const historyContainer = document.getElementById('history');
const neotex_form = document.getElementById('neotex_form');
const sentiment_form = document.getElementById('sentiment_form');
const body = document.getElementById('main-body');

neotex_form.addEventListener('submit', async (e) => {
    e.preventDefault();

    const text = e.target.text.value.trim();
    if (!text) return;

    try {
        const { data } = await axios.post('../text/emojify', { text }, {
            headers: { Authorization: token }
        });

        neotex_form.reset();
        showNewTextOnScreen(data.prediction);
    } catch (err) {
        console.error('Failed to emojify:', err.message);
        alert('Failed to process your request.');
    }
});

sentiment_form.addEventListener('submit', async (e) => {
    e.preventDefault();

    const text = e.target.text.value.trim();
    if (!text) return;

    try {

        const { data } = await axios.post('../text/sentiment', { text });
        neotex_form.reset();
        document.getElementById('sentiment_text').value = data.sentiment;

    } catch (err) {
        console.error('Failed to emojify:', err.message);
        alert('Failed to process your request.');
    }
});

window.addEventListener('DOMContentLoaded', async () => {
    try {
        const res = await axios.get('../text/get-texts', {
            headers: { Authorization: token }
        });

        res.data.allTexts.forEach(showNewTextOnScreen);
    } catch (err) {
        console.error('Failed to load history:', err.message);
    }
});

function showNewTextOnScreen(obj) {
    const cardCol = document.createElement('div');
    cardCol.className = 'w-100';
    cardCol.style.maxWidth = '600px';

    cardCol.innerHTML = `
    <div class="card bg-info-subtle">
      <div class="card-body d-flex justify-content-between align-items-start" id="${obj.id}">
        <span>${obj.text}</span>
        <button class="btn btn-sm btn-danger delete-btn ms-3">X</button>
      </div>
    </div>`;

    historyContainer.prepend(cardCol);
}


body.addEventListener('click', async (e) => {
    if (e.target.classList.contains('delete-btn')) {
        const cardBody = e.target.closest('.card-body');
        const id = cardBody.id;

        if (confirm('Are you sure you want to delete this text?')) {
            try {
                await axios.delete(`../text/delete-text/${id}`, {
                    headers: { Authorization: token }
                });
                cardBody.parentElement.parentElement.remove(); // remove .col -> .card -> .card-body
            } catch (err) {
                console.error('Delete failed:', err.message);
                alert('Could not delete this text.');
            }
        }
    }
});

document.getElementById('logoutBtn').addEventListener('click', function () {
    // Example: remove token from localStorage/sessionStorage
    localStorage.removeItem('authToken');
    sessionStorage.removeItem('authToken');

    // Redirect to login page (change URL to your login route)
    window.location.href = '/';
});