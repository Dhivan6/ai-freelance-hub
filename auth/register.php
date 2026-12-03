<?php
include '../config/db.php';
$message = "";

if ($_SERVER["REQUEST_METHOD"] === "POST"){
    $name = trim($_POST["full_name"]);
    $email = trim($_POST["email"]);
    $password = trim($_POST["password"]);
    $role = trim($_POST["role"]);

    if ($name == "" || $email == "" || $password == "") {
        $message = "Please fill in all fields.";
    } else if (strlen($password)< 6){
        $message = "Password must be at least 6 characters.";
    } else {

    $hashed = password_hash($password, PASSWORD_DEFAULT);

    $stmt = $conn->prepare("INSERT INTO users (full_name, email, password_hash, role) VALUES (?, ?, ?, ?)");
    $stmt->bind_param("ssss", $name, $email, $hashed, $role);

    if ($stmt->execute()) {
        $message = "Registration successful. You can login now.";
    } else {
        $message = "This email is already registered.";
    }
}

}

include '../includes/header.php';
?>

<h2>Create an Account</h2>

<!--Show the message if there is one-->
<p><?php echo $message; ?></p>

<form method="POST">
    <div class="mb-3">
        <label>Full name</label>
        <input type="text" name="full_name" class="form-control">
    </div>

    <div class="mb-3">
        <label>Email</label>
        <input type="email" name="email" class="form-control">
    </div>

    <div class="mb-3">
        <label>Password</label>
        <input type="password" name="password" class="form-control">
    </div>

    <div class="mb-3">
        <label>Role</label>
        <select name="role" class="form-control">
            <option value="freelancer">Freelancer</option>
            <option value="client">Client</option>
        </select>
    </div>

    <button type="submit" name="register" class="btn btn-primary">Register</button>
</form>

<?php include '../includes/footer.php'; ?>
