use UniversityResearchSystem
--Q1
SELECT *
FROM Researcher r
LEFT JOIN WorksOn w ON r.Id = w.ResearcherId
LEFT JOIN ResearchProject p ON w.ProjectId = p.Id;
--Q2
SELECT
    p.*,
    r.FirstName,
    r.MiddleName,
    r.LastName,
    r.Email
FROM ResearchProject p
JOIN Researcher r ON p.LeaderId = r.Id
JOIN Funds f ON p.Id = f.ProjectId;
--Q3
SELECT *
FROM Researcher r
CROSS JOIN Publication p;
--Why this is usually a bad idea in production:
-- Massive row multiplication (Cartesian product): returns (number of researchers * number of publications), which grows very fast as tables grow.
--High resource and performance cost: consumes excessive CPU, memory, disk/network bandwidth, and slows down response times.
--Usually not meaningful business data: production queries typically need actual relationships (such as matching published works via INNER JOIN) rather than every possible pairing.
--Q4
SELECT 
    sup.FirstName AS SupervisorFirstName,
    sup.LastName AS SupervisorLastName,
    sub.FirstName AS SupervisedFirstName,
    sub.LastName AS SupervisedLastName,
    s.SupervisionStartDate,
    s.Role
FROM Supervises s
JOIN Researcher sup ON s.SupervisorId = sup.Id
JOIN Researcher sub ON s.SupervisedId = sub.Id;
--Q5
SELECT DISTINCT r.*
FROM Researcher r
JOIN Publishes pub ON r.Id = pub.ResearcherId
WHERE NOT EXISTS (
    SELECT 1
    FROM WorksOn w
    JOIN ResearchProject p ON w.ProjectId = p.Id
    WHERE w.ResearcherId = r.Id
      AND p.Status = 'Active'
);
--Q6
SELECT TOP 5 WITH TIES *
FROM Publication
ORDER BY CitationCount DESC;
--Q7
SELECT *
FROM Researcher
ORDER BY LastName, Id
OFFSET 10 ROWS FETCH NEXT 10 ROWS ONLY;
--Q8
/*
1. Are they functionally identical?
Yes, they give the exact same result here. Both queries sort the Researcher table by LastName and return the first 3 rows, because OFFSET 0 ROWS means no rows are skipped from the beginning.
2. Advantages of OFFSET-FETCH over TOP:
- Pagination: OFFSET-FETCH lets you skip a specific number of rows before taking the next rows (for example, skipping the first 10 rows to get page 2), while TOP always starts from the first row.
- Standard SQL: OFFSET-FETCH is standard SQL and works across different database systems, whereas TOP is specific to SQL Server.
*/
--Q9
SELECT 
    ROW_NUMBER() OVER (PARTITION BY Building ORDER BY DateOfBirth , Id ),
    Id,
    FirstName,
    MiddleName,
    LastName,
    Building,
    RoomNumber,
    DateOfBirth
FROM Researcher;
--Q10
SELECT 
    Title,
    Type,
    CitationCount,
    RANK() OVER (PARTITION BY Type ORDER BY CitationCount DESC) AS CitationRank
FROM Publication;
--Q11
SELECT 
    Id,
    Title,
    Status,
    Budget,
    RANK() OVER (PARTITION BY Status ORDER BY Budget DESC) AS BudgetRank
FROM ResearchProject;
/*
Difference between ranking with gaps (RANK) and ranking without gaps (DENSE_RANK):
When two or more projects have the same budget within a status category, both functions give them the same rank, but they differ in how they number the next row:
- RANK() (with gaps) skips the next rank numbers according to how many rows were tied (for example: 1, 2, 2, 4).
- DENSE_RANK() (without gaps) does not skip any numbers and assigns the very next consecutive rank (for example: 1, 2, 2, 3).
*/
--Q12
SELECT 
    r.Id AS ResearcherId,
    r.FirstName + ' ' + r.LastName AS ResearcherName,
    COUNT(pub.PublicationId) AS PublicationCount,
    NTILE(4) OVER (ORDER BY COUNT(pub.PublicationId) DESC) AS GroupNumber
FROM Researcher r
LEFT JOIN Publishes pub ON r.Id = pub.ResearcherId
GROUP BY r.Id, r.FirstName, r.LastName
ORDER BY GroupNumber, PublicationCount DESC;
--Q13
/*
Logical query execution order in SQL Server:
Although SELECT is written first, SQL Server logically processes the clauses in this order:
1. FROM: Identifies the source tables and joins them into a working row set.
2. WHERE: Filters individual rows before grouping.
3. GROUP BY: Groups the remaining rows for aggregate calculations.
4. HAVING: Filters the grouped results based on group or aggregate conditions.
5. SELECT: Evaluates the requested columns, expressions, and window functions, and applies DISTINCT if present.
6. ORDER BY: Sorts the resulting rows in the specified order.
7. TOP / OFFSET-FETCH: Restricts or pages the final sorted rows at the end.
*/
--Q14
-- Error reason: WHERE runs before GROUP BY and SELECT, so alias ProjectCount
-- doesn't exist yet and aggregate filtering belongs in HAVING after grouping.
--Q15
SELECT
    CONCAT_WS(' ', r.FirstName, r.MiddleName, r.LastName) AS FullName,
    LOWER(r.Email),
    -- Used DATEDIFF(YEAR, BirthDate, GETDATE()) to calculate the researcher's age in years based on the current date.
    DATEDIFF(YEAR, r.DateOfBirth, GETDATE()) AS AgeInYears
FROM Researcher r;
--Q16
SELECT 
    Id AS ProjectId,
    Title AS ProjectTitle,
    StartDate,
    EndDate,
    DATEDIFF(DAY, StartDate, ISNULL(EndDate, GETDATE())) AS DurationInDays,
    DATENAME(MONTH, StartDate) AS StartMonth,
    YEAR(StartDate) AS StartYear
FROM 
    ResearchProject;
--Q17
SELECT 
    Id,
    FirstName,
    MiddleName,
    LastName,
    Email
FROM 
    Researcher
WHERE 
    Email LIKE '%@university.edu';
--Q18
SELECT
    Id,
    FirstName,
    ISNULL(MiddleName, 'N/A') AS MiddleName,
    LastName,
    Email,
    DateOfBirth,
    Building,
    ISNULL(RoomNumber, 'N/A') AS RoomNumber
FROM Researcher;
--Q19
SELECT 
    Id,
    Title,
    Budget,
    CASE 
        WHEN Budget < 50000 THEN 'Small'
        WHEN Budget BETWEEN 50000 AND 150000 THEN 'Medium'
        WHEN Budget > 150000 THEN 'Large'
        ELSE 'Unspecified'
    END AS BudgetCategory
FROM 
    ResearchProject;
--Q20
SELECT 
    R.Id AS ResearcherId,
    CONCAT_WS(' ', R.FirstName, R.MiddleName, R.LastName) AS FullName,
    SUM(P.Budget) AS TotalManagedBudget
FROM 
    Researcher R
INNER JOIN 
    ResearchProject P ON R.Id = P.LeaderId
GROUP BY 
    R.Id, 
    R.FirstName, 
    R.MiddleName, 
    R.LastName;
--Q21
SELECT 
    Building,
    COUNT(*) AS ResearcherCount
FROM 
    Researcher
WHERE 
    Building IS NOT NULL
GROUP BY 
    Building
HAVING 
    COUNT(*) > 3;
--Q22
SELECT 
    Type AS PublicationType,
    AVG(CitationCount) AS AverageCitations,
    SUM(CitationCount) AS TotalCitations,
    COUNT(*) AS NumberOfPublications
FROM 
    Publication
GROUP BY 
    Type
HAVING 
    AVG(CitationCount) > 50;
--Q23
SELECT 
    ResearcherId,
    COUNT(ProjectId) AS ProjectCount,
    SUM(HoursPerWeek) AS TotalWeeklyHours
FROM 
    WorksOn
GROUP BY 
    ResearcherId
HAVING 
    COUNT(ProjectId) > 2 
    AND SUM(HoursPerWeek) > 60;
--Q24
SELECT*
FROM 
    ResearchProject
WHERE 
    Budget > (
        SELECT AVG(Budget)
        FROM ResearchProject
    );
--Q25
SELECT
    r.Id,
    r.FirstName,
    r.LastName,
    r.Building
FROM Researcher r
WHERE (
    SELECT COUNT(*)
    FROM Publishes p
    WHERE p.ResearcherId = r.Id
) > (
    SELECT AVG(PubCount)
    FROM (
        SELECT COUNT(*) AS PubCount
        FROM Publishes p2
        JOIN Researcher r2 ON p2.ResearcherId = r2.Id
        WHERE r2.Building = r.Building
        GROUP BY r2.Id
    ) AS AvgPerBuilding
);
--Q26
SELECT 
    R.Id,
    R.FirstName,
    R.MiddleName,
    R.LastName,
    R.Email
FROM 
    Researcher R
WHERE 
    EXISTS (
        SELECT 1
        FROM Supervises S
        WHERE S.SupervisorId = R.Id
    );
--Q27
SELECT 
    P.Id,
    P.Title,
    (
        SELECT COUNT(*)
        FROM WorksOn W
        WHERE W.ProjectId = P.Id
    ) AS ResearcherCount
FROM 
    ResearchProject P;
--Q28
SELECT 
    MAX(Budget) AS HighestBudget
FROM 
    ResearchProject
WHERE 
    Budget < (
        SELECT MAX(Budget)
        FROM ResearchProject
    );
--Q29
SELECT DISTINCT
    r.Id,
    r.FirstName,
    r.MiddleName,
    r.LastName,
    r.Email
FROM Researcher r
WHERE EXISTS (
    SELECT 1
    FROM WorksOn w
    WHERE w.ResearcherId = r.Id
)
AND NOT EXISTS (
    SELECT 1
    FROM Publishes p
    WHERE p.ResearcherId = r.Id
);--2 rows Id= R100,Id=R105
--Q30
SELECT *
FROM Researcher
WHERE Id IN (SELECT SupervisorId FROM Supervises)
  AND Id IN (SELECT LeaderId FROM ResearchProject);--2 rows Id= R101,Id=R033
--Q31
Go
CREATE Or Alter FUNCTION fn_GetProjectActiveDays (@ProjectId VARCHAR(20))
RETURNS INT
AS
BEGIN
    RETURN (
        SELECT DATEDIFF(DAY, StartDate, COALESCE(EndDate, GETDATE()))
        FROM ResearchProject
        WHERE Id = @ProjectId
    );
END;
Go
Select*
From ResearchProject
SELECT dbo.fn_GetProjectActiveDays('P001');--544
SELECT dbo.fn_GetProjectActiveDays('P002');--1415
--Q32
Go
CREATE Or Alter FUNCTION fn_GetResearcherProjects (@ResearcherId VARCHAR(20))
RETURNS TABLE
AS
RETURN (
    SELECT 
        rp.Title,
        w.Role,
        w.HoursPerWeek
    FROM WorksOn w
    JOIN ResearchProject rp ON w.ProjectId = rp.Id
    WHERE w.ResearcherId = @ResearcherId
);
SELECT * FROM dbo.fn_GetResearcherProjects('R001');
--Q33
Go
CREATE OR ALTER FUNCTION fn_GetResearcherSummary (@ResearcherId VARCHAR(20))
RETURNS TABLE
AS
RETURN (
    SELECT
        (SELECT COUNT(*) FROM WorksOn WHERE ResearcherId = @ResearcherId) AS TotalProjects,
        (SELECT COUNT(*) FROM Publishes WHERE ResearcherId = @ResearcherId) AS TotalPublications,
        (SELECT ISNULL(SUM(HoursPerWeek), 0) FROM WorksOn WHERE ResearcherId = @ResearcherId) AS TotalHoursPerWeek,
        (SELECT ISNULL(AVG(p.CitationCount), 0)
         FROM Publishes pub
         JOIN Publication p ON pub.PublicationId = p.Id
         WHERE pub.ResearcherId = @ResearcherId) AS AvgCitationsPerPublication
);
SELECT * FROM dbo.fn_GetResearcherSummary('R001');--projects=4 , publications=1 , hoursperweek=126, avr=65
/*
When a multi-statement table-valued function is preferred over an inline table-valued function:
An inline table-valued function is a single RETURN SELECT statement and is usually faster because SQL Server optimizes it like a view. A multi-statement table-valued function is preferred when building the result requires procedural logic, such as IF/ELSE conditions, loops, intermediate variables, or inserting and updating rows across multiple steps before returning the table variable.
*/
--Q34
CREATE NONCLUSTERED INDEX IX_ResearchProject_Status_StartDate
ON ResearchProject (Status, StartDate);
SELECT Id, Title, Budget
FROM ResearchProject
WHERE Status = 'Active' AND StartDate >= '2024-01-01';--11rows
--Q35
-- 1. Difference between clustered and non-clustered index:
-- A clustered index determines the physical order of rows in the table itself, whereas a non-clustered index is a separate structure storing indexed values with pointers to the actual table rows.
-- 2. How many clustered indexes can a table have?
-- A table can have only one (1) clustered index because the physical data rows can be sorted in only one order.
-- 3. What happens to existing indexes when you create a clustered index?
-- Existing non-clustered indexes are automatically rebuilt so their row pointers/keys remain accurate after the table rows are physically reordered.
--Q36
CREATE NONCLUSTERED INDEX IX_Researcher_Email_FirstName_LastName
ON Researcher (Email)
INCLUDE (FirstName, LastName);
-- What is a covering index?
-- A covering index is a non-clustered index that includes all columns required by a query (both filter and selected columns) so the query can be satisfied directly from the index.
-- Why does it improve performance?
-- Because the index already contains all the needed columns, SQL Server does not have to go back to the main table to fetch extra data, which saves time and speeds up the query.--Q37
Go
--Q37
CREATE OR ALTER VIEW ActiveProjectSummary
AS
SELECT
    rp.Title AS ProjectTitle,
    CONCAT_WS(' ', r.FirstName, r.MiddleName, r.LastName) AS LeaderName,
    COUNT(DISTINCT w.ResearcherId) AS TeamMembersCount,
    COALESCE(SUM(w.HoursPerWeek), 0) AS TotalHoursPerWeek,
    rp.Budget AS TotalBudget
FROM ResearchProject rp
LEFT JOIN Researcher r ON rp.LeaderId = r.Id
LEFT JOIN WorksOn w ON rp.Id = w.ProjectId
WHERE rp.Status = 'Active'
GROUP BY
    rp.Id,
    rp.Title,
    r.FirstName,
    r.MiddleName,
    r.LastName,
    rp.Budget;
SELECT * FROM ActiveProjectSummary;--4O rows
--Q38
Go
CREATE OR ALTER VIEW dbo.ResearcherPublicationStats
WITH SCHEMABINDING
AS
SELECT
    r.Id AS ResearcherId,
    r.FirstName,
    r.MiddleName,
    r.LastName,
    COUNT_BIG(*) AS TotalPublications
FROM dbo.Researcher r
JOIN dbo.Publishes p ON r.Id = p.ResearcherId
GROUP BY
    r.Id,
    r.FirstName,
    r.MiddleName,
    r.LastName;
GO
CREATE UNIQUE CLUSTERED INDEX IX_ResearcherPublicationStats_ResearcherId
ON dbo.ResearcherPublicationStats (ResearcherId);
SELECT
    ResearcherId,
    CONCAT_WS(' ', FirstName, MiddleName, LastName) AS FullName,
    TotalPublications
FROM dbo.ResearcherPublicationStats;
--Q39
-- 1. Requirements and restrictions for creating an indexed view:
-- Requirements: Must create a UNIQUE CLUSTERED INDEX first, define the view with (WITH SCHEMABINDING) using two-part names (dbo.Table), use COUNT_BIG(*) instead of COUNT(*) when aggregating, and keep required session settings enabled.
-- Restrictions: Non-deterministic functions, complex expressions/expressions on grouped or aggregated columns in the SELECT list, and certain joins/subqueries are restricted; writes on base tables incur extra overhead to maintain the index.
-- 2. Performance benefits of an indexed view:
-- It materializes and stores the result set on disk with a clustered index, avoiding repeated expensive joins and aggregations on large tables and allowing additional non-clustered indexes.
-- 3. When to choose an indexed view over a regular view or a table:
-- Over a regular view: When the data is read very frequently and has heavy joins/calculations that take too long to run each time.
-- Over a table: When you want a summary table that updates itself automatically whenever the original tables change, without writing manual code or triggers.
--Q40
CREATE OR ALTER PROCEDURE dbo.AddResearcherToProject
    @ResearcherId VARCHAR(10),
    @ProjectId    VARCHAR(10),
    @JoinDate     DATE,
    @Role         VARCHAR(100),
    @HoursPerWeek INT
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Researcher WHERE Id = @ResearcherId)
        RETURN -1;
    IF NOT EXISTS (SELECT 1 FROM dbo.ResearchProject WHERE Id = @ProjectId)
        RETURN -1;
    IF EXISTS (
        SELECT 1
        FROM dbo.WorksOn
        WHERE ResearcherId = @ResearcherId
          AND ProjectId = @ProjectId
    )
        RETURN -1;
    BEGIN TRY
        INSERT INTO dbo.WorksOn (ResearcherId, ProjectId, JoinDate, Role, HoursPerWeek)
        VALUES (@ResearcherId, @ProjectId, @JoinDate, @Role, @HoursPerWeek);
        RETURN 0;
    END TRY
    BEGIN CATCH
        RETURN -1;
    END CATCH
END;
GO
INSERT INTO dbo.Researcher (Id, FirstName, MiddleName, LastName, Email, DateOfBirth, Building, RoomNumber)
VALUES ('R105', 'Omar', 'Mohamed', 'Ali', 'omar.r105@domain.com', '1996-03-15', 'Main', '105');
INSERT INTO dbo.ResearchProject (Id, Title, StartDate, EndDate, Budget, Status, LeaderId)
VALUES ('P105', 'Data Project', '2026-01-01', '2026-12-31', 40000.00, 'Active', 'R105');
DECLARE @Status INT;
EXEC @Status = dbo.AddResearcherToProject
    @ResearcherId = 'R105',
    @ProjectId    = 'P105',
    @JoinDate     = '2026-12-04',
    @Role         = 'Co-Investigator',
    @HoursPerWeek = 15;
SELECT @Status AS ReturnCode;
SELECT *
FROM dbo.WorksOn
WHERE ResearcherId = 'R105' AND ProjectId = 'P105';
--Q41
Go
CREATE Or Alter PROCEDURE UpdateProjectStatus
    @ProjectId VARCHAR(10)
AS
BEGIN
    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM ResearchProject WHERE Id = @ProjectId AND Status = 'Pending')
        BEGIN
            RAISERROR('Project not found or not Pending.', 16, 1);
            RETURN;
        END
        IF NOT EXISTS (SELECT 1 FROM WorksOn WHERE ProjectId = @ProjectId)
        BEGIN
            RAISERROR('No researcher assigned to this project.', 16, 1);
            RETURN;
        END
        IF NOT EXISTS (SELECT 1 FROM Funds WHERE ProjectId = @ProjectId)
        BEGIN
            RAISERROR('No funding source found for this project.', 16, 1);
            RETURN;
        END
        UPDATE ResearchProject
        SET Status = 'Active'
        WHERE Id = @ProjectId;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH
END;
EXEC UpdateProjectStatus 'P001';--Project not found or not Pending.
EXEC UpdateProjectStatus 'P120';--No researcher assigned to this project.
--Q42
Go
CREATE Or Alter PROCEDURE GetResearcherSummary
    @ResearcherId VARCHAR(10),
    @TotalProjects INT OUTPUT,
    @TotalPublications INT OUTPUT,
    @TotalWeeklyHours INT OUTPUT
AS
BEGIN
    SELECT 
        @TotalProjects = COUNT(DISTINCT ProjectId),
        @TotalWeeklyHours = ISNULL(SUM(HoursPerWeek), 0)
    FROM WorksOn
    WHERE ResearcherId = @ResearcherId;
    SELECT 
        @TotalPublications = COUNT(DISTINCT PublicationId)
    FROM Publishes
    WHERE ResearcherId = @ResearcherId;
END;
DECLARE @Projects INT;
DECLARE @Publications INT;
DECLARE @WeeklyHours INT;
EXEC GetResearcherSummary 
    @ResearcherId = 'R001',
    @TotalProjects = @Projects OUTPUT,
    @TotalPublications = @Publications OUTPUT,
    @TotalWeeklyHours = @WeeklyHours OUTPUT;
SELECT 
    @Projects AS TotalProjects,--4
    @Publications AS TotalPublications,--1
    @WeeklyHours AS TotalWeeklyHours;--126
--Q43
Go
CREATE Or Alter TRIGGER trg_MaxFiveProjectsPerResearcher
ON WorksOn
AFTER INSERT
AS
BEGIN
    IF EXISTS (
        SELECT 1
        FROM WorksOn w
        INNER JOIN inserted i ON w.ResearcherId = i.ResearcherId
        GROUP BY w.ResearcherId
        HAVING COUNT(DISTINCT w.ProjectId) > 5
    )
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR('A researcher cannot be assigned to more than 5 projects.', 16, 1);
    END
END;
INSERT INTO WorksOn (ResearcherId, ProjectId, JoinDate, HoursPerWeek)
VALUES ('R016', 'P006', GETDATE(), 10);
SELECT*
FROM WorksOn
--Q44
Go
Create Or ALTER TRIGGER trg_CompleteProjectOnPastEndDate
ON ResearchProject
AFTER INSERT, UPDATE
AS
BEGIN
    UPDATE rp
    SET Status = 'Completed'
    FROM ResearchProject rp
    INNER JOIN inserted i ON rp.Id = i.Id
    WHERE i.EndDate IS NOT NULL
      AND i.EndDate < CAST(GETDATE() AS DATE);
END;
SELECT Id, Title, Status, EndDate FROM ResearchProject;
UPDATE ResearchProject
SET EndDate = '2024-01-10'
WHERE Id = 'P001';
SELECT Id, Title, Status, EndDate FROM ResearchProject WHERE Id = 'P001';--Completed
-- Should this be an AFTER or INSTEAD OF trigger?
-- It should be an AFTER trigger because we want the normal INSERT or UPDATE to happen first, and then update Status to 'Completed' for rows whose EndDate is in the past without rewriting the original insert/update logic.
--Q45
Go
CREATE TABLE GrantsAudit (
    AuditId INT IDENTITY PRIMARY KEY,
    GrantId VARCHAR(10) NOT NULL,
    OldAmount DECIMAL(12,2),
    NewAmount DECIMAL(12,2),
    ModifiedBy NVARCHAR(128) NOT NULL,
    ModifiedDate DATETIME NOT NULL DEFAULT GETDATE()
);
Go
CREATE Or Alter TRIGGER trg_AuditGrantsUpdate
ON Grants
AFTER UPDATE
AS
BEGIN
    INSERT INTO GrantsAudit (GrantId, OldAmount, NewAmount, ModifiedBy, ModifiedDate)
    SELECT 
        i.Id,
        d.Amount,
        i.Amount,
        SYSTEM_USER,
        GETDATE()
    FROM inserted i
    INNER JOIN deleted d ON i.Id = d.Id;
END;
UPDATE Grants
SET Amount = Amount + 5000
WHERE Id = 'G002';
SELECT * FROM GrantsAudit;
SELECT Id, Amount FROM Grants;--70428.18(G001)
--Q46
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO ResearchProject
    (Id, Title, StartDate, EndDate, Budget, Status, LeaderId)
    VALUES
    ('P120', 'Smart Grid Research', '2026-12-05', NULL,
     100000.00, 'Pending', 'R001');
    INSERT INTO WorksOn
    (ResearcherId, ProjectId, JoinDate, Role, HoursPerWeek, ContributionPercentage)
    VALUES
    ('R001', 'P120', '2026-12-05', 'Project Leader', 20, 50.00);
    INSERT INTO Funds
    (GrantId, ProjectId, AllocationAmount, AllocationDate)
    VALUES
    ('G001', 'P120', 50000.00, '2026-12-05');
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;
    THROW;
END CATCH;
SELECT * FROM ResearchProject WHERE Id = 'P120';
SELECT * FROM WorksOn WHERE ProjectId = 'P120';
SELECT * FROM Funds WHERE ProjectId = 'P120';
--Q47
/*
ACID Properties:
1. Atomicity: All steps in a transaction succeed together or fail together (all-or-nothing).
   Example: When creating a project, assigning its leader in WorksOn, and adding funding in Funds, if any step fails, ROLLBACK prevents saving an incomplete project.
2. Consistency: A transaction keeps all database rules and constraints valid.
   Example: Inserting a non-existent ResearcherId into WorksOn or a duplicate Id in ResearchProject is rejected to protect foreign and primary keys.
3. Isolation: Concurrent transactions do not interfere with each other or read uncommitted changes.
   Example: While updating a grant amount in Grants, another query cannot read temporary uncommitted values before COMMIT.
4. Durability: Once committed, changes are permanently saved even if the system crashes.
   Example: After committing a new project or a GrantsAudit log entry, the data remains saved after a server restart.
*/
--Q48
/*
1. Which query is likely to perform better and why:
Query B (EXISTS) is generally better on large tables because it stops searching as soon as it finds the first matching row in WorksOn (short-circuit behavior) and checks existence without building a large list of values. In SQL Server, the query optimizer often converts both IN and EXISTS into similar join or semi-join execution plans, so performance can be close when data is small, while EXISTS remains more reliable on larger datasets.
2. Factors that influence the optimizer's choice:
- Available indexes on Researcher.Id, WorksOn.ResearcherId, and WorksOn.ProjectId.
- Table sizes and data selectivity (how many rows match ProjectId = 'P001').
- Up-to-date column statistics and data distribution (such as duplicate values or NULLs).
*/
--Q49
/*
Suggested Performance Optimizations:
1. Indexes on Filter and Join Columns:
Create indexes on ResearchProject(Status) (including StartDate and Title) and on foreign/join columns WorksOn(ProjectId), WorksOn(ResearcherId), and Researcher(Id) to speed up filtering, joins, and sorting instead of scanning full tables.
2. Query Rewrite / Pre-filtering Active Projects:
Filter ResearchProject for Status = 'Active' first (for example using a CTE or subquery) before joining WorksOn and Researcher so fewer rows are processed during the joins. Keep LEFT JOIN only when active projects without assigned researchers must still appear; otherwise use INNER JOIN.
3. Update Statistics and Explicit Column Selection:
Keep table statistics up to date so the query optimizer chooses an accurate execution plan, and select only the needed columns (p.Title, r.FirstName, r.LastName) rather than extra columns.
*/
--Q50
/*
1. Pros and Cons of Each Approach:
Option A (Write the query each time):
- Pros: No extra database objects to manage; quick for one-off queries.
- Cons: Poor maintainability and high risk of inconsistent logic or typos when repeated; query is parsed and compiled repeatedly.
Option B (Create a View):
- Pros: Centralized query logic makes maintenance easy; always returns fresh data directly from base tables.
- Cons: Does not precompute or store results, so performance still depends on underlying tables, joins, sorting, and indexes at runtime.
Option C (Create a Stored Procedure):
- Pros: Easy to maintain and reuse regularly; encapsulates logic cleanly, supports parameters if needed later, and always reads fresh data when executed.
- Cons: Adds a stored object to maintain; parameter sniffing or suboptimal plans can occasionally occur if data distribution changes.
Option D (Create an Indexed View):
- Pros: Can speed up read performance by materializing results on disk.
- Cons: High maintenance overhead and strict restrictions (such as SCHEMABINDING and limitations on joins, sorting, and TOP); slows down INSERT, UPDATE, and DELETE operations on base tables, and TOP 10 ordering still applies when querying the view.
2. Choice and Justification (Performance, Maintenance, Data Freshness):
Option C (Stored Procedure) is a strong choice for regularly retrieving the top 10 cited publications with their authors because it keeps data fresh on every run, centralizes maintenance in one place, and provides good runtime efficiency without the heavy write and schema restrictions of an indexed view. (Option B is also a clean alternative when a simple reusable virtual table is preferred.)
*/
