-- clinic_booking_system.sql
-- Clinic Booking System - full schema
-- MySQL (InnoDB, utf8mb4)
SET FOREIGN_KEY_CHECKS = 0;

CREATE DATABASE IF NOT EXISTS clinic_booking CHARACTER SET = 'utf8mb4' COLLATE = 'utf8mb4_unicode_ci';
USE clinic_booking;

-- -------------------------------------------------------
-- Table: patients
-- Stores patient core info
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS patients (
    patient_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    date_of_birth DATE NOT NULL,
    gender ENUM('male','female','other') DEFAULT 'other',
    email VARCHAR(255),
    phone VARCHAR(30) NOT NULL,
    address TEXT,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE (email),
    UNIQUE (phone)
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: patient_insurance (one-to-one-ish: a patient may have one active insurance entry)
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS patient_insurance (
    insurance_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    patient_id INT UNSIGNED NOT NULL UNIQUE,
    provider_name VARCHAR(200) NOT NULL,
    policy_number VARCHAR(100) NOT NULL,
    valid_from DATE,
    valid_to DATE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id) 
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: doctors
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS doctors (
    doctor_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    email VARCHAR(255),
    phone VARCHAR(30),
    hire_date DATE,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    UNIQUE (email),
    UNIQUE (phone)
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: specialties
-- Example: Cardiology, Pediatrics, Dermatology
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS specialties (
    specialty_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Junction table: doctor_specialties (many-to-many)
-- A doctor can have multiple specialties; a specialty can have many doctors.
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS doctor_specialties (
    doctor_id INT UNSIGNED NOT NULL,
    specialty_id INT UNSIGNED NOT NULL,
    assigned_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (doctor_id, specialty_id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (specialty_id) REFERENCES specialties(specialty_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: rooms
-- Optional: a room where appointments take place (e.g., "Consult Room 1")
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS rooms (
    room_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    room_code VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255),
    is_available TINYINT(1) NOT NULL DEFAULT 1
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: services
-- Examples: "General Consultation", "Blood Test", "Vaccination"
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS services (
    service_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(150) NOT NULL,
    description TEXT,
    base_price DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    UNIQUE (name)
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: appointments
-- Core appointment table (one-to-many: patients -> appointments; doctors -> appointments)
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS appointments (
    appointment_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    patient_id INT UNSIGNED NOT NULL,
    doctor_id INT UNSIGNED NOT NULL,
    room_id INT UNSIGNED,
    appointment_date DATE NOT NULL,
    appointment_start TIME NOT NULL,
    appointment_end TIME NOT NULL,
    status ENUM('scheduled','checked_in','in_progress','completed','cancelled','no_show') 
        NOT NULL DEFAULT 'scheduled',
    reason TEXT,
    created_by_staff_id INT UNSIGNED,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    CONSTRAINT chk_time_order CHECK (appointment_end > appointment_start),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    FOREIGN KEY (room_id) REFERENCES rooms(room_id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Junction table: appointment_services (many-to-many)
-- Appointment may include multiple services; services may be used in many appointments.
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS appointment_services (
    appointment_id INT UNSIGNED NOT NULL,
    service_id INT UNSIGNED NOT NULL,
    quantity INT UNSIGNED NOT NULL DEFAULT 1,
    unit_price DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (appointment_id, service_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (service_id) REFERENCES services(service_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: staff
-- Clinic staff (receptionists, nurses, admin)
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS staff (
    staff_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    role VARCHAR(100) NOT NULL,
    email VARCHAR(255),
    phone VARCHAR(30),
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (email)
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: doctor_schedule
-- Tracks a doctor's working schedule / availability blocks (one-to-many)
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS doctor_schedule (
    schedule_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    doctor_id INT UNSIGNED NOT NULL,
    work_day ENUM('monday','tuesday','wednesday','thursday','friday','saturday','sunday') NOT NULL,
    start_time TIME NOT NULL,
    end_time TIME NOT NULL,
    is_active TINYINT(1) NOT NULL DEFAULT 1,
    UNIQUE (doctor_id, work_day, start_time, end_time),
    FOREIGN KEY (doctor_id) REFERENCES doctors(doctor_id) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_schedule_order CHECK (end_time > start_time)
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: appointment_notes
-- One-to-many: appointment -> notes (doctor or staff notes)
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS appointment_notes (
    note_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    appointment_id INT UNSIGNED NOT NULL,
    staff_id INT UNSIGNED,
    note_text TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (staff_id) REFERENCES staff(staff_id) ON DELETE SET NULL ON UPDATE CASCADE
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: prescriptions
-- Link prescriptions to appointments (one-to-many)
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS prescriptions (
    prescription_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    appointment_id INT UNSIGNED NOT NULL,
    prescribed_by INT UNSIGNED NOT NULL, -- doctor id
    issue_date DATE NOT NULL DEFAULT CURRENT_DATE,
    instructions TEXT,
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (prescribed_by) REFERENCES doctors(doctor_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: medications (list of possible meds)
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS medications (
    medication_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    UNIQUE (name)
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Junction: prescription_medications (meds per prescription)
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS prescription_medications (
    prescription_id INT UNSIGNED NOT NULL,
    medication_id INT UNSIGNED NOT NULL,
    dosage VARCHAR(100),
    frequency VARCHAR(100),
    duration VARCHAR(100),
    PRIMARY KEY (prescription_id, medication_id),
    FOREIGN KEY (prescription_id) REFERENCES prescriptions(prescription_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (medication_id) REFERENCES medications(medication_id) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: invoices
-- One-to-one-ish with appointment (an appointment can generate an invoice)
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS invoices (
    invoice_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    appointment_id INT UNSIGNED NOT NULL UNIQUE,
    invoice_date DATE NOT NULL DEFAULT CURRENT_DATE,
    subtotal DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    tax DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    total DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    paid TINYINT(1) NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (appointment_id) REFERENCES appointments(appointment_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: payments
-- One-to-many: invoice -> payments (partial payments allowed)
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS payments (
    payment_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    invoice_id INT UNSIGNED NOT NULL,
    payment_date DATE NOT NULL DEFAULT CURRENT_DATE,
    amount DECIMAL(10,2) NOT NULL,
    method ENUM('cash','card','insurance','mobile_money','other') NOT NULL,
    reference VARCHAR(255),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (invoice_id) REFERENCES invoices(invoice_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Table: patient_contacts (emergency contacts)
-- One-to-many: patient -> contacts
-- -------------------------------------------------------
CREATE TABLE IF NOT EXISTS patient_contacts (
    contact_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
    patient_id INT UNSIGNED NOT NULL,
    name VARCHAR(200) NOT NULL,
    relationship VARCHAR(100),
    phone VARCHAR(30),
    email VARCHAR(255),
    FOREIGN KEY (patient_id) REFERENCES patients(patient_id) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- -------------------------------------------------------
-- Helpful indexes for faster lookup
-- -------------------------------------------------------
CREATE INDEX idx_appointments_patient_date ON appointments (patient_id, appointment_date);
CREATE INDEX idx_appointments_doctor_date ON appointments (doctor_id, appointment_date);

SET FOREIGN_KEY_CHECKS = 1;

-- -------------------------------------------------------
-- Example INSERTs (seed data)
-- -------------------------------------------------------
INSERT INTO specialties (name, description) VALUES ('General Practice','Primary care physician'), ('Pediatrics','Children specialist');
INSERT INTO doctors (first_name,last_name,email,phone,hire_date) VALUES ('Aisha','Okoye','a.okoye@example.com','+2347010000001','2023-01-10');
INSERT INTO doctor_specialties (doctor_id, specialty_id) VALUES (1,1);
INSERT INTO patients (first_name,last_name,date_of_birth,gender,email,phone) VALUES ('John','Doe','1990-07-01','male','john.doe@example.com','+2348010000001');
INSERT INTO rooms (room_code,description) VALUES ('CR-01','Consult Room 1');
INSERT INTO services (name,description,base_price) VALUES ('General Consultation','Basic doctor consultation',1500.00);
INSERT INTO appointments (patient_id,doctor_id,room_id,appointment_date,appointment_start,appointment_end,status,reason) 
VALUES (1,1,1,'2025-10-05','09:00:00','09:20:00','scheduled','Routine check-up');
INSERT INTO appointment_services (appointment_id,service_id,quantity,unit_price) VALUES (1,1,1,1500.00);

-- End of file
