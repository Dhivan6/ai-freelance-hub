<?php

$serverName = "LAPTOP-CQ87L5GH\\SQLEXPRESS";
$options = [
    "Database" => "AIFreelanceDB",
    "TrustServerCertificate" => true
    "CharacterSet" => "UTF-8"
];
$conn = sqlsrv_connect($serverName, $options);
if ($conn === false) {
    die("Database conncetion failed.");
}

?>