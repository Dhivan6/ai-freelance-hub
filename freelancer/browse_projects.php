<?php
session_start();

if(!isset($_SESSION['user_id']) || $_SESSION['role'] != "freelancer"){
    header ("Location: ../auth/login.php");
    exit;
}

include '../config/db.php';
$sql = "SELECT project.project_id, project.title, project.description, project.budget, users.full_name AS client_name 
        FROM project 
        JOIN users ON project.client_id = users.user_id
        WHERE project.status = 'Open'";
$result = $conn->query($sql);


include '../includes/header.php';
?>

<h2>Available Projects</h2>

<table class="table table-striped">
    <tr>
        <th>Title</th>
        <th>Description</th>
        <th>Budget</th>
        <th>Client</th>
        <th>Action</th>
    </tr>
    <?php while($row = $result->fetch_assoc()) {?>
        <tr>
            <td><?php echo $row['title']; ?></td>
            <td><?php echo $row['description']; ?></td>
            <td><?php echo $row['budget']; ?></td>
            <td><?php echo $row['client_name']; ?></td>
            <td><a href="submit_proposal.php?id=<?php echo $row['project_id'];?>" class="btn btn-primary btn-sm">Submit Proposal</a></td>
            </tr>
            <?php } ?>
            </table>
<?php include '../includes/footer.php'; ?>