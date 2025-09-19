async function loginPage(e) {
    document.getElementById('loginDiv').className = "card bg-info-subtle m-lg-5";
    document.getElementById('signupDiv').className = "card bg-info-subtle m-lg-5 collapse";
}
async function signupPage(e) {
    document.getElementById('signupDiv').className = "card bg-info-subtle m-lg-5";
    document.getElementById('loginDiv').className = "card bg-info-subtle m-lg-5 collapse";
}


document.getElementById('signup_form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const { name, email, password } = e.target.elements;
    const obj = {
        name: name.value.trim(),
        email: email.value.trim(),
        password: password.value
    };

    try {
        const res = await axios.post(`user/add-user`, obj);
        localStorage.setItem('token', res.data.token);
        e.target.reset();
        alert(res.data.message);
        window.location.href = "user";
    } catch (err) {
        alert(err.response?.data?.message || "Signup failed.");
    }
});

document.getElementById('login_form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const { email, password } = e.target.elements;
    const obj = {
        email: email.value.trim(),
        password: password.value
    };

    try {
        const response = await axios.post(`user/signin`, obj);
        if (response.status === 200) {
            localStorage.setItem('token', response.data.token);
            e.target.reset();
            alert(response.data.message);
            window.location.href = "user";
        }
    } catch (err) {
        alert(err.response?.data?.message || "Login failed.");
    }
});

document.getElementById('forgotpassword_form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const email = e.target.elements.forgetEmail.value.trim();
    try {
        await axios.post('../password/forgotpassword', { email });
        alert("Reset link sent.");
        e.target.reset();
    } catch (err) {
        alert("Failed to send reset link.");
        console.log(err);
    }
});
