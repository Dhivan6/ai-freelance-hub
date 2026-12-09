-- WARNING: This script drops and recreates AIFreelanceDB if it already exists.
-- Run only in a local/test SQL Server environment after confirming the data can be deleted.
USE master;
IF DB_ID('AIFreelanceDB') IS NOT NULL
BEGIN
    ALTER DATABASE AIFreelanceDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE AIFreelanceDB;
END
CREATE DATABASE AIFreelanceDB;
USE AIFreelanceDB;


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

CREATE TABLE Management (
    user_id     INT NOT NULL CONSTRAINT PK_Management PRIMARY KEY,
    department  NVARCHAR(50) NOT NULL,
    designation NVARCHAR(80) NOT NULL,
    CONSTRAINT FK_Management_User FOREIGN KEY (user_id) REFERENCES [User](user_id) ON DELETE CASCADE
);

CREATE TABLE Administration (
    user_id       INT NOT NULL CONSTRAINT PK_Administration PRIMARY KEY,
    admin_level   NVARCHAR(15) NOT NULL,
    department    NVARCHAR(50) NOT NULL,
    assigned_date DATE NOT NULL CONSTRAINT DF_Admin_Assigned DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT FK_Administration_User FOREIGN KEY (user_id) REFERENCES [User](user_id) ON DELETE CASCADE,
    CONSTRAINT CK_Admin_Level CHECK (admin_level IN ('Support','Moderator','Super Admin'))
);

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
    CONSTRAINT CK_Client_OrgRequired CHECK
        (client_type = 'Individual'
         OR (organization_name IS NOT NULL AND organization_type IS NOT NULL))
);

CREATE TABLE AI_Skill (
    skill_id   INT IDENTITY(1,1) CONSTRAINT PK_AI_Skill PRIMARY KEY,
    skill_name NVARCHAR(100) NOT NULL CONSTRAINT UQ_AI_Skill_Name UNIQUE,
    category   NVARCHAR(30)  NOT NULL,
    CONSTRAINT CK_AI_Skill_Category CHECK (category IN
        ('Machine Learning','Deep Learning','Natural Language Processing',
         'Computer Vision','Generative AI','Data Analytics'))
);

CREATE TABLE AI_Service (
    service_id          INT IDENTITY(1,1) CONSTRAINT PK_AI_Service PRIMARY KEY,
    freelancer_id       INT NOT NULL,
    service_name        NVARCHAR(100) NOT NULL CONSTRAINT UQ_AI_Service_Name UNIQUE,
    service_description NVARCHAR(300) NULL,
    service_price       DECIMAL(10,2) NOT NULL,
    CONSTRAINT FK_AI_Service_Freelancer FOREIGN KEY (freelancer_id) REFERENCES Freelancer(user_id),
    CONSTRAINT CK_AI_Service_Price CHECK (service_price > 0)
);

CREATE TABLE Freelancer_Skill (
    freelancer_id INT NOT NULL,
    skill_id      INT NOT NULL,
    proficiency   NVARCHAR(15) NOT NULL,
    CONSTRAINT PK_Freelancer_Skill PRIMARY KEY (freelancer_id, skill_id),
    CONSTRAINT FK_FSkill_Freelancer FOREIGN KEY (freelancer_id) REFERENCES Freelancer(user_id) ON DELETE CASCADE,
    CONSTRAINT FK_FSkill_Skill      FOREIGN KEY (skill_id)      REFERENCES AI_Skill(skill_id),
    CONSTRAINT CK_FSkill_Proficiency CHECK (proficiency IN ('Beginner','Intermediate','Advanced','Expert'))
);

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

CREATE TABLE Proposal (
    proposal_id        INT IDENTITY(1,1) CONSTRAINT PK_Proposal PRIMARY KEY,
    project_id         INT NOT NULL,
    freelancer_id      INT NOT NULL,
    proposed_amount    DECIMAL(12,2) NOT NULL,
    estimated_duration SMALLINT NOT NULL,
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

CREATE TABLE Assignment (
    assignment_id     INT IDENTITY(1,1) CONSTRAINT PK_Assignment PRIMARY KEY,
    proposal_id       INT NOT NULL,
    agreed_amount     DECIMAL(12,2) NOT NULL,
    assigned_at       DATETIME2(0)  NOT NULL CONSTRAINT DF_Assignment_At DEFAULT SYSDATETIME(),
    assignment_status NVARCHAR(15)  NOT NULL CONSTRAINT DF_Assignment_Status DEFAULT 'Assigned',
    start_date        DATE NOT NULL,
    completion_date   DATE NULL,
    CONSTRAINT FK_Assignment_Proposal FOREIGN KEY (proposal_id) REFERENCES Proposal(proposal_id),
    CONSTRAINT UQ_Assignment_Proposal UNIQUE (proposal_id),
    CONSTRAINT CK_Assignment_Amount CHECK (agreed_amount > 0),
    CONSTRAINT CK_Assignment_Status CHECK (assignment_status IN ('Assigned','In Progress','Completed','Cancelled')),
    CONSTRAINT CK_Assignment_Start CHECK (start_date >= CAST(assigned_at AS DATE)),
    CONSTRAINT CK_Assignment_Completion CHECK (completion_date IS NULL OR completion_date >= start_date),
    CONSTRAINT CK_Assignment_CompletedHasDate CHECK (assignment_status <> 'Completed' OR completion_date IS NOT NULL)
);

CREATE TABLE Review (
    review_id      INT IDENTITY(1,1) CONSTRAINT PK_Review PRIMARY KEY,
    assignment_id  INT NOT NULL,
    user_id        INT NOT NULL,
    rating         TINYINT NOT NULL,
    review_comment NVARCHAR(500) NULL,
    review_date    DATE NOT NULL CONSTRAINT DF_Review_Date DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT FK_Review_Assignment FOREIGN KEY (assignment_id) REFERENCES Assignment(assignment_id),
    CONSTRAINT FK_Review_User       FOREIGN KEY (user_id)       REFERENCES [User](user_id),
    CONSTRAINT UQ_Review_OnePerUser UNIQUE (assignment_id, user_id),
    CONSTRAINT CK_Review_Rating CHECK (rating BETWEEN 1 AND 5)
);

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

CREATE INDEX IX_AI_Service_Freelancer ON AI_Service(freelancer_id);
CREATE INDEX IX_Project_Client        ON Project(client_id);
CREATE INDEX IX_Proposal_Freelancer   ON Proposal(freelancer_id);
CREATE INDEX IX_Review_User           ON Review(user_id);
CREATE INDEX IX_Payment_Assignment    ON Payment(assignment_id);
