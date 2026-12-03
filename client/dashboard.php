<?php
session_start();

if (!isset($_SESSION['user_id'])){
    header("Location: ../auth/login.php");
    exit;
}

include '../includes/header.php';
?>

<h2>Client Dashboard</h2>
<p>Welcome, <?php echo $_SESSION['full_name']; ?>!</p>

<a href="post_project.php" class="btn btn-primary">Post a New Project</a>
<?php include '../includes/footer.php'; ?>