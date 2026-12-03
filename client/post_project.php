<?php
session_start();

if (!isset($_SESSION['user_id']) && $_SESSION['role'] != "client"){
    heaader("Location: ../auth/login.php");
    exit;

} 

include '../config/db.php';

$message = "";

if (isset($_POST['post'])){
    $title = $_POST['title'];
    $description = $_POST['description'];
    $budget = $_POST['budget'];
    $client_id = $_SESSION['user_id'];

    if ($title == "" || $budget == ""){
        $message = "Please enter a title and a budget.";
    } else if ($budget <= 0){
        $message = "Budget must be more than 0.";
    } else{

        $stmt = $conn->prepare("INSERT INTO project (client_id, title, description, budget)VALUES (?, ?, ?, ?)");
        $stmt->bind_param("issd", $client_id, $title, $description, $budget);
        if ($stmt->execute()){
            $message = "Project posted successfully.";
        } else{
            $message = "Something went wrong. Please try again.";
        }
    }


}

include '../includes/header.php';
?>

<h2>Post a new project</h2>
<p><?php echo $message; ?></p>

<form method="post">
    <div class="mb-3">
        <label>Project Title</label>
        <input type="text" name="title" class="form-control">
    </div>

    <div class="mb-3">
        <label>Description</label>
        <textarea name="description" class="form-control" rows="4"></textarea>
    </div>

    <div class="mb-3">
        <label>Budget</label>
        <input type="number" name="budget" class="form-control" step="0.01" class="form-control">
    </div>
    <button type="submit" name="post" class="btn btn-primary">Post Project</button>
</form>

<?php include '../includes/footer.php'; ?>