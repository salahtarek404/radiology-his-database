-- =====================================================================
-- Radiology Hospital Information System (HIS)
-- MySQL 8.x / MariaDB 10.x, InnoDB, utf8mb4
-- 19 tables (13 entity + 5 multivalued + 1 M:N junction), 25 foreign keys
-- Rebuilt from Radiology_HIS_Report.docx (sections 2-7).
-- =====================================================================

DROP DATABASE IF EXISTS radiology_his;
CREATE DATABASE radiology_his CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE radiology_his;

-- ---------------------------------------------------------------------
-- 1. Tables without outgoing foreign keys
-- ---------------------------------------------------------------------

CREATE TABLE `User` (
    User_ID     INT NOT NULL AUTO_INCREMENT,
    Username    VARCHAR(50)  NOT NULL,
    Email       VARCHAR(100) NOT NULL,
    Password    VARCHAR(255) NOT NULL,            -- store a hash, never plain text
    Role        VARCHAR(20)  NOT NULL,
    Created_At  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (User_ID),
    UNIQUE KEY uq_user_username (Username),
    UNIQUE KEY uq_user_email (Email),
    CONSTRAINT chk_user_role CHECK (Role IN ('doctor', 'patient', 'nurse', 'admin'))
) ENGINE=InnoDB;

CREATE TABLE Hospital (
    Hospital_ID       INT NOT NULL AUTO_INCREMENT,
    Hospital_Name     VARCHAR(150) NOT NULL,
    Address           VARCHAR(200) NOT NULL,
    Established_Date  DATE,
    Latitude          DECIMAL(10,7),
    Longitude         DECIMAL(10,7),
    Number_of_Rooms   INT,
    PRIMARY KEY (Hospital_ID),
    CONSTRAINT chk_hospital_lat  CHECK (Latitude  BETWEEN -90  AND 90),
    CONSTRAINT chk_hospital_lon  CHECK (Longitude BETWEEN -180 AND 180),
    CONSTRAINT chk_hospital_rooms CHECK (Number_of_Rooms IS NULL OR Number_of_Rooms >= 0)
) ENGINE=InnoDB;

CREATE TABLE Room (
    Room_ID             INT NOT NULL AUTO_INCREMENT,
    Room_Number         VARCHAR(20) NOT NULL,
    Room_Type           VARCHAR(50),
    Availability_Status VARCHAR(20) NOT NULL DEFAULT 'available',
    PRIMARY KEY (Room_ID),
    UNIQUE KEY uq_room_number (Room_Number),
    CONSTRAINT chk_room_status CHECK (Availability_Status IN ('available', 'occupied', 'maintenance'))
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 2. Department (chairman FK is added later: circular dependency with Doctor)
-- ---------------------------------------------------------------------

CREATE TABLE Department (
    Department_ID           INT NOT NULL AUTO_INCREMENT,
    Department_Code         VARCHAR(20)  NOT NULL,
    Department_Name         VARCHAR(100) NOT NULL,
    Hospital_ID             INT NOT NULL,                 -- contains
    Chairman_Doctor_ID      INT NULL,                     -- chairman_of (1:1)
    Supervision_Start_Date  DATE,
    PRIMARY KEY (Department_ID),
    UNIQUE KEY uq_department_code (Department_Code),
    UNIQUE KEY uq_department_name (Department_Name),
    UNIQUE KEY uq_department_chairman (Chairman_Doctor_ID),
    CONSTRAINT fk_department_hospital FOREIGN KEY (Hospital_ID)
        REFERENCES Hospital(Hospital_ID) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 3. Doctor, Patient, Nurse
-- ---------------------------------------------------------------------

CREATE TABLE Doctor (
    Doctor_ID        INT NOT NULL AUTO_INCREMENT,
    SSN              VARCHAR(20) NOT NULL,
    First_Name       VARCHAR(50) NOT NULL,
    Last_Name        VARCHAR(50) NOT NULL,
    Gender           CHAR(1)     NOT NULL,
    Birth_Date       DATE,
    Specialization   VARCHAR(100),
    Degree           VARCHAR(50),
    Join_Date        DATE,
    Department_ID    INT NOT NULL,                 -- join
    Hospital_ID      INT NOT NULL,                 -- works_at
    Work_Start_Date  DATE,                         -- works_at attribute
    User_ID          INT NULL,                     -- has_account (1:1)
    PRIMARY KEY (Doctor_ID),
    UNIQUE KEY uq_doctor_ssn (SSN),
    UNIQUE KEY uq_doctor_user (User_ID),
    CONSTRAINT chk_doctor_gender CHECK (Gender IN ('M', 'F')),
    CONSTRAINT fk_doctor_department FOREIGN KEY (Department_ID)
        REFERENCES Department(Department_ID) ON DELETE RESTRICT,
    CONSTRAINT fk_doctor_hospital FOREIGN KEY (Hospital_ID)
        REFERENCES Hospital(Hospital_ID) ON DELETE RESTRICT,
    CONSTRAINT fk_doctor_user FOREIGN KEY (User_ID)
        REFERENCES `User`(User_ID) ON DELETE SET NULL
) ENGINE=InnoDB;

-- Resolve the Department <-> Doctor circular dependency
ALTER TABLE Department
    ADD CONSTRAINT fk_department_chairman FOREIGN KEY (Chairman_Doctor_ID)
        REFERENCES Doctor(Doctor_ID) ON DELETE SET NULL;

CREATE TABLE Patient (
    Patient_ID       INT NOT NULL AUTO_INCREMENT,
    SSN              VARCHAR(20) NOT NULL,
    First_Name       VARCHAR(50) NOT NULL,
    Last_Name        VARCHAR(50) NOT NULL,
    Gender           CHAR(1)     NOT NULL,
    Birth_Date       DATE,
    Address          VARCHAR(200),
    Medical_History  TEXT,
    Blood_Pressure   VARCHAR(20),                  -- Medical_Status component
    Heart_Rate       INT,                          -- Medical_Status component
    Temperature      DECIMAL(4,1),                 -- Medical_Status component
    Admission_Date   DATE,                         -- admitted_to attribute
    Department_ID    INT NOT NULL,                 -- admitted_to
    User_ID          INT NULL,                     -- has_account (1:1)
    PRIMARY KEY (Patient_ID),
    UNIQUE KEY uq_patient_ssn (SSN),
    UNIQUE KEY uq_patient_user (User_ID),
    CONSTRAINT chk_patient_gender CHECK (Gender IN ('M', 'F')),
    CONSTRAINT chk_patient_hr CHECK (Heart_Rate IS NULL OR Heart_Rate BETWEEN 20 AND 300),
    CONSTRAINT chk_patient_temp CHECK (Temperature IS NULL OR Temperature BETWEEN 25.0 AND 45.0),
    CONSTRAINT fk_patient_department FOREIGN KEY (Department_ID)
        REFERENCES Department(Department_ID) ON DELETE RESTRICT,
    CONSTRAINT fk_patient_user FOREIGN KEY (User_ID)
        REFERENCES `User`(User_ID) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE TABLE Nurse (
    Nurse_ID        INT NOT NULL AUTO_INCREMENT,
    SSN             VARCHAR(20) NOT NULL,
    First_Name      VARCHAR(50) NOT NULL,
    Last_Name       VARCHAR(50) NOT NULL,
    Gender          CHAR(1)     NOT NULL,
    Birth_Date      DATE,
    Specialization  VARCHAR(100),
    User_ID         INT NULL,                      -- has_account (1:1)
    PRIMARY KEY (Nurse_ID),
    UNIQUE KEY uq_nurse_ssn (SSN),
    UNIQUE KEY uq_nurse_user (User_ID),
    CONSTRAINT chk_nurse_gender CHECK (Gender IN ('M', 'F')),
    CONSTRAINT fk_nurse_user FOREIGN KEY (User_ID)
        REFERENCES `User`(User_ID) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 4. Multivalued attribute tables
-- ---------------------------------------------------------------------

CREATE TABLE Hospital_Phone (
    Hospital_ID  INT NOT NULL,
    Phone        VARCHAR(20) NOT NULL,
    PRIMARY KEY (Hospital_ID, Phone),
    CONSTRAINT fk_hphone_hospital FOREIGN KEY (Hospital_ID)
        REFERENCES Hospital(Hospital_ID) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Doctor_Phone (
    Doctor_ID  INT NOT NULL,
    Phone      VARCHAR(20) NOT NULL,
    PRIMARY KEY (Doctor_ID, Phone),
    CONSTRAINT fk_dphone_doctor FOREIGN KEY (Doctor_ID)
        REFERENCES Doctor(Doctor_ID) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Patient_Phone (
    Patient_ID  INT NOT NULL,
    Phone       VARCHAR(20) NOT NULL,
    PRIMARY KEY (Patient_ID, Phone),
    CONSTRAINT fk_pphone_patient FOREIGN KEY (Patient_ID)
        REFERENCES Patient(Patient_ID) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Nurse_Phone (
    Nurse_ID  INT NOT NULL,
    Phone     VARCHAR(20) NOT NULL,
    PRIMARY KEY (Nurse_ID, Phone),
    CONSTRAINT fk_nphone_nurse FOREIGN KEY (Nurse_ID)
        REFERENCES Nurse(Nurse_ID) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE Department_Location (
    Department_ID  INT NOT NULL,
    Location       VARCHAR(150) NOT NULL,
    PRIMARY KEY (Department_ID, Location),
    CONSTRAINT fk_dloc_department FOREIGN KEY (Department_ID)
        REFERENCES Department(Department_ID) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 5. M:N junction: examines
-- ---------------------------------------------------------------------

CREATE TABLE Doctor_Examines_Patient (
    Doctor_ID         INT NOT NULL,
    Patient_ID        INT NOT NULL,
    Hours_Per_Week    DECIMAL(5,2) NOT NULL,
    Examination_Date  DATE NOT NULL,
    PRIMARY KEY (Doctor_ID, Patient_ID),
    CONSTRAINT chk_examines_hours CHECK (Hours_Per_Week >= 0 AND Hours_Per_Week <= 168),
    CONSTRAINT fk_examines_doctor FOREIGN KEY (Doctor_ID)
        REFERENCES Doctor(Doctor_ID) ON DELETE CASCADE,
    CONSTRAINT fk_examines_patient FOREIGN KEY (Patient_ID)
        REFERENCES Patient(Patient_ID) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 6. Appointment workflow
-- ---------------------------------------------------------------------

CREATE TABLE Appointment (
    Appointment_ID     INT NOT NULL AUTO_INCREMENT,
    Patient_ID         INT NOT NULL,               -- books
    Doctor_ID          INT NOT NULL,               -- handles
    Room_ID            INT NOT NULL,               -- assigned to
    Appointment_Date   DATE NOT NULL,
    Appointment_Time   TIME NOT NULL,
    Status             VARCHAR(30) NOT NULL DEFAULT 'scheduled',
    Payment_Status     VARCHAR(20) NOT NULL DEFAULT 'unpaid',  -- denormalized, see report 7.4
    Cancellation_Date  DATE NULL,
    PRIMARY KEY (Appointment_ID),
    UNIQUE KEY uq_appointment_room_slot (Room_ID, Appointment_Date, Appointment_Time),
    CONSTRAINT chk_appt_status CHECK (Status IN ('scheduled', 'completed', 'cancelled', 'no_show')),
    CONSTRAINT chk_appt_payment CHECK (Payment_Status IN ('unpaid', 'paid', 'refunded')),
    CONSTRAINT fk_appt_patient FOREIGN KEY (Patient_ID)
        REFERENCES Patient(Patient_ID) ON DELETE RESTRICT,
    CONSTRAINT fk_appt_doctor FOREIGN KEY (Doctor_ID)
        REFERENCES Doctor(Doctor_ID) ON DELETE RESTRICT,
    CONSTRAINT fk_appt_room FOREIGN KEY (Room_ID)
        REFERENCES Room(Room_ID) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE Payment (
    Payment_ID      INT NOT NULL AUTO_INCREMENT,
    Appointment_ID  INT NOT NULL,                  -- has (1:1)
    Amount          DECIMAL(10,2) NOT NULL,
    Payment_Method  VARCHAR(30),
    Payment_Date    DATE,
    Refund_Status   VARCHAR(20) NOT NULL DEFAULT 'none',
    Refund_Amount   DECIMAL(10,2) NOT NULL DEFAULT 0,
    PRIMARY KEY (Payment_ID),
    UNIQUE KEY uq_payment_appointment (Appointment_ID),
    CONSTRAINT chk_payment_amount CHECK (Amount >= 0),
    CONSTRAINT chk_payment_refund CHECK (Refund_Amount >= 0 AND Refund_Amount <= Amount),
    CONSTRAINT chk_payment_refund_status CHECK (Refund_Status IN ('none', 'requested', 'refunded')),
    CONSTRAINT fk_payment_appointment FOREIGN KEY (Appointment_ID)
        REFERENCES Appointment(Appointment_ID) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 7. Scans, reports, prescriptions
-- ---------------------------------------------------------------------

CREATE TABLE Scan (
    Scan_ID        INT NOT NULL AUTO_INCREMENT,
    Patient_ID     INT NOT NULL,                   -- undergoes
    Doctor_ID      INT NOT NULL,                   -- requests
    Scan_Type      VARCHAR(50) NOT NULL,
    Scan_Date      DATE NOT NULL,
    Result_Status  VARCHAR(30) NOT NULL DEFAULT 'pending',
    PRIMARY KEY (Scan_ID),
    CONSTRAINT chk_scan_status CHECK (Result_Status IN ('pending', 'ready', 'reviewed')),
    CONSTRAINT fk_scan_patient FOREIGN KEY (Patient_ID)
        REFERENCES Patient(Patient_ID) ON DELETE RESTRICT,
    CONSTRAINT fk_scan_doctor FOREIGN KEY (Doctor_ID)
        REFERENCES Doctor(Doctor_ID) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE Report (
    Report_ID        INT NOT NULL AUTO_INCREMENT,
    Scan_ID          INT NOT NULL,                 -- generates (1:1)
    Diagnosis        TEXT,
    Recommendations  TEXT,
    Created_At       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (Report_ID),
    UNIQUE KEY uq_report_scan (Scan_ID),
    CONSTRAINT fk_report_scan FOREIGN KEY (Scan_ID)
        REFERENCES Scan(Scan_ID) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE Prescription (
    Prescription_ID    INT NOT NULL AUTO_INCREMENT,
    Doctor_ID          INT NOT NULL,               -- prescribes
    Patient_ID         INT NOT NULL,               -- receives
    Medication_Name    VARCHAR(100) NOT NULL,
    Dose               VARCHAR(50),
    Times_Per_Day      INT,
    Start_Date         DATE,
    End_Date           DATE,
    Prescription_Date  DATE NOT NULL,
    PRIMARY KEY (Prescription_ID),
    CONSTRAINT chk_presc_times CHECK (Times_Per_Day IS NULL OR Times_Per_Day > 0),
    CONSTRAINT chk_presc_dates CHECK (End_Date IS NULL OR Start_Date IS NULL OR End_Date >= Start_Date),
    CONSTRAINT fk_presc_doctor FOREIGN KEY (Doctor_ID)
        REFERENCES Doctor(Doctor_ID) ON DELETE RESTRICT,
    CONSTRAINT fk_presc_patient FOREIGN KEY (Patient_ID)
        REFERENCES Patient(Patient_ID) ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE Contact_Inquiry (
    Inquiry_ID       INT NOT NULL AUTO_INCREMENT,
    User_ID          INT NULL,                     -- submits (nullable: guests allowed)
    Subject          VARCHAR(200) NOT NULL,
    Message          TEXT NOT NULL,
    From_Name        VARCHAR(100) NOT NULL,
    From_Email       VARCHAR(100) NOT NULL,
    From_Phone       VARCHAR(20),
    Submission_Date  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    Status           VARCHAR(20) NOT NULL DEFAULT 'new',
    PRIMARY KEY (Inquiry_ID),
    CONSTRAINT chk_inquiry_status CHECK (Status IN ('new', 'in_progress', 'resolved')),
    CONSTRAINT fk_inquiry_user FOREIGN KEY (User_ID)
        REFERENCES `User`(User_ID) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- 8. Indexes (foreign-key columns are indexed automatically by InnoDB)
-- ---------------------------------------------------------------------

CREATE INDEX idx_hospital_geo        ON Hospital (Latitude, Longitude);   -- report 7.6
CREATE INDEX idx_appt_date           ON Appointment (Appointment_Date, Appointment_Time);
CREATE INDEX idx_appt_patient_date   ON Appointment (Patient_ID, Appointment_Date);
CREATE INDEX idx_scan_date           ON Scan (Scan_Date);
CREATE INDEX idx_patient_name        ON Patient (Last_Name, First_Name);
CREATE INDEX idx_doctor_name         ON Doctor (Last_Name, First_Name);
CREATE INDEX idx_inquiry_status      ON Contact_Inquiry (Status, Submission_Date);

-- =====================================================================
-- SAMPLE DATA (fictional)
-- =====================================================================

INSERT INTO `User` (Username, Email, Password, Role) VALUES
 ('dr.hassan',  'hassan@example.com',  'HASH_PLACEHOLDER_1', 'doctor'),
 ('dr.mona',    'mona@example.com',    'HASH_PLACEHOLDER_2', 'doctor'),
 ('p.omar',     'omar@example.com',    'HASH_PLACEHOLDER_3', 'patient'),
 ('n.sara',     'sara@example.com',    'HASH_PLACEHOLDER_4', 'nurse'),
 ('guest.user', 'guest@example.com',   'HASH_PLACEHOLDER_5', 'patient');

INSERT INTO Hospital (Hospital_Name, Address, Established_Date, Latitude, Longitude, Number_of_Rooms) VALUES
 ('Nile General Hospital', '12 Corniche St, Cairo', '1998-05-01', 30.0444000, 31.2357000, 120),
 ('Delta Medical Center',  '5 University Rd, Mansoura', '2010-09-15', 31.0409000, 31.3785000, 80);

INSERT INTO Hospital_Phone VALUES
 (1, '+20-2-5550100'), (1, '+20-2-5550101'), (2, '+20-50-5550200');

INSERT INTO Room (Room_Number, Room_Type, Availability_Status) VALUES
 ('R-101', 'X-Ray', 'available'),
 ('R-102', 'MRI',   'available'),
 ('R-103', 'CT',    'maintenance');

INSERT INTO Department (Department_Code, Department_Name, Hospital_ID) VALUES
 ('RAD', 'Radiology', 1),
 ('CAR', 'Cardiology', 1),
 ('RAD2', 'Radiology (Delta)', 2);

INSERT INTO Department_Location VALUES
 (1, 'Building A, Floor 1'), (1, 'Building A, Floor 2'), (2, 'Building B, Floor 3');

INSERT INTO Doctor (SSN, First_Name, Last_Name, Gender, Birth_Date, Specialization, Degree, Join_Date,
                    Department_ID, Hospital_ID, Work_Start_Date, User_ID) VALUES
 ('29001010100011', 'Hassan', 'Ali',  'M', '1980-03-14', 'Diagnostic Radiology', 'MD', '2008-01-10', 1, 1, '2008-01-10', 1),
 ('29001010100022', 'Mona',   'Said', 'F', '1985-07-02', 'Interventional Radiology', 'PhD', '2012-06-01', 1, 1, '2012-06-01', 2),
 ('29001010100033', 'Khaled', 'Nabil','M', '1978-11-20', 'Cardiology', 'MD', '2005-09-01', 2, 1, '2005-09-01', NULL);

UPDATE Department SET Chairman_Doctor_ID = 1, Supervision_Start_Date = '2018-01-01' WHERE Department_ID = 1;
UPDATE Department SET Chairman_Doctor_ID = 3, Supervision_Start_Date = '2020-03-01' WHERE Department_ID = 2;

INSERT INTO Doctor_Phone VALUES (1, '+20-100-1110001'), (2, '+20-100-1110002'), (3, '+20-100-1110003');

INSERT INTO Patient (SSN, First_Name, Last_Name, Gender, Birth_Date, Address, Medical_History,
                     Blood_Pressure, Heart_Rate, Temperature, Admission_Date, Department_ID, User_ID) VALUES
 ('30001010100011', 'Omar',  'Fathy', 'M', '1990-02-11', '3 Garden St, Cairo',  'Asthma',            '120/80', 72, 36.8, '2026-11-01', 1, 3),
 ('30001010100022', 'Laila', 'Samir', 'F', '1975-09-30', '9 Palm Ave, Giza',    'Hypertension',      '140/90', 85, 37.1, '2026-11-05', 2, NULL),
 ('30001010100033', 'Youssef','Adel', 'M', '2001-12-05', '27 Lake Rd, Cairo',   NULL,                '118/76', 68, 36.6, '2026-12-01', 1, 5);

INSERT INTO Patient_Phone VALUES (1, '+20-111-2220001'), (2, '+20-111-2220002'), (2, '+20-111-2220003'), (3, '+20-111-2220004');

INSERT INTO Nurse (SSN, First_Name, Last_Name, Gender, Birth_Date, Specialization, User_ID) VALUES
 ('29501010100011', 'Sara', 'Mahmoud', 'F', '1992-04-18', 'Radiology nursing', 4);
INSERT INTO Nurse_Phone VALUES (1, '+20-122-3330001');

INSERT INTO Doctor_Examines_Patient VALUES
 (1, 1, 4.00, '2026-11-02'),
 (1, 3, 2.50, '2026-12-02'),
 (3, 2, 3.00, '2026-11-06');

INSERT INTO Appointment (Patient_ID, Doctor_ID, Room_ID, Appointment_Date, Appointment_Time, Status, Payment_Status, Cancellation_Date) VALUES
 (1, 1, 1, '2026-12-10', '09:00:00', 'completed', 'paid',     NULL),
 (3, 2, 2, '2026-12-11', '10:30:00', 'scheduled', 'unpaid',   NULL),
 (2, 1, 1, '2026-12-12', '11:00:00', 'cancelled', 'refunded', '2026-12-09');

INSERT INTO Payment (Appointment_ID, Amount, Payment_Method, Payment_Date, Refund_Status, Refund_Amount) VALUES
 (1, 500.00, 'card', '2026-12-09', 'none', 0.00),
 (3, 800.00, 'cash', '2026-12-08', 'refunded', 800.00);

INSERT INTO Scan (Patient_ID, Doctor_ID, Scan_Type, Scan_Date, Result_Status) VALUES
 (1, 1, 'Chest X-Ray', '2026-12-10', 'reviewed'),
 (3, 2, 'Brain MRI',   '2026-12-11', 'pending');

INSERT INTO Report (Scan_ID, Diagnosis, Recommendations) VALUES
 (1, 'No acute abnormality.', 'Routine follow-up in 12 months.');

INSERT INTO Prescription (Doctor_ID, Patient_ID, Medication_Name, Dose, Times_Per_Day, Start_Date, End_Date, Prescription_Date) VALUES
 (1, 1, 'Salbutamol inhaler', '2 puffs', 3, '2026-12-10', '2026-12-24', '2026-12-10'),
 (3, 2, 'Amlodipine', '5 mg', 1, '2026-11-06', NULL, '2026-11-06');

INSERT INTO Contact_Inquiry (User_ID, Subject, Message, From_Name, From_Email, From_Phone, Status) VALUES
 (3,    'Appointment question', 'Can I reschedule my MRI?', 'Omar Fathy', 'omar@example.com', '+20-111-2220001', 'new'),
 (NULL, 'Opening hours',        'What are your weekend hours?', 'Visitor', 'visitor@example.com', NULL, 'resolved');

-- =====================================================================
-- EXAMPLE QUERIES
-- =====================================================================

-- Q1. Upcoming appointments with patient, doctor, and room
SELECT a.Appointment_ID, a.Appointment_Date, a.Appointment_Time,
       CONCAT(p.First_Name, ' ', p.Last_Name) AS patient,
       CONCAT(d.First_Name, ' ', d.Last_Name) AS doctor,
       r.Room_Number, r.Room_Type, a.Status
FROM Appointment a
JOIN Patient p ON p.Patient_ID = a.Patient_ID
JOIN Doctor  d ON d.Doctor_ID  = a.Doctor_ID
JOIN Room    r ON r.Room_ID    = a.Room_ID
WHERE a.Status = 'scheduled'
ORDER BY a.Appointment_Date, a.Appointment_Time;

-- Q2. Department chairmen and their hospital
SELECT dep.Department_Name, h.Hospital_Name,
       CONCAT(d.First_Name, ' ', d.Last_Name) AS chairman,
       dep.Supervision_Start_Date
FROM Department dep
JOIN Hospital h ON h.Hospital_ID = dep.Hospital_ID
LEFT JOIN Doctor d ON d.Doctor_ID = dep.Chairman_Doctor_ID;

-- Q3. Scans awaiting a report
SELECT s.Scan_ID, s.Scan_Type, s.Scan_Date, CONCAT(p.First_Name, ' ', p.Last_Name) AS patient
FROM Scan s
JOIN Patient p ON p.Patient_ID = s.Patient_ID
LEFT JOIN Report r ON r.Scan_ID = s.Scan_ID
WHERE r.Report_ID IS NULL;

-- Q4. Revenue per month, net of refunds
SELECT DATE_FORMAT(Payment_Date, '%Y-%m') AS month,
       SUM(Amount) AS gross, SUM(Refund_Amount) AS refunded, SUM(Amount - Refund_Amount) AS net
FROM Payment
GROUP BY DATE_FORMAT(Payment_Date, '%Y-%m')
ORDER BY month;

-- Q5. Weekly examination hours per doctor
SELECT CONCAT(d.First_Name, ' ', d.Last_Name) AS doctor,
       COUNT(*) AS patients, SUM(e.Hours_Per_Week) AS hours_per_week
FROM Doctor_Examines_Patient e
JOIN Doctor d ON d.Doctor_ID = e.Doctor_ID
GROUP BY d.Doctor_ID, d.First_Name, d.Last_Name;

-- Q6. Nearest hospitals to a point (Haversine, km)
SET @lat = 30.05, @lon = 31.25;
SELECT Hospital_Name,
       6371 * 2 * ASIN(SQRT(
           POWER(SIN(RADIANS(Latitude - @lat) / 2), 2) +
           COS(RADIANS(@lat)) * COS(RADIANS(Latitude)) *
           POWER(SIN(RADIANS(Longitude - @lon) / 2), 2)
       )) AS distance_km
FROM Hospital
ORDER BY distance_km
LIMIT 5;

-- Q7. Appointments where Payment_Status disagrees with the Payment row (consistency check, report 7.4)
SELECT a.Appointment_ID, a.Payment_Status, p.Refund_Status
FROM Appointment a
LEFT JOIN Payment p ON p.Appointment_ID = a.Appointment_ID
WHERE (a.Payment_Status = 'unpaid'   AND p.Payment_ID IS NOT NULL)
   OR (a.Payment_Status = 'paid'     AND p.Payment_ID IS NULL)
   OR (a.Payment_Status = 'refunded' AND COALESCE(p.Refund_Status, 'none') <> 'refunded');
