<?php
session_start();

include '../config/db.php';

$message = "";

if (isset($_POST['login'])){
    $email = $_POST['email'];
    $password = $_POST['password'];

    $stmt = $conn->prepare("SELECT user_id, full_name, password_hash, role FROM users WHERE email = ?");
    $stmt->bind_param("s", $email);
    $stmt->execute();
    $result = $stmt->get_result();
    $user = $result->fetch_assoc();

    if ($user && password_verify($password, $user['password_hash'])){
        $_SESSION['user_id'] = $user['user_id'];
        $_SESSION['full_name'] = $user['full_name'];
        $_SESSION['role'] = $user['role'];

        if ($user['role'] == "freelancer"){
            header("Location: ../freelancer/dashboard.php");
        } else if ($user['role'] == "client"){
            header("Location: ../client/dashboard.php");
        }else if($user['role'] == "admin"){
            header("Location: ../admin/dashboard.php");
        }else{
            header("Location: ../manager/dashboard.php");
        }
        exit;
    } else {
        $message = "Invalid email or password.";
    }
}

include '../includes/header.php';
?>

<h2>Login</h2>
<p><?php echo $message; ?></p>

<form method="POST">
    <div class="mb-3">
        <label>Email</label>
        <input type="email" name="email" class="form-control">
    </div>

    <div class="mb-3">
        <label>Password</label>
        <input type="password" name="password" class="form-control">
    </div>

    <button type="submit" name="login" class="btn btn-primary">Login</button>
    </form>
    <?php include '../includes/footer.php'; ?>  
    