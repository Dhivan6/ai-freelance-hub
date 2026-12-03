<?php
session_start();

if (!isset($_SESSION['user_id'])){
    header("Location: ../auth/login.php");
    exit;
}

include '../includes/header.php';
?>

<h2>Freelancer Dashboard</h2>
<p>Welcome, <?php echo $_SESSION['full_name']; ?>!</p>
<a href="browse_projects.php" class="btn btn-primary">Browse Projects</a>
<?php include '../includes/footer.php'; ?>