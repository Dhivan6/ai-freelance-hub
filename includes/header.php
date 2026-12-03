<?php
if (session_status() == PHP_SESSION_NONE) {
    session_start();
}
?>

<html lang="en">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <title>AI Freelance Hub</title>
        <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.0/dist/css/bootstrap.min.css" rel="stylesheet">
        <link rel="stylesheet" href="/ai_freelance/assets/css/style.css">
</head>
<body>
    <nav class="navbar navbar-expand-lg navbar-dark bg-dark">
        <div class="container">
            <a class="navbar-brand" href="/ai_freelance/index.php">AI Freelance Hub</a>
            <div class="ms-auto">
                <?php if (isset($_SESSION['user_id'])) { ?>
                <span class="text-white me-2">Hi, <?php echo $_SESSION['full_name']; ?></span>
                <a class="btn btn-outline-light btn-sm" href="/ai_freelance/auth/logout.php">Logout</a>
                <?php } else { ?>
                <a class="btn btn-outline-light btn-sm" href="/ai_freelance/auth/login.php">Login</a>
                <a class="btn btn-primary btn-sm" href="/ai_freelance/auth/register.php">Register</a>
                <?php } ?>
            </div>
        </div>
    </nav>
    <div class="container mt-4">