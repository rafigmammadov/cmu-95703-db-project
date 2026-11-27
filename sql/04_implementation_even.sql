-- Implementation for even numbers
-- Question 2
SELECT LEVEL AS "Level",
       LPAD(' ', 4 * (LEVEL - 1)) || e.emp_num || ': ' || e.lname || ', ' || e.fname
          AS "Employee",
       d.name AS "Department"
FROM   employee e
       JOIN department d ON e.dept_code = d.dept_code
START  WITH e.super_id IS NULL
CONNECT BY PRIOR e.emp_num = e.super_id
ORDER  SIBLINGS BY e.lname;

-- Question 4
ALTER TABLE employee ADD bonus_amt NUMBER(8,2);

UPDATE employee e
SET    bonus_amt = 200 * (SELECT COUNT(*)
                          FROM  (SELECT a.emp_num, a.proj_number
                                 FROM   assignment a
                                        JOIN project p ON a.proj_number = p.proj_number
                                 WHERE  EXTRACT(MONTH FROM p.start_date) BETWEEN 7 AND 9
                                 AND    EXTRACT(YEAR FROM p.start_date)
                                        = EXTRACT(YEAR FROM SYSDATE)
                                 GROUP  BY a.emp_num, a.proj_number
                                 HAVING SUM(a.hours_used) >= 100) b
                          WHERE  b.emp_num = e.emp_num);

COMMIT;

SELECT e.emp_num || ': ' || e.lname || ', ' || e.fname AS "Employee",
       e.title AS "Title",
       TO_CHAR(e.dob, 'DD-MON-YY') AS "DOB",
       TO_CHAR(e.hire_date, 'DD-MON-YY') AS "Hired",
       NVL(TO_CHAR(e.super_id), '---') AS "Super",
       e.dept_code AS "Dept",
       TO_CHAR(e.bonus_amt, '$9,990') AS "Bonus"
FROM   employee e
ORDER  BY e.emp_num;

-- Question 6
SELECT p.proj_number || ': ' || p.title AS "Project",
       TO_CHAR(p.start_date, 'DD-MON-YY') AS "Start Date",
       NVL2(p.total_cost, 'completed', 'on-going') AS "Status",
       COUNT(DISTINCT TRUNC(a.date_assigned, 'MONTH')) AS "Months Worked",
       MONTHS_BETWEEN(MAX(TRUNC(a.date_assigned, 'MONTH')),
                      MIN(TRUNC(a.date_assigned, 'MONTH'))) + 1 AS "Months Spanned"
FROM   project p
       JOIN assignment a ON p.proj_number = a.proj_number
GROUP  BY p.proj_number, p.title, p.start_date, p.total_cost
HAVING COUNT(DISTINCT TRUNC(a.date_assigned, 'MONTH'))
       < MONTHS_BETWEEN(MAX(TRUNC(a.date_assigned, 'MONTH')),
                        MIN(TRUNC(a.date_assigned, 'MONTH'))) + 1
ORDER  BY p.proj_number;

-- Question 8
SELECT DECODE(e.emp_num, NULL, '# of Trainings:',
              e.emp_num || ': ' || e.lname || ', ' || e.fname) AS "Employee",
       SUM(CASE WHEN t.code = 'SQL'  THEN 1 ELSE 0 END) AS "SQL",
       SUM(CASE WHEN t.code = 'PBI'  THEN 1 ELSE 0 END) AS "PowerBI",
       SUM(CASE WHEN t.code = 'PY'   THEN 1 ELSE 0 END) AS "Python",
       SUM(CASE WHEN t.code = 'JAVA' THEN 1 ELSE 0 END) AS "Java",
       SUM(CASE WHEN t.code = 'FIN'  THEN 1 ELSE 0 END) AS "Finance",
       SUM(CASE WHEN t.code = 'PM'   THEN 1 ELSE 0 END) AS "PM",
       SUM(CASE WHEN t.code = 'AWS'  THEN 1 ELSE 0 END) AS "AWS",
       COUNT(DISTINCT t.code) AS "# of Skills"
FROM   employee e
       LEFT JOIN training t ON e.emp_num = t.emp_num
GROUP  BY ROLLUP((e.emp_num, e.lname, e.fname))
ORDER  BY e.emp_num;

-- Question 10
SELECT a.proj_number || ': ' || p.title AS "Project",
       COUNT(DISTINCT TRUNC(a.date_assigned, 'MM')) AS "Months",
       TRUNC(COUNT(*) / COUNT(DISTINCT TRUNC(a.date_assigned, 'MM')))
          AS "Avg Employees/Month",
       TRUNC(SUM(NVL(a.date_ended, TRUNC(SYSDATE)) - a.date_assigned + 1)
             / COUNT(DISTINCT TRUNC(a.date_assigned, 'MM')))
          AS "Avg Days/Month"
FROM   assignment a
       JOIN project p ON a.proj_number = p.proj_number
GROUP  BY a.proj_number, p.title
HAVING COUNT(DISTINCT TRUNC(a.date_assigned, 'MM')) >= 3
ORDER  BY a.proj_number;

-- Question 12
SELECT client_type AS "Client Type",
       COUNT(DISTINCT client_id) AS "Clients",
       COUNT(proj_number) AS "Projects"
FROM  (SELECT c.client_id, p.proj_number,
              CASE WHEN c.web_address IS NULL THEN 'Not Available'
                   WHEN LOWER(c.web_address) LIKE '%.edu%' THEN 'edu'
                   WHEN LOWER(c.web_address) LIKE '%.gov%' THEN 'gov'
                   WHEN LOWER(c.web_address) LIKE '%.org%' THEN 'org'
                   WHEN LOWER(c.web_address) LIKE '%.com%' THEN 'com'
                   ELSE 'Other'
              END AS client_type
       FROM   client c
              LEFT JOIN project p ON c.client_id = p.client_id)
GROUP  BY client_type
ORDER  BY client_type;

-- Question 14
SELECT NVL(s.category, 'Grand Total') AS "Skill Category",
       COUNT(DISTINCT t.train_num) AS "Trainings",
       COUNT(DISTINCT p.proj_number) AS "Projects"
FROM   skill s
       LEFT JOIN training t ON s.code = t.code
       LEFT JOIN project p ON s.code = p.code
GROUP  BY ROLLUP(s.category)
ORDER  BY s.category;