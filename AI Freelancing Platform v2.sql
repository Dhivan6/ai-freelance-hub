

USE master;
GO
IF DB_ID('AIFreelanceDB') IS NOT NULL
BEGIN
    ALTER DATABASE AIFreelanceDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE AIFreelanceDB;
END
GO
CREATE DATABASE AIFreelanceDB;
GO
USE AIFreelanceDB;
GO


-- SECTION 2 : TABLES AND CONSTRAINTS


/* USER (supertype) */
CREATE TABLE [User] (
    user_id        INT IDENTITY(1,1) CONSTRAINT PK_User PRIMARY KEY,
    full_name      NVARCHAR(100) NOT NULL,
    email          NVARCHAR(100) NOT NULL CONSTRAINT UQ_User_Email UNIQUE,
    password_hash  VARCHAR(64)   NOT NULL,
    account_status NVARCHAR(15)  NOT NULL CONSTRAINT DF_User_Status DEFAULT 'Active',
    created_at     DATETIME2(0)  NOT NULL CONSTRAINT DF_User_Created DEFAULT SYSDATETIME(),
    phone_number   NVARCHAR(20)  NULL,
    CONSTRAINT CK_User_Email  CHECK (email LIKE '%_@_%._%'),
    CONSTRAINT CK_User_Status CHECK (account_status IN ('Active','Suspended','Deactivated'))
);
GO

/* FREELANCER (subtype) */
CREATE TABLE Freelancer (
    user_id             INT NOT NULL CONSTRAINT PK_Freelancer PRIMARY KEY,
    professional_title  NVARCHAR(100) NOT NULL,
    biography           NVARCHAR(500) NULL,
    experience_years    TINYINT       NOT NULL CONSTRAINT DF_Freelancer_Exp DEFAULT 0,
    hourly_rate         DECIMAL(8,2)  NOT NULL,
    country             NVARCHAR(50)  NOT NULL,
    availability_status NVARCHAR(15)  NOT NULL CONSTRAINT DF_Freelancer_Avail DEFAULT 'Available',
    CONSTRAINT FK_Freelancer_User FOREIGN KEY (user_id) REFERENCES [User](user_id) ON DELETE CASCADE,
    CONSTRAINT CK_Freelancer_Exp   CHECK (experience_years BETWEEN 0 AND 50),
    CONSTRAINT CK_Freelancer_Rate  CHECK (hourly_rate > 0),
    CONSTRAINT CK_Freelancer_Avail CHECK (availability_status IN ('Available','Busy','Unavailable'))
);
GO

/* MANAGEMENT (subtype) */
CREATE TABLE Management (
    user_id     INT NOT NULL CONSTRAINT PK_Management PRIMARY KEY,
    department  NVARCHAR(50) NOT NULL,
    designation NVARCHAR(80) NOT NULL,
    CONSTRAINT FK_Management_User FOREIGN KEY (user_id) REFERENCES [User](user_id) ON DELETE CASCADE
);
GO

/* ADMINISTRATION (subtype) */
CREATE TABLE Administration (
    user_id       INT NOT NULL CONSTRAINT PK_Administration PRIMARY KEY,
    admin_level   NVARCHAR(15) NOT NULL,
    department    NVARCHAR(50) NOT NULL,
    assigned_date DATE NOT NULL CONSTRAINT DF_Admin_Assigned DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT FK_Administration_User FOREIGN KEY (user_id) REFERENCES [User](user_id) ON DELETE CASCADE,
    CONSTRAINT CK_Admin_Level CHECK (admin_level IN ('Support','Moderator','Super Admin'))
);
GO

/* CLIENT (subtype) */
CREATE TABLE Client (
    user_id              INT NOT NULL CONSTRAINT PK_Client PRIMARY KEY,
    organization_name    NVARCHAR(100) NULL,
    client_type          NVARCHAR(15)  NOT NULL,
    organization_type    NVARCHAR(30)  NULL,
    business_description NVARCHAR(300) NULL,
    country              NVARCHAR(50)  NOT NULL,
    CONSTRAINT FK_Client_User FOREIGN KEY (user_id) REFERENCES [User](user_id) ON DELETE CASCADE,
    CONSTRAINT CK_Client_Type CHECK (client_type IN ('Individual','Organization')),
    CONSTRAINT CK_Client_OrgType CHECK (organization_type IS NULL OR organization_type IN
        ('Startup','SME','Enterprise','NGO','Government','Educational Institution')),
    -- an organisation must be named and typed
    CONSTRAINT CK_Client_OrgRequired CHECK
        (client_type = 'Individual'
         OR (organization_name IS NOT NULL AND organization_type IS NOT NULL))
);
GO

/* AI_SKILL */
CREATE TABLE AI_Skill (
    skill_id   INT IDENTITY(1,1) CONSTRAINT PK_AI_Skill PRIMARY KEY,
    skill_name NVARCHAR(100) NOT NULL CONSTRAINT UQ_AI_Skill_Name UNIQUE,
    category   NVARCHAR(30)  NOT NULL,
    CONSTRAINT CK_AI_Skill_Category CHECK (category IN
        ('Machine Learning','Deep Learning','Natural Language Processing',
         'Computer Vision','Generative AI','Data Analytics'))
);
GO

/* AI_SERVICE (freelancer offers service: 1:N + service_price) */
CREATE TABLE AI_Service (
    service_id          INT IDENTITY(1,1) CONSTRAINT PK_AI_Service PRIMARY KEY,
    freelancer_id       INT NOT NULL,
    service_name        NVARCHAR(100) NOT NULL CONSTRAINT UQ_AI_Service_Name UNIQUE,
    service_description NVARCHAR(300) NULL,
    service_price       DECIMAL(10,2) NOT NULL,
    CONSTRAINT FK_AI_Service_Freelancer FOREIGN KEY (freelancer_id) REFERENCES Freelancer(user_id),
    CONSTRAINT CK_AI_Service_Price CHECK (service_price > 0)
);
GO

/* Freelancer_Skill (possesses: M:N + proficiency) */
CREATE TABLE Freelancer_Skill (
    freelancer_id INT NOT NULL,
    skill_id      INT NOT NULL,
    proficiency   NVARCHAR(15) NOT NULL,
    CONSTRAINT PK_Freelancer_Skill PRIMARY KEY (freelancer_id, skill_id),
    CONSTRAINT FK_FSkill_Freelancer FOREIGN KEY (freelancer_id) REFERENCES Freelancer(user_id) ON DELETE CASCADE,
    CONSTRAINT FK_FSkill_Skill      FOREIGN KEY (skill_id)      REFERENCES AI_Skill(skill_id),
    CONSTRAINT CK_FSkill_Proficiency CHECK (proficiency IN ('Beginner','Intermediate','Advanced','Expert'))
);
GO

/* Service_Order (client orders service: M:N + order_date, order_status) */
CREATE TABLE Service_Order (
    client_id    INT  NOT NULL,
    service_id   INT  NOT NULL,
    order_date   DATE NOT NULL,
    order_status NVARCHAR(15) NOT NULL CONSTRAINT DF_Order_Status DEFAULT 'Pending',
    CONSTRAINT PK_Service_Order PRIMARY KEY (client_id, service_id, order_date),
    CONSTRAINT FK_Order_Client  FOREIGN KEY (client_id)  REFERENCES Client(user_id),
    CONSTRAINT FK_Order_Service FOREIGN KEY (service_id) REFERENCES AI_Service(service_id),
    CONSTRAINT CK_Order_Status CHECK (order_status IN ('Pending','In Progress','Completed','Cancelled'))
);
GO

/* PROJECT (client posts project: 1:N) */
CREATE TABLE Project (
    project_id          INT IDENTITY(1,1) CONSTRAINT PK_Project PRIMARY KEY,
    client_id           INT NOT NULL,
    project_title       NVARCHAR(150) NOT NULL,
    project_description NVARCHAR(1000) NULL,
    budget_min          DECIMAL(12,2) NOT NULL,
    budget_max          DECIMAL(12,2) NOT NULL,
    project_status      NVARCHAR(15)  NOT NULL CONSTRAINT DF_Project_Status DEFAULT 'Open',
    deadline            DATE NOT NULL,
    created_at          DATETIME2(0) NOT NULL CONSTRAINT DF_Project_Created DEFAULT SYSDATETIME(),
    CONSTRAINT FK_Project_Client FOREIGN KEY (client_id) REFERENCES Client(user_id),
    CONSTRAINT CK_Project_Budget CHECK (budget_min > 0 AND budget_max >= budget_min),
    CONSTRAINT CK_Project_Deadline CHECK (deadline > CAST(created_at AS DATE)),
    CONSTRAINT CK_Project_Status CHECK (project_status IN ('Open','Assigned','In Progress','Completed','Cancelled'))
);
GO

/* PROJECT_REQUIREMENT (associative: project <-> skill) */
CREATE TABLE Project_Requirement (
    project_id              INT NOT NULL,
    skill_id                INT NOT NULL,
    requirement_description NVARCHAR(300) NULL,
    required_proficiency    NVARCHAR(15)  NOT NULL,
    CONSTRAINT PK_Project_Requirement PRIMARY KEY (project_id, skill_id),
    CONSTRAINT FK_PReq_Project FOREIGN KEY (project_id) REFERENCES Project(project_id) ON DELETE CASCADE,
    CONSTRAINT FK_PReq_Skill   FOREIGN KEY (skill_id)   REFERENCES AI_Skill(skill_id),
    CONSTRAINT CK_PReq_Proficiency CHECK (required_proficiency IN ('Beginner','Intermediate','Advanced','Expert'))
);
GO

/* PROPOSAL (freelancer submits, project receives) */
CREATE TABLE Proposal (
    proposal_id        INT IDENTITY(1,1) CONSTRAINT PK_Proposal PRIMARY KEY,
    project_id         INT NOT NULL,
    freelancer_id      INT NOT NULL,
    proposed_amount    DECIMAL(12,2) NOT NULL,
    estimated_duration SMALLINT NOT NULL,          -- days
    cover_letter       NVARCHAR(500) NULL,
    proposal_status    NVARCHAR(15) NOT NULL CONSTRAINT DF_Proposal_Status DEFAULT 'Pending',
    submitted_at       DATETIME2(0) NOT NULL CONSTRAINT DF_Proposal_Submitted DEFAULT SYSDATETIME(),
    CONSTRAINT FK_Proposal_Project    FOREIGN KEY (project_id)    REFERENCES Project(project_id) ON DELETE CASCADE,
    CONSTRAINT FK_Proposal_Freelancer FOREIGN KEY (freelancer_id) REFERENCES Freelancer(user_id),
    CONSTRAINT UQ_Proposal_ProjectFreelancer UNIQUE (project_id, freelancer_id),
    CONSTRAINT CK_Proposal_Amount CHECK (proposed_amount > 0),
    CONSTRAINT CK_Proposal_Duration CHECK (estimated_duration > 0),
    CONSTRAINT CK_Proposal_Status CHECK (proposal_status IN ('Pending','Accepted','Rejected','Withdrawn'))
);
GO

/* ASSIGNMENT (proposal results in assignment: 1:1) */
CREATE TABLE Assignment (
    assignment_id     INT IDENTITY(1,1) CONSTRAINT PK_Assignment PRIMARY KEY,
    proposal_id       INT NOT NULL,
    agreed_amount     DECIMAL(12,2) NOT NULL,
    assigned_at       DATETIME2(0)  NOT NULL CONSTRAINT DF_Assignment_At DEFAULT SYSDATETIME(),
    assignment_status NVARCHAR(15)  NOT NULL CONSTRAINT DF_Assignment_Status DEFAULT 'Assigned',
    start_date        DATE NOT NULL,
    completion_date   DATE NULL,
    CONSTRAINT FK_Assignment_Proposal FOREIGN KEY (proposal_id) REFERENCES Proposal(proposal_id),
    CONSTRAINT UQ_Assignment_Proposal UNIQUE (proposal_id),             -- the 1:1
    CONSTRAINT CK_Assignment_Amount CHECK (agreed_amount > 0),
    CONSTRAINT CK_Assignment_Status CHECK (assignment_status IN ('Assigned','In Progress','Completed','Cancelled')),
    CONSTRAINT CK_Assignment_Start CHECK (start_date >= CAST(assigned_at AS DATE)),
    CONSTRAINT CK_Assignment_Completion CHECK (completion_date IS NULL OR completion_date >= start_date),
    CONSTRAINT CK_Assignment_CompletedHasDate CHECK (assignment_status <> 'Completed' OR completion_date IS NOT NULL)
);
GO

/* REVIEW (assignment receives review; user writes review) */
CREATE TABLE Review (
    review_id      INT IDENTITY(1,1) CONSTRAINT PK_Review PRIMARY KEY,
    assignment_id  INT NOT NULL,
    user_id        INT NOT NULL,            -- the reviewer
    rating         TINYINT NOT NULL,
    review_comment NVARCHAR(500) NULL,
    review_date    DATE NOT NULL CONSTRAINT DF_Review_Date DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT FK_Review_Assignment FOREIGN KEY (assignment_id) REFERENCES Assignment(assignment_id),
    CONSTRAINT FK_Review_User       FOREIGN KEY (user_id)       REFERENCES [User](user_id),
    CONSTRAINT UQ_Review_OnePerUser UNIQUE (assignment_id, user_id),
    CONSTRAINT CK_Review_Rating CHECK (rating BETWEEN 1 AND 5)
);
GO

/* PAYMENT (assignment generates payment: 1:N) */
CREATE TABLE Payment (
    payment_id            INT IDENTITY(1,1) CONSTRAINT PK_Payment PRIMARY KEY,
    assignment_id         INT NOT NULL,
    amount                DECIMAL(12,2) NOT NULL,
    payment_date          DATE NOT NULL,
    payment_method        NVARCHAR(20) NOT NULL,
    payment_status        NVARCHAR(15) NOT NULL CONSTRAINT DF_Payment_Status DEFAULT 'Pending',
    transaction_reference NVARCHAR(40) NOT NULL CONSTRAINT UQ_Payment_Reference UNIQUE,
    CONSTRAINT FK_Payment_Assignment FOREIGN KEY (assignment_id) REFERENCES Assignment(assignment_id),
    CONSTRAINT CK_Payment_Amount CHECK (amount > 0),
    CONSTRAINT CK_Payment_Method CHECK (payment_method IN ('Bank Transfer','Credit Card','PayPal','Cash')),
    CONSTRAINT CK_Payment_Status CHECK (payment_status IN ('Pending','Completed','Failed','Refunded'))
);
GO

-- Indexes on foreign keys used heavily in joins and reports
CREATE INDEX IX_AI_Service_Freelancer ON AI_Service(freelancer_id);
CREATE INDEX IX_Project_Client        ON Project(client_id);
CREATE INDEX IX_Proposal_Freelancer   ON Proposal(freelancer_id);
CREATE INDEX IX_Review_User           ON Review(user_id);
CREATE INDEX IX_Payment_Assignment    ON Payment(assignment_id);
GO

-- =====================================================================
-- SECTION 3 : UDFs, TRIGGERS, VIEWS, STORED PROCEDURES
--             (created before the data so the data inserts exercise them)
-- =====================================================================

/* UDFs */

-- UDF 1: tiered platform fee
CREATE FUNCTION dbo.fn_CalcPlatformFee (@amount DECIMAL(12,2))
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @rate DECIMAL(4,3) =
        CASE WHEN @amount <= 1000 THEN 0.12
             WHEN @amount <= 3000 THEN 0.10
             ELSE 0.08 END;
    RETURN ROUND(@amount * @rate, 2);
END;
GO

-- UDF 2: total completed payments received for an assignment
CREATE FUNCTION dbo.fn_AssignmentPaid (@assignment_id INT)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @paid DECIMAL(12,2);
    SELECT @paid = ISNULL(SUM(amount), 0)
    FROM Payment
    WHERE assignment_id = @assignment_id AND payment_status = 'Completed';
    RETURN @paid;
END;
GO

-- UDF 3: outstanding amount for an assignment (agreed - paid)
CREATE FUNCTION dbo.fn_AssignmentOutstanding (@assignment_id INT)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @agreed DECIMAL(12,2);
    SELECT @agreed = agreed_amount FROM Assignment WHERE assignment_id = @assignment_id;
    RETURN @agreed - dbo.fn_AssignmentPaid(@assignment_id);
END;
GO

-- UDF 4: average rating a freelancer received (reviews written by others)
CREATE FUNCTION dbo.fn_FreelancerAvgRating (@freelancer_id INT)
RETURNS DECIMAL(3,2)
AS
BEGIN
    DECLARE @avg DECIMAL(3,2);
    SELECT @avg = CAST(AVG(CAST(r.rating AS DECIMAL(4,2))) AS DECIMAL(3,2))
    FROM Review r
    JOIN Assignment a ON a.assignment_id = r.assignment_id
    JOIN Proposal  p ON p.proposal_id    = a.proposal_id
    WHERE p.freelancer_id = @freelancer_id
      AND r.user_id <> @freelancer_id;
    RETURN @avg;                       -- NULL when not yet reviewed
END;
GO

-- UDF 5: total money a freelancer has actually received
CREATE FUNCTION dbo.fn_FreelancerTotalEarnings (@freelancer_id INT)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @total DECIMAL(12,2);
    SELECT @total = ISNULL(SUM(py.amount), 0)
    FROM Payment py
    JOIN Assignment a ON a.assignment_id = py.assignment_id
    JOIN Proposal  p ON p.proposal_id    = a.proposal_id
    WHERE p.freelancer_id = @freelancer_id
      AND py.payment_status = 'Completed';
    RETURN @total;
END;
GO

-- UDF 6: proficiency label -> number (for comparisons)
CREATE FUNCTION dbo.fn_ProficiencyRank (@level NVARCHAR(15))
RETURNS INT
AS
BEGIN
    RETURN CASE @level WHEN 'Beginner' THEN 1 WHEN 'Intermediate' THEN 2
                       WHEN 'Advanced' THEN 3 WHEN 'Expert' THEN 4 ELSE 0 END;
END;
GO

/* TRIGGERS */

-- TRIGGER 1: when a freelancer is assigned -> project 'Assigned',
--            winning proposal 'Accepted', competing pending proposals 'Rejected'
CREATE TRIGGER trg_Assignment_AfterInsert
ON Assignment
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted i
               JOIN Proposal pr ON pr.proposal_id = i.proposal_id
               JOIN Project  p  ON p.project_id   = pr.project_id
               WHERE p.project_status <> 'Open')
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50001, 'Assignment rejected: the project is not open.', 1;
    END;

    UPDATE p SET p.project_status = 'Assigned'
    FROM Project p
    JOIN Proposal pr ON pr.project_id = p.project_id
    JOIN inserted i  ON i.proposal_id = pr.proposal_id;

    UPDATE pr SET pr.proposal_status = 'Accepted'
    FROM Proposal pr
    JOIN inserted i ON i.proposal_id = pr.proposal_id;

    UPDATE other SET other.proposal_status = 'Rejected'
    FROM Proposal other
    JOIN Proposal won ON won.project_id = other.project_id
    JOIN inserted i   ON i.proposal_id  = won.proposal_id
    WHERE other.proposal_id <> won.proposal_id
      AND other.proposal_status = 'Pending';
END;
GO

-- TRIGGER 2: assignment status changes are mirrored on the project
CREATE TRIGGER trg_Assignment_StatusChange
ON Assignment
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(assignment_status) RETURN;

    UPDATE p
    SET p.project_status = CASE i.assignment_status
                               WHEN 'In Progress' THEN 'In Progress'
                               WHEN 'Completed'   THEN 'Completed'
                               WHEN 'Cancelled'   THEN 'Cancelled'
                               ELSE p.project_status END
    FROM Project p
    JOIN Proposal pr ON pr.project_id  = p.project_id
    JOIN inserted i  ON i.proposal_id  = pr.proposal_id;
END;
GO

-- TRIGGER 3: completed payments may never exceed the agreed amount
CREATE TRIGGER trg_Payment_PreventOverpayment
ON Payment
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM Assignment a
               WHERE a.assignment_id IN (SELECT assignment_id FROM inserted)
                 AND (SELECT ISNULL(SUM(p.amount), 0)
                      FROM Payment p
                      WHERE p.assignment_id = a.assignment_id
                        AND p.payment_status = 'Completed') > a.agreed_amount)
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50050, 'Payment rejected: total payments would exceed the agreed amount.', 1;
    END;
END;
GO

-- TRIGGER 4: only the client or the freelancer of a COMPLETED assignment can review it
CREATE TRIGGER trg_Review_ValidateReviewer
ON Review
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1
               FROM inserted i
               JOIN Assignment a ON a.assignment_id = i.assignment_id
               JOIN Proposal  pr ON pr.proposal_id  = a.proposal_id
               JOIN Project   p  ON p.project_id    = pr.project_id
               WHERE a.assignment_status <> 'Completed'
                  OR (i.user_id <> pr.freelancer_id AND i.user_id <> p.client_id))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50060, 'Review rejected: the assignment must be completed and the reviewer must be its client or freelancer.', 1;
    END;
END;
GO

-- TRIGGERS 5-8: the USER specialisation is DISJOINT (a user is only one subtype)
CREATE TRIGGER trg_Freelancer_Disjoint ON Freelancer AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i
               WHERE EXISTS (SELECT 1 FROM Management     m WHERE m.user_id = i.user_id)
                  OR EXISTS (SELECT 1 FROM Administration d WHERE d.user_id = i.user_id)
                  OR EXISTS (SELECT 1 FROM Client         c WHERE c.user_id = i.user_id))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50041, 'A user can belong to only one role (disjoint specialisation).', 1;
    END;
END;
GO
CREATE TRIGGER trg_Management_Disjoint ON Management AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i
               WHERE EXISTS (SELECT 1 FROM Freelancer     f WHERE f.user_id = i.user_id)
                  OR EXISTS (SELECT 1 FROM Administration d WHERE d.user_id = i.user_id)
                  OR EXISTS (SELECT 1 FROM Client         c WHERE c.user_id = i.user_id))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50042, 'A user can belong to only one role (disjoint specialisation).', 1;
    END;
END;
GO
CREATE TRIGGER trg_Administration_Disjoint ON Administration AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i
               WHERE EXISTS (SELECT 1 FROM Freelancer f WHERE f.user_id = i.user_id)
                  OR EXISTS (SELECT 1 FROM Management m WHERE m.user_id = i.user_id)
                  OR EXISTS (SELECT 1 FROM Client     c WHERE c.user_id = i.user_id))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50043, 'A user can belong to only one role (disjoint specialisation).', 1;
    END;
END;
GO
CREATE TRIGGER trg_Client_Disjoint ON Client AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i
               WHERE EXISTS (SELECT 1 FROM Freelancer     f WHERE f.user_id = i.user_id)
                  OR EXISTS (SELECT 1 FROM Management     m WHERE m.user_id = i.user_id)
                  OR EXISTS (SELECT 1 FROM Administration d WHERE d.user_id = i.user_id))
    BEGIN
        ROLLBACK TRANSACTION;
        THROW 50044, 'A user can belong to only one role (disjoint specialisation).', 1;
    END;
END;
GO

/* VIEWS */

-- VIEW 1: freelancer project summary
CREATE VIEW dbo.vw_FreelancerProjectSummary
AS
SELECT  f.user_id                                   AS freelancer_id,
        uf.full_name                                AS freelancer_name,
        pj.project_id,
        pj.project_title,
        COALESCE(c.organization_name, uc.full_name) AS client_name,
        pj.project_status,
        a.assignment_status,
        a.agreed_amount,
        dbo.fn_AssignmentPaid(a.assignment_id)        AS amount_paid,
        dbo.fn_AssignmentOutstanding(a.assignment_id) AS outstanding_amount
FROM    Assignment a
JOIN    Proposal  pr ON pr.proposal_id = a.proposal_id
JOIN    Freelancer f ON f.user_id      = pr.freelancer_id
JOIN    [User]    uf ON uf.user_id     = f.user_id
JOIN    Project   pj ON pj.project_id  = pr.project_id
JOIN    Client    c  ON c.user_id      = pj.client_id
JOIN    [User]    uc ON uc.user_id     = c.user_id;
GO

-- VIEW 2: client project summary (one row per client)
CREATE VIEW dbo.vw_ClientProjectSummary
AS
SELECT  c.user_id                                   AS client_id,
        COALESCE(c.organization_name, u.full_name)  AS client_name,
        c.client_type,
        COUNT(p.project_id)                         AS total_projects,
        SUM(CASE WHEN p.project_status = 'Open' THEN 1 ELSE 0 END)                        AS open_projects,
        SUM(CASE WHEN p.project_status IN ('Assigned','In Progress') THEN 1 ELSE 0 END)   AS active_projects,
        SUM(CASE WHEN p.project_status = 'Completed' THEN 1 ELSE 0 END)                   AS completed_projects,
        ISNULL(SUM(p.budget_max), 0)                AS total_max_budget
FROM    Client c
JOIN    [User] u ON u.user_id = c.user_id
LEFT JOIN Project p ON p.client_id = c.user_id
GROUP BY c.user_id, c.organization_name, u.full_name, c.client_type;
GO

-- VIEW 3: project payment summary (with platform fee)
CREATE VIEW dbo.vw_ProjectPaymentSummary
AS
SELECT  pj.project_id,
        pj.project_title,
        COALESCE(c.organization_name, uc.full_name) AS client_name,
        uf.full_name                                AS freelancer_name,
        a.agreed_amount,
        dbo.fn_AssignmentPaid(a.assignment_id)        AS amount_paid,
        dbo.fn_AssignmentOutstanding(a.assignment_id) AS outstanding_amount,
        CASE WHEN dbo.fn_AssignmentPaid(a.assignment_id) = 0 THEN 'Unpaid'
             WHEN dbo.fn_AssignmentOutstanding(a.assignment_id) = 0 THEN 'Paid'
             ELSE 'Partially Paid' END                AS payment_state,
        dbo.fn_CalcPlatformFee(a.agreed_amount)       AS platform_fee
FROM    Assignment a
JOIN    Proposal  pr ON pr.proposal_id = a.proposal_id
JOIN    Project   pj ON pj.project_id  = pr.project_id
JOIN    Client    c  ON c.user_id      = pj.client_id
JOIN    [User]    uc ON uc.user_id     = c.user_id
JOIN    [User]    uf ON uf.user_id     = pr.freelancer_id;
GO

-- VIEW 4: AI service report
CREATE VIEW dbo.vw_AIServiceReport
AS
SELECT  s.service_id,
        s.service_name,
        uf.full_name                                AS offered_by,
        s.service_price,
        COUNT(o.service_id)                         AS total_orders,
        SUM(CASE WHEN o.order_status = 'Completed' THEN 1 ELSE 0 END) AS completed_orders,
        SUM(CASE WHEN o.order_status IN ('In Progress','Completed') THEN s.service_price ELSE 0 END) AS order_value
FROM    AI_Service s
JOIN    [User] uf ON uf.user_id = s.freelancer_id
LEFT JOIN Service_Order o ON o.service_id = s.service_id
GROUP BY s.service_id, s.service_name, uf.full_name, s.service_price;
GO

/* STORED PROCEDURES */

-- SP 1: register a project for a client
CREATE PROCEDURE dbo.sp_RegisterProject
    @client_id           INT,
    @project_title       NVARCHAR(150),
    @project_description NVARCHAR(1000) = NULL,
    @budget_min          DECIMAL(12,2),
    @budget_max          DECIMAL(12,2),
    @deadline            DATE,
    @new_project_id      INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM Client WHERE user_id = @client_id)
            THROW 50010, 'Client does not exist.', 1;
        IF @budget_min <= 0 OR @budget_max < @budget_min
            THROW 50012, 'Budget range is invalid.', 1;
        IF @deadline <= CAST(GETDATE() AS DATE)
            THROW 50013, 'Deadline must be in the future.', 1;

        BEGIN TRANSACTION;
            INSERT INTO Project (client_id, project_title, project_description, budget_min, budget_max, deadline)
            VALUES (@client_id, @project_title, @project_description, @budget_min, @budget_max, @deadline);
            SET @new_project_id = SCOPE_IDENTITY();
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- SP 2: a freelancer submits a proposal for an open project
CREATE PROCEDURE dbo.sp_SubmitProposal
    @project_id         INT,
    @freelancer_id      INT,
    @proposed_amount    DECIMAL(12,2),
    @estimated_duration SMALLINT,
    @cover_letter       NVARCHAR(500) = NULL,
    @new_proposal_id    INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM Freelancer WHERE user_id = @freelancer_id)
            THROW 50020, 'Freelancer does not exist.', 1;
        IF NOT EXISTS (SELECT 1 FROM Project WHERE project_id = @project_id AND project_status = 'Open')
            THROW 50021, 'Project does not exist or is not open.', 1;

        BEGIN TRANSACTION;
            INSERT INTO Proposal (project_id, freelancer_id, proposed_amount, estimated_duration, cover_letter)
            VALUES (@project_id, @freelancer_id, @proposed_amount, @estimated_duration, @cover_letter);
            SET @new_proposal_id = SCOPE_IDENTITY();
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- SP 3: client selects a freelancer by accepting a proposal (fires trigger 1)
CREATE PROCEDURE dbo.sp_AssignFreelancer
    @proposal_id   INT,
    @start_date    DATE,
    @assignment_id INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        DECLARE @amount DECIMAL(12,2), @status NVARCHAR(15);
        SELECT @amount = proposed_amount, @status = proposal_status
        FROM Proposal WHERE proposal_id = @proposal_id;

        IF @amount IS NULL THROW 50030, 'Proposal does not exist.', 1;
        IF @status <> 'Pending' THROW 50031, 'Only pending proposals can be accepted.', 1;

        BEGIN TRANSACTION;
            INSERT INTO Assignment (proposal_id, agreed_amount, start_date)
            VALUES (@proposal_id, @amount, @start_date);
            SET @assignment_id = SCOPE_IDENTITY();
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

-- SP 4: retrieve freelancers by required skill and minimum proficiency
CREATE PROCEDURE dbo.sp_GetFreelancersBySkill
    @skill_name      NVARCHAR(100),
    @min_proficiency NVARCHAR(15) = 'Beginner'
AS
BEGIN
    SET NOCOUNT ON;
    SELECT  f.user_id AS freelancer_id,
            u.full_name,
            f.professional_title,
            s.skill_name,
            fs.proficiency,
            f.experience_years,
            f.hourly_rate,
            f.availability_status,
            dbo.fn_FreelancerAvgRating(f.user_id) AS avg_rating
    FROM    Freelancer_Skill fs
    JOIN    Freelancer f ON f.user_id  = fs.freelancer_id
    JOIN    [User] u     ON u.user_id  = f.user_id
    JOIN    AI_Skill s   ON s.skill_id = fs.skill_id
    WHERE   s.skill_name LIKE '%' + @skill_name + '%'
      AND   dbo.fn_ProficiencyRank(fs.proficiency) >= dbo.fn_ProficiencyRank(@min_proficiency)
      AND   u.account_status = 'Active'
    ORDER BY dbo.fn_ProficiencyRank(fs.proficiency) DESC, f.experience_years DESC;
END;
GO

-- SP 5: payment / revenue report for a date range
CREATE PROCEDURE dbo.sp_GenerateRevenueReport
    @start_date DATE,
    @end_date   DATE
AS
BEGIN
    SET NOCOUNT ON;

    -- by month
    SELECT  FORMAT(payment_date, 'yyyy-MM')       AS payment_month,
            COUNT(*)                              AS number_of_payments,
            SUM(amount)                           AS total_paid_by_clients,
            SUM(dbo.fn_CalcPlatformFee(amount))   AS platform_revenue
    FROM    Payment
    WHERE   payment_status = 'Completed'
      AND   payment_date BETWEEN @start_date AND @end_date
    GROUP BY FORMAT(payment_date, 'yyyy-MM')
    ORDER BY payment_month;

    -- by payment method
    SELECT  payment_method,
            COUNT(*)                              AS number_of_payments,
            SUM(amount)                           AS total_paid_by_clients,
            SUM(dbo.fn_CalcPlatformFee(amount))   AS platform_revenue
    FROM    Payment
    WHERE   payment_status = 'Completed'
      AND   payment_date BETWEEN @start_date AND @end_date
    GROUP BY payment_method
    ORDER BY total_paid_by_clients DESC;
END;
GO

-- SP 6: freelancer report (profile, skills, projects)
CREATE PROCEDURE dbo.sp_GenerateFreelancerReport
    @freelancer_id INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Freelancer WHERE user_id = @freelancer_id)
        THROW 50070, 'Freelancer does not exist.', 1;

    SELECT  f.user_id AS freelancer_id, u.full_name, f.professional_title, f.country,
            f.experience_years, f.hourly_rate, f.availability_status,
            dbo.fn_FreelancerAvgRating(f.user_id)     AS avg_rating,
            dbo.fn_FreelancerTotalEarnings(f.user_id) AS total_earned
    FROM    Freelancer f
    JOIN    [User] u ON u.user_id = f.user_id
    WHERE   f.user_id = @freelancer_id;

    SELECT  s.skill_name, s.category, fs.proficiency
    FROM    Freelancer_Skill fs
    JOIN    AI_Skill s ON s.skill_id = fs.skill_id
    WHERE   fs.freelancer_id = @freelancer_id;

    SELECT  project_title, client_name, project_status, assignment_status,
            agreed_amount, amount_paid, outstanding_amount
    FROM    dbo.vw_FreelancerProjectSummary
    WHERE   freelancer_id = @freelancer_id;
END;
GO

-- =====================================================================
-- SECTION 2 (continued) : SAMPLE DATA  (>= 10 rows per table)
-- =====================================================================

/* [User] : 42 rows.  1-12 freelancers, 13-22 clients, 23-32 management, 33-42 administration.
        password_hash is a SHA-256 of a sample password (never store plain passwords). */
INSERT INTO [User] (full_name, email, password_hash, account_status, created_at, phone_number)
SELECT v.full_name, v.email,
       CONVERT(VARCHAR(64), HASHBYTES('SHA2_256', CONCAT('Sample#Pass', v.email)), 2),
       v.account_status, v.created_at, v.phone_number
FROM (VALUES
 -- freelancers (1-12)
 ( 1,'Nimal Perera',       'nimal.perera@mail.com',  'Active',     '2025-06-01 09:15','+94771234501'),
 ( 2,'Ayesha Fernando',    'ayesha.f@mail.com',      'Active',     '2025-06-12 10:30','+94771234502'),
 ( 3,'Rahul Sharma',       'rahul.sharma@mail.com',  'Active',     '2025-07-03 08:45','+919876500003'),
 ( 4,'Emily Carter',       'emily.carter@mail.com',  'Active',     '2025-07-15 14:20','+14155550104'),
 ( 5,'Wei Chen',           'wei.chen@mail.com',      'Active',     '2025-08-02 11:00','+8613800000005'),
 ( 6,'Sofia Rossi',        'sofia.rossi@mail.com',   'Active',     '2025-08-20 16:10','+393331234506'),
 ( 7,'Kasun Silva',        'kasun.silva@mail.com',   'Active',     '2025-09-05 09:00','+94771234507'),
 ( 8,'Omar Haddad',        'omar.haddad@mail.com',   'Active',     '2025-09-18 13:25','+971501234508'),
 ( 9,'Priya Nair',         'priya.nair@mail.com',    'Active',     '2025-10-01 10:05','+919876500009'),
 (10,'Lucas Meyer',        'lucas.meyer@mail.com',   'Active',     '2025-10-14 15:40','+491511234510'),
 (11,'Anna Kowalski',      'anna.kowalski@mail.com', 'Active',     '2025-11-02 12:30','+48501234511'),
 (12,'Dinesh Raj',         'dinesh.raj@mail.com',    'Deactivated','2025-11-20 09:50','+94771234512'),
 -- clients (13-22)
 (13,'Mahesh Jayawardena', 'mahesh@lankatech.lk',    'Active',     '2025-05-10 09:00','+94112345601'),
 (14,'Sarah Collins',      'sarah@bluewave.com',     'Active',     '2025-05-22 10:15','+14155550202'),
 (15,'Hasini Perera',      'hasini@medicareplus.lk', 'Active',     '2025-06-02 11:30','+94112345603'),
 (16,'Daniel Wright',      'daniel@finedge.com',     'Active',     '2025-06-18 14:00','+442071234604'),
 (17,'Fathima Rizwan',     'fathima@eduspark.lk',    'Active',     '2025-07-01 08:30','+94112345605'),
 (18,'Ruwan Bandara',      'ruwan@greenfields.lk',   'Active',     '2025-07-25 13:10','+94112345606'),
 (19,'Aaron Mitchell',     'aaron@swiftlog.com',     'Active',     '2025-08-09 15:20','+12125550207'),
 (20,'Kavindi Silva',      'kavindi@novatel.lk',     'Active',     '2025-08-30 09:40','+94112345608'),
 (21,'Hamza Ali',          'hamza.ali@mail.com',     'Active',     '2025-09-12 10:55','+97141234609'),
 (22,'Olivia Brown',       'olivia.brown@mail.com',  'Active',     '2025-10-03 16:45','+13105550210'),
 -- management (23-32)
 (23,'Thilina Wickramasinghe','thilina.w@aifreelance.com','Active','2025-01-10 09:00','+94112000023'),
 (24,'Nadeesha Gunawardena',  'nadeesha.g@aifreelance.com','Active','2025-01-10 09:05','+94112000024'),
 (25,'Roshan Abeysekera',     'roshan.a@aifreelance.com',  'Active','2025-01-11 09:00','+94112000025'),
 (26,'Ishara Dissanayake',    'ishara.d@aifreelance.com',  'Active','2025-01-12 09:00','+94112000026'),
 (27,'Pradeep Karunaratne',   'pradeep.k@aifreelance.com', 'Active','2025-01-13 09:00','+94112000027'),
 (28,'Malsha Jayasinghe',     'malsha.j@aifreelance.com',  'Active','2025-02-03 09:00','+94112000028'),
 (29,'Suresh Menon',          'suresh.m@aifreelance.com',  'Active','2025-02-10 09:00','+94112000029'),
 (30,'Hiruni Senanayake',     'hiruni.s@aifreelance.com',  'Active','2025-03-01 09:00','+94112000030'),
 (31,'Chamara Ranasinghe',    'chamara.r@aifreelance.com', 'Active','2025-03-15 09:00','+94112000031'),
 (32,'Dilani Weerasinghe',    'dilani.w@aifreelance.com',  'Active','2025-04-01 09:00','+94112000032'),
 -- administration (33-42)
 (33,'Janaka Amarasinghe',    'janaka.a@aifreelance.com',  'Active','2025-01-15 09:00','+94112000033'),
 (34,'Sanduni Peiris',        'sanduni.p@aifreelance.com', 'Active','2025-01-20 09:00','+94112000034'),
 (35,'Lahiru Fonseka',        'lahiru.f@aifreelance.com',  'Active','2025-02-01 09:00','+94112000035'),
 (36,'Tharushi Herath',       'tharushi.h@aifreelance.com','Active','2025-02-14 09:00','+94112000036'),
 (37,'Isuru Bandaranayake',   'isuru.b@aifreelance.com',   'Active','2025-03-03 09:00','+94112000037'),
 (38,'Nirmala Rajapaksha',    'nirmala.r@aifreelance.com', 'Active','2025-03-17 09:00','+94112000038'),
 (39,'Gayan Madushanka',      'gayan.m@aifreelance.com',   'Active','2025-04-07 09:00','+94112000039'),
 (40,'Piumi Hettiarachchi',   'piumi.h@aifreelance.com',   'Active','2025-04-21 09:00','+94112000040'),
 (41,'Kamal Jayatilleke',     'kamal.j@aifreelance.com',   'Active','2025-05-05 09:00','+94112000041'),
 (42,'Yasodha Liyanage',      'yasodha.l@aifreelance.com', 'Suspended','2025-05-19 09:00','+94112000042')
) AS v(seq, full_name, email, account_status, created_at, phone_number)
ORDER BY v.seq;
GO

/* Freelancer (12) */
INSERT INTO Freelancer (user_id, professional_title, biography, experience_years, hourly_rate, country, availability_status) VALUES
( 1,'Machine Learning Engineer',       'Forecasting and predictive modelling specialist.',          5,45.00,'Sri Lanka','Available'),
( 2,'NLP Engineer',                    'Chatbots, sentiment analysis and text classification.',     6,55.00,'Sri Lanka','Busy'),
( 3,'Deep Learning Engineer',          'Neural network design with TensorFlow and PyTorch.',        5,40.00,'India',    'Available'),
( 4,'Generative AI Consultant',        'LLM fine-tuning and prompt engineering workshops.',         4,90.00,'USA',      'Available'),
( 5,'Computer Vision Scientist',       'Object detection and medical image segmentation.',          7,70.00,'China',    'Busy'),
( 6,'AI Researcher',                   'Deep learning and generative AI research.',                 4,65.00,'Italy',    'Available'),
( 7,'Data Analyst',                    'Dashboards, SQL and data wrangling.',                       4,35.00,'Sri Lanka','Available'),
( 8,'Conversational AI Specialist',    'Dialogue systems and language understanding.',              5,80.00,'UAE',      'Available'),
( 9,'Data Scientist',                  'Gradient boosting and time-series forecasting.',            6,50.00,'India',    'Busy'),
(10,'Senior Deep Learning Architect',  'Large-scale neural networks and LLM training.',             8,85.00,'Germany',  'Available'),
(11,'Computer Vision Engineer',        'OpenCV pipelines and real-time detection.',                 5,60.00,'Poland',   'Busy'),
(12,'Junior Data Analyst',             'SQL reporting and Power BI.',                               3,38.00,'Sri Lanka','Unavailable');
GO

/* Management (10) */
INSERT INTO Management (user_id, department, designation) VALUES
(23,'Operations',      'Operations Manager'),
(24,'Finance',         'Finance Manager'),
(25,'Marketing',       'Marketing Manager'),
(26,'Customer Success','Head of Customer Success'),
(27,'Technology',      'Chief Technology Officer'),
(28,'Operations',      'Regional Manager'),
(29,'Finance',         'Senior Financial Analyst'),
(30,'Human Resources', 'HR Manager'),
(31,'Analytics',       'Data Analytics Manager'),
(32,'Legal',           'Compliance Manager');
GO

/* Administration (10) */
INSERT INTO Administration (user_id, admin_level, department, assigned_date) VALUES
(33,'Super Admin','Account Management','2025-01-15'),
(34,'Moderator',  'Dispute Resolution','2025-01-20'),
(35,'Moderator',  'Content Moderation','2025-02-01'),
(36,'Support',    'Platform Support',  '2025-02-14'),
(37,'Support',    'Platform Support',  '2025-03-03'),
(38,'Moderator',  'Payments',          '2025-03-17'),
(39,'Support',    'Account Management','2025-04-07'),
(40,'Moderator',  'Dispute Resolution','2025-04-21'),
(41,'Super Admin','Payments',          '2025-05-05'),
(42,'Support',    'Content Moderation','2025-05-19');
GO

/* Client (10) */
INSERT INTO Client (user_id, organization_name, client_type, organization_type, business_description, country) VALUES
(13,'LankaTech Solutions','Organization','SME',                    'Software development company.',               'Sri Lanka'),
(14,'BlueWave Retail',    'Organization','Enterprise',             'Online and in-store retail chain.',            'USA'),
(15,'MediCare Plus',      'Organization','Enterprise',             'Private hospital group.',                      'Sri Lanka'),
(16,'FinEdge Capital',    'Organization','Enterprise',             'Retail and investment banking.',               'UK'),
(17,'EduSpark Academy',   'Organization','Educational Institution','Private tutoring and online courses.',         'Sri Lanka'),
(18,'GreenFields Agro',   'Organization','SME',                    'Commercial farming and export.',               'Sri Lanka'),
(19,'SwiftLogistics',     'Organization','Enterprise',             'Parcel delivery and warehousing.',             'USA'),
(20,'Nova Telecom',       'Organization','Enterprise',             'Mobile and broadband provider.',               'Sri Lanka'),
(21,NULL,                 'Individual',  NULL,                     'Independent property investor.',               'UAE'),
(22,NULL,                 'Individual',  NULL,                     'Independent filmmaker and screenwriter.',      'USA');
GO

/* AI_Skill (15) */
INSERT INTO AI_Skill (skill_name, category) VALUES
('Scikit-learn',            'Machine Learning'),
('XGBoost',                 'Machine Learning'),
('Time Series Forecasting', 'Machine Learning'),
('TensorFlow',              'Deep Learning'),
('PyTorch',                 'Deep Learning'),
('Transformers / BERT',     'Natural Language Processing'),
('Text Classification',     'Natural Language Processing'),
('Chatbot Development',     'Natural Language Processing'),
('OpenCV',                  'Computer Vision'),
('Object Detection',        'Computer Vision'),
('Image Segmentation',      'Computer Vision'),
('Prompt Engineering',      'Generative AI'),
('LLM Fine-tuning',         'Generative AI'),
('Power BI',                'Data Analytics'),
('SQL & Data Wrangling',    'Data Analytics');
GO

/* AI_Service (12)  -- each offered by one freelancer */
INSERT INTO AI_Service (freelancer_id, service_name, service_description, service_price) VALUES
(1,'Predictive Model Development',     'Machine learning models for prediction tasks.',   1400.00),
(1,'Demand Forecasting',               'Time-series demand forecasting for retail.',      1100.00),
(2,'Sentiment Analysis System',        'NLP sentiment analysis pipelines.',                950.00),
(2,'AI Chatbot Development',           'Custom conversational AI chatbots.',              1700.00),
(3,'Neural Network Design',            'Deep learning architecture design.',              1900.00),
(5,'Object Detection System',          'Computer vision detection systems.',              2300.00),
(5,'Medical Image Segmentation',       'Segmentation of medical scans.',                  2600.00),
(4,'LLM Fine-tuning',                  'Fine-tune large language models on your data.',   3200.00),
(4,'Prompt Engineering Workshop',      'Training workshops on prompt engineering.',        650.00),
(7,'Business Dashboard and Analytics', 'Interactive Power BI dashboards.',                 750.00),
(7,'Customer Churn Analysis',          'Churn drivers and prediction.',                   1000.00),
(8,'Document Text Classification',     'Automatic document categorisation.',               850.00);
GO

/* Freelancer_Skill (34) */
INSERT INTO Freelancer_Skill (freelancer_id, skill_id, proficiency) VALUES
(1,1,'Advanced'),(1,2,'Intermediate'),(1,3,'Advanced'),
(2,6,'Expert'),(2,7,'Advanced'),(2,8,'Advanced'),
(3,4,'Advanced'),(3,5,'Expert'),(3,9,'Intermediate'),
(4,12,'Expert'),(4,13,'Expert'),(4,6,'Advanced'),
(5,9,'Expert'),(5,10,'Expert'),(5,11,'Advanced'),
(6,5,'Advanced'),(6,13,'Intermediate'),(6,12,'Advanced'),
(7,14,'Advanced'),(7,15,'Expert'),(7,1,'Intermediate'),
(8,8,'Advanced'),(8,6,'Advanced'),(8,12,'Advanced'),
(9,1,'Expert'),(9,2,'Advanced'),(9,3,'Advanced'),
(10,4,'Expert'),(10,5,'Expert'),(10,13,'Advanced'),
(11,10,'Advanced'),(11,9,'Advanced'),
(12,15,'Advanced'),(12,14,'Intermediate');
GO

/* Service_Order (12) */
INSERT INTO Service_Order (client_id, service_id, order_date, order_status) VALUES
(14, 2,'2026-01-05','Completed'),
(15, 7,'2026-01-08','Completed'),
(16,11,'2026-01-20','Completed'),
(17, 4,'2026-02-01','In Progress'),
(13, 3,'2026-02-10','Completed'),
(19, 6,'2026-02-18','In Progress'),
(20, 1,'2026-03-02','Completed'),
(22, 8,'2026-03-12','In Progress'),
(18, 6,'2026-03-25','Pending'),
(21,10,'2026-04-04','Completed'),
(14,12,'2026-04-15','Cancelled'),
(16, 5,'2026-04-22','Pending');
GO

/* Project (14) -- all start 'Open'; triggers move the status on assignment */
INSERT INTO Project (client_id, project_title, project_description, budget_min, budget_max, deadline, created_at) VALUES
(14,'Retail Demand Forecasting Model',    'Weekly SKU-level demand forecast for 40 stores.',        1500,1800,'2026-02-20','2026-01-10 09:30'),
(15,'MRI Tumour Segmentation',            'Segment tumour regions from MRI scans.',                 2800,3200,'2026-03-15','2026-01-15 10:00'),
(16,'Customer Churn Analysis',            'Identify drivers of churn in retail banking.',           1200,1500,'2026-03-01','2026-02-01 11:15'),
(17,'Student Support Chatbot',            'Chatbot answering admission and timetable questions.',   2000,2400,'2026-04-05','2026-02-05 09:00'),
(13,'Customer Review Sentiment Analysis', 'Classify product reviews as positive/neutral/negative.', 1000,1300,'2026-03-20','2026-02-12 14:20'),
(19,'Warehouse Parcel Detection',         'Detect and count parcels from CCTV frames.',             2400,2800,'2026-05-01','2026-03-01 10:45'),
(20,'Telecom Fault Prediction',           'Predict network faults before they occur.',              1700,2000,'2026-04-30','2026-03-10 13:00'),
(22,'Script Assistant LLM Fine-tuning',   'Fine-tune an LLM on screenplay style.',                  3500,4000,'2026-06-01','2026-03-20 16:30'),
(18,'Crop Disease Detection',             'Detect leaf diseases from drone images.',                2200,2500,'2026-06-02','2026-04-02 08:50'),
(21,'Property Sales Dashboard',           'Interactive Power BI dashboard for property sales.',      800,1000,'2026-05-10','2026-04-10 12:10'),
(16,'Fraud Detection Neural Network',     'Deep model for card-fraud detection.',                   2500,3000,'2026-07-01','2026-05-01 09:20'),
(17,'Prompt Engineering Workshop',        'Two-day workshop for teaching staff.',                    600, 800,'2026-06-05','2026-05-05 10:40'),
(14,'Support Ticket Classification',      'Auto-route support tickets by topic.',                   1000,1200,'2026-06-30','2026-05-15 15:05'),
(13,'Sales Performance Dashboard',        'Executive dashboard for monthly sales.',                  700, 900,'2026-06-20','2026-05-20 11:35');
GO

/* Project_Requirement (25) */
INSERT INTO Project_Requirement (project_id, skill_id, requirement_description, required_proficiency) VALUES
( 1, 3,'Time-series forecasting of weekly SKU demand.',  'Advanced'),
( 1, 1,'Baseline models with scikit-learn.',             'Intermediate'),
( 2,11,'Segmentation of tumour regions in MRI.',         'Advanced'),
( 2, 5,'Deep learning framework experience.',            'Intermediate'),
( 3,15,'Data extraction and cleaning with SQL.',         'Advanced'),
( 3, 1,'Churn classification models.',                   'Intermediate'),
( 4, 8,'Building the conversational chatbot.',           'Advanced'),
( 4, 6,'Language understanding with transformers.',      'Intermediate'),
( 5, 7,'Sentiment and text classification models.',      'Advanced'),
( 5, 6,'Fine-tuning BERT-style models.',                 'Intermediate'),
( 6,10,'Parcel detection in CCTV frames.',               'Expert'),
( 6, 9,'Image preprocessing with OpenCV.',               'Advanced'),
( 7, 1,'Fault prediction models.',                       'Advanced'),
( 7, 2,'Gradient boosting for tabular data.',            'Intermediate'),
( 8,13,'Fine-tuning an LLM on screenplay data.',         'Advanced'),
( 8,12,'Prompt design for evaluation.',                  'Intermediate'),
( 9,10,'Detecting leaf diseases.',                       'Advanced'),
( 9, 9,'Drone image processing.',                        'Intermediate'),
(10,14,'Interactive sales dashboard.',                   'Advanced'),
(10,15,'Preparing the sales dataset.',                   'Intermediate'),
(11, 4,'Fraud detection network in TensorFlow.',         'Expert'),
(11, 5,'Alternative implementation in PyTorch.',         'Advanced'),
(12,12,'Teaching prompt engineering.',                   'Advanced'),
(13, 7,'Ticket topic classification.',                   'Advanced'),
(14,14,'Executive sales dashboard.',                     'Intermediate');
GO

/* Proposal (26) -- 'Pending' on insert; trigger 1 sets Accepted / Rejected */
INSERT INTO Proposal (project_id, freelancer_id, proposed_amount, estimated_duration, cover_letter, submitted_at) VALUES
( 1, 1,1700,25,'Experienced with retail time series.',        '2026-01-11 10:30'),  -- 1
( 1, 9,1850,30,'Strong forecasting background.',              '2026-01-12 09:10'),  -- 2
( 2, 5,3100,45,'Medical segmentation specialist.',            '2026-01-17 14:00'),  -- 3
( 2,11,3300,50,'Can deliver a U-Net based solution.',         '2026-01-18 11:45'),  -- 4
( 3, 7,1400,20,'SQL and analytics expert.',                   '2026-02-02 10:00'),  -- 5
( 3,12,1450,24,'Can start immediately.',                      '2026-02-03 15:30'),  -- 6
( 4, 2,2300,40,'Built multiple NLP chatbots.',                '2026-02-06 09:20'),  -- 7
( 4, 8,2450,42,'Chatbot and BERT experience.',                '2026-02-07 13:05'),  -- 8
( 5, 2,1250,18,'Text classification is my core skill.',       '2026-02-13 10:50'),  -- 9
( 5, 8,1350,20,'Experience in sentiment models.',             '2026-02-14 16:15'),  -- 10
( 6, 5,2700,50,'Object detection expert.',                    '2026-03-02 09:40'),  -- 11
( 6,11,2900,55,'Strong OpenCV background.',                   '2026-03-03 12:25'),  -- 12
( 7, 9,1900,30,'Predictive maintenance experience.',          '2026-03-11 10:10'),  -- 13
( 7, 1,2050,35,'Gradient boosting specialist.',               '2026-03-12 14:35'),  -- 14
( 8, 4,3900,60,'LLM fine-tuning specialist.',                 '2026-03-21 11:00'),  -- 15
( 8, 6,3700,65,'Fine-tuned several open-source LLMs.',        '2026-03-22 09:55'),  -- 16
( 9,11,2400,48,'Agricultural vision projects done.',          '2026-04-03 13:45'),  -- 17
( 9, 5,2600,45,'Detection pipelines in production.',          '2026-04-04 10:20'),  -- 18
(10, 7, 950,10,'Power BI dashboards are my speciality.',      '2026-04-11 15:00'),  -- 19
(10,12, 900,12,'Can deliver within two weeks.',               '2026-04-12 09:30'),  -- 20
(11,10,2900,55,'Deep learning for fraud detection.',          '2026-05-03 11:10'),  -- 21
(11, 3,2800,50,'TensorFlow expert.',                          '2026-05-04 14:20'),  -- 22
(12, 4, 750, 5,'Delivered many prompt workshops.',            '2026-05-06 10:05'),  -- 23
(12, 6, 700, 6,'Hands-on prompt engineering coach.',          '2026-05-07 16:40'),  -- 24
(13, 2,1150,15,'Classification pipelines.',                   '2026-05-16 09:15'),  -- 25
(14, 7, 850, 8,'Quick dashboard turnaround.',                 '2026-05-21 12:50');  -- 26
GO

/* Assignment (10) -- TRIGGER 1 fires: project 'Assigned', proposals Accepted/Rejected */
INSERT INTO Assignment (proposal_id, agreed_amount, assigned_at, start_date, completion_date) VALUES
( 1,1700,'2026-01-14 11:00','2026-01-15','2026-02-15'),
( 3,3100,'2026-01-20 09:30','2026-01-22','2026-03-10'),
( 5,1400,'2026-02-05 14:00','2026-02-06','2026-02-26'),
( 7,2300,'2026-02-10 10:15','2026-02-12','2026-04-01'),
( 9,1250,'2026-02-16 16:45','2026-02-17','2026-03-15'),
(11,2700,'2026-03-05 12:00','2026-03-06', NULL),
(13,1900,'2026-03-14 09:00','2026-03-15','2026-04-25'),
(15,3900,'2026-03-25 15:30','2026-03-26', NULL),
(17,2400,'2026-04-06 10:00','2026-04-07', NULL),
(19, 950,'2026-04-12 13:20','2026-04-13','2026-05-05');
GO

-- progress the work: TRIGGER 2 mirrors these statuses onto the projects
UPDATE Assignment SET assignment_status = 'Completed'   WHERE assignment_id IN (1,2,3,4,5,7,10);
UPDATE Assignment SET assignment_status = 'In Progress' WHERE assignment_id IN (6,8,9);
GO

/* Payment (18) -- TRIGGER 3 guards against overpayment */
INSERT INTO Payment (assignment_id, amount, payment_date, payment_method, payment_status, transaction_reference) VALUES
( 1, 850,'2026-01-15','Bank Transfer','Completed','TXN-260115-0001'),
( 1, 850,'2026-02-16','Bank Transfer','Completed','TXN-260216-0002'),
( 2,1550,'2026-01-22','Credit Card',  'Completed','TXN-260122-0003'),
( 2,1550,'2026-03-11','Credit Card',  'Completed','TXN-260311-0004'),
( 3, 700,'2026-02-06','PayPal',       'Completed','TXN-260206-0005'),
( 3, 700,'2026-02-27','PayPal',       'Completed','TXN-260227-0006'),
( 4,1150,'2026-02-12','Bank Transfer','Completed','TXN-260212-0007'),
( 4,1150,'2026-04-02','Bank Transfer','Completed','TXN-260402-0008'),
( 5,1250,'2026-03-16','Bank Transfer','Completed','TXN-260316-0009'),
( 6,1350,'2026-03-06','Credit Card',  'Completed','TXN-260306-0010'),
( 6,1350,'2026-05-20','Credit Card',  'Pending',  'TXN-260520-0011'),
( 7, 950,'2026-03-15','PayPal',       'Completed','TXN-260315-0012'),
( 7, 950,'2026-04-26','PayPal',       'Completed','TXN-260426-0013'),
( 8,1950,'2026-03-26','Bank Transfer','Completed','TXN-260326-0014'),
( 9,1200,'2026-04-07','Bank Transfer','Failed',   'TXN-260407-0015'),
( 9,1200,'2026-04-09','Bank Transfer','Completed','TXN-260409-0016'),
(10, 475,'2026-04-13','Cash',         'Completed','TXN-260413-0017'),
(10, 475,'2026-05-06','Cash',         'Completed','TXN-260506-0018');
GO

/* Review (14) -- TRIGGER 4 checks reviewer + completed assignment.
        user_id is the writer: the client (13-22) or the freelancer (1-12). */
INSERT INTO Review (assignment_id, user_id, rating, review_comment, review_date) VALUES
( 1,14,5,'Accurate forecasts, delivered early.',        '2026-02-17'),
( 1, 1,5,'Clear requirements and prompt payment.',      '2026-02-18'),
( 2,15,5,'Excellent segmentation accuracy.',            '2026-03-12'),
( 2, 5,4,'Good communication, slow data access.',       '2026-03-13'),
( 3,16,4,'Useful insights, good report.',               '2026-02-28'),
( 3, 7,5,'Great client to work with.',                  '2026-03-01'),
( 4,17,5,'Chatbot works very well with students.',      '2026-04-03'),
( 4, 2,4,'Scope changed a few times.',                  '2026-04-04'),
( 5,13,4,'Good model, minor delay.',                    '2026-03-17'),
( 5, 2,5,'Fast feedback from the client.',              '2026-03-18'),
( 7,20,4,'Solid predictive model.',                     '2026-04-27'),
( 7, 9,3,'Requirements arrived late.',                  '2026-04-28'),
(10,21,3,'Dashboard needed several revisions.',         '2026-05-07'),
(10, 7,4,'Pleasant, paid on time.',                     '2026-05-08');
GO
