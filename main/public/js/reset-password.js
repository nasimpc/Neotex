(function () {
  const form = document.getElementById('reset_form');
  const msg = document.getElementById('reset_message');

  const params = new URLSearchParams(window.location.search);
  const token = params.get('token');

  function setMessage(text, isError = false) {
    msg.textContent = text;
    msg.className = isError ? 'text-danger' : 'text-success';
  }

  if (!token) {
    setMessage('Missing or invalid reset token.', true);
    form.querySelector('button[type="submit"]').disabled = true;
    return;
  }

  form.addEventListener('submit', async (e) => {
    e.preventDefault();
    const { password, confirm } = e.target.elements;

    if (password.value.length < 6) {
      setMessage('Password must be at least 6 characters.', true);
      return;
    }
    if (password.value !== confirm.value) {
      setMessage('Passwords do not match.', true);
      return;
    }

    try {
      const payload = { token, password: password.value };
      const res = await axios.post('../password/reset', payload);
      if (res.status >= 200 && res.status < 300) {
        setMessage('Password updated. You can now log in.');
        setTimeout(() => {
          window.location.href = '/';
        }, 1200);
      }
    } catch (err) {
      console.error(err);
      const m = err.response?.data?.error || 'Failed to reset password.';
      setMessage(m, true);
    }
  });
})();
