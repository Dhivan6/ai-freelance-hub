<?php
$conn = new mysqli("localhost", "root", "", "ai_freelance_db");
if ($conn->connect_error) {
    die("Connection failed: " . $conn->connect_error);
}
?>