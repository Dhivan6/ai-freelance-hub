-- Demo and test queries (run after the main script)
USE AIFreelanceDB;
GO

-- =====================================================================
-- SECTION 3 : DEMONSTRATION / TEST QUERIES  (screenshot these)
-- =====================================================================

-- Sample data screenshots (Section 2)
SELECT * FROM [User];
SELECT * FROM Freelancer;
SELECT * FROM Management;
SELECT * FROM Administration;
SELECT * FROM Client;
SELECT * FROM AI_Skill;
SELECT * FROM AI_Service;
SELECT * FROM Freelancer_Skill;
SELECT * FROM Service_Order;
SELECT * FROM Project;
SELECT * FROM Project_Requirement;
SELECT * FROM Proposal;
SELECT * FROM Assignment;
SELECT * FROM Payment;
SELECT * FROM Review;
GO

-- TRIGGER 1 + procedures: submit, then accept a proposal
DECLARE @pid INT, @prop INT, @asg INT;
EXEC dbo.sp_RegisterProject
     @client_id = 15, @project_title = 'X-ray Anomaly Segmentation',
     @project_description = 'Segment anomalies in chest X-rays.',
     @budget_min = 2200, @budget_max = 2600, @deadline = '2027-06-30',
     @new_project_id = @pid OUTPUT;
SELECT project_id, project_title, project_status FROM Project WHERE project_id = @pid;   -- Open

EXEC dbo.sp_SubmitProposal
     @project_id = @pid, @freelancer_id = 5, @proposed_amount = 2500,
     @estimated_duration = 30, @cover_letter = 'Segmentation specialist.',
     @new_proposal_id = @prop OUTPUT;
EXEC dbo.sp_SubmitProposal
     @project_id = @pid, @freelancer_id = 11, @proposed_amount = 2400,
     @estimated_duration = 35, @cover_letter = 'Strong imaging background.',
     @new_proposal_id = @prop OUTPUT;                       -- the second proposal (will be rejected)

SELECT proposal_id, project_id, freelancer_id, proposal_status FROM Proposal WHERE project_id = @pid;

DECLARE @winner INT = (SELECT proposal_id FROM Proposal WHERE project_id = @pid AND freelancer_id = 5);
EXEC dbo.sp_AssignFreelancer @proposal_id = @winner, @start_date = '2026-12-15', @assignment_id = @asg OUTPUT;

SELECT project_id, project_title, project_status FROM Project WHERE project_id = @pid;   -- Assigned
SELECT proposal_id, freelancer_id, proposal_status FROM Proposal WHERE project_id = @pid; -- Accepted / Rejected
SELECT @asg AS new_assignment_id;
GO

-- TRIGGER 2 demo: completing an assignment completes its project
SELECT p.project_id, p.project_title, p.project_status, a.assignment_status
FROM Assignment a JOIN Proposal pr ON pr.proposal_id = a.proposal_id
JOIN Project p ON p.project_id = pr.project_id
WHERE a.assignment_id IN (1, 6);                             -- Completed / In Progress
GO

-- TRIGGER 3 demo: payments and outstanding amount, overpayment blocked
SELECT assignment_id, agreed_amount,
       dbo.fn_AssignmentPaid(assignment_id)        AS paid,
       dbo.fn_AssignmentOutstanding(assignment_id) AS outstanding
FROM Assignment;
-- Expect an error (uncomment to test):
-- INSERT INTO Payment (assignment_id, amount, payment_date, payment_method, payment_status, transaction_reference)
-- VALUES (1, 500, '2026-06-01', 'PayPal', 'Completed', 'TXN-OVERPAY-TEST');
GO

-- TRIGGER 4 demo (expect an error: freelancer 9 did not work on assignment 1)
-- INSERT INTO Review (assignment_id, user_id, rating, review_comment) VALUES (1, 9, 5, 'Not allowed');

-- TRIGGERS 5-8 demo (expect an error: user 1 is already a freelancer)
-- INSERT INTO Client (user_id, client_type, country) VALUES (1, 'Individual', 'Sri Lanka');

-- UDF demos
SELECT dbo.fn_CalcPlatformFee(800)  AS fee_800,
       dbo.fn_CalcPlatformFee(2500) AS fee_2500,
       dbo.fn_CalcPlatformFee(4000) AS fee_4000;
SELECT f.user_id, u.full_name,
       dbo.fn_FreelancerAvgRating(f.user_id)     AS avg_rating,
       dbo.fn_FreelancerTotalEarnings(f.user_id) AS total_earned
FROM Freelancer f JOIN [User] u ON u.user_id = f.user_id;
GO

-- View demos
SELECT * FROM dbo.vw_FreelancerProjectSummary;
SELECT * FROM dbo.vw_ClientProjectSummary;
SELECT * FROM dbo.vw_ProjectPaymentSummary;
SELECT * FROM dbo.vw_AIServiceReport;
GO

-- Stored procedure demos
EXEC dbo.sp_GetFreelancersBySkill @skill_name = 'PyTorch', @min_proficiency = 'Advanced';
EXEC dbo.sp_GenerateRevenueReport @start_date = '2026-01-01', @end_date = '2026-12-31';
EXEC dbo.sp_GenerateFreelancerReport @freelancer_id = 2;
GO
