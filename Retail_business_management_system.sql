CREATE DATABASE IF NOT EXISTS apna_khata
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE apna_khata;



CREATE TABLE Business_Owner (
    Business_Owner_ID  INT AUTO_INCREMENT,
    Name               VARCHAR(100) NOT NULL,
    Email              VARCHAR(120) NULL,
    Business_Start_Date DATE NOT NULL,
    Business_Type      VARCHAR(20) NOT NULL,
    CONSTRAINT pk_business_owner PRIMARY KEY (Business_Owner_ID),
    CONSTRAINT uq_business_owner_email UNIQUE (Email),
    CONSTRAINT chk_business_owner_name CHECK (CHAR_LENGTH(TRIM(Name)) > 0),
    CONSTRAINT chk_business_owner_type
      CHECK (Business_Type IN ('Retail', 'Wholesale', 'Service'))
) ENGINE=InnoDB;

-- Owner phone is multivalued in Phase 1, so one phone number is stored per row.
CREATE TABLE Owner_Phone (
    Business_Owner_ID INT NOT NULL,
    Phone             VARCHAR(20) NOT NULL,
    CONSTRAINT pk_owner_phone PRIMARY KEY (Business_Owner_ID, Phone),
    CONSTRAINT fk_owner_phone_owner FOREIGN KEY (Business_Owner_ID)
      REFERENCES Business_Owner (Business_Owner_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE Business (
    Business_ID        INT AUTO_INCREMENT,
    Business_Owner_ID  INT NOT NULL,
    Business_Name      VARCHAR(120) NOT NULL,
    Street             VARCHAR(120) NULL,
    City               VARCHAR(80) NULL,
    State              VARCHAR(80) NULL,
    Postal_Code        VARCHAR(12) NULL,
    Business_Phone     VARCHAR(20) NULL,
    Business_Type      VARCHAR(20) NOT NULL,
    Registration_Date  DATE NOT NULL,
    CONSTRAINT pk_business PRIMARY KEY (Business_ID),
    CONSTRAINT chk_business_name CHECK (CHAR_LENGTH(TRIM(Business_Name)) > 0),
    CONSTRAINT chk_business_type
      CHECK (Business_Type IN ('Retail', 'Wholesale', 'Service')),
    CONSTRAINT fk_business_owner FOREIGN KEY (Business_Owner_ID)
      REFERENCES Business_Owner (Business_Owner_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_business_owner (Business_Owner_ID)
) ENGINE=InnoDB;

CREATE TABLE Customer (
    Customer_ID    INT AUTO_INCREMENT,
    Business_ID    INT NOT NULL,
    Customer_Name  VARCHAR(100) NOT NULL,
    Phone          VARCHAR(20) NULL,
    Email          VARCHAR(120) NULL,
    Street         VARCHAR(120) NULL,
    City           VARCHAR(80) NULL,
    State          VARCHAR(80) NULL,
    Postal_Code    VARCHAR(12) NULL,
    Customer_Type  VARCHAR(30) NULL,
    CONSTRAINT pk_customer PRIMARY KEY (Customer_ID),
    -- Needed by the composite FK in Transaction_Record, which ensures
    -- a transaction can only point to a customer belonging to the same business.
    CONSTRAINT uq_customer_business_pair UNIQUE (Business_ID, Customer_ID),
    CONSTRAINT chk_customer_name CHECK (CHAR_LENGTH(TRIM(Customer_Name)) > 0),
    CONSTRAINT fk_customer_business FOREIGN KEY (Business_ID)
      REFERENCES Business (Business_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_customer_business (Business_ID)
) ENGINE=InnoDB;

CREATE TABLE Supplier (
    Supplier_ID    INT AUTO_INCREMENT,
    Supplier_Name  VARCHAR(100) NOT NULL,
    Phone          VARCHAR(20) NULL,
    Email          VARCHAR(120) NULL,
    Street         VARCHAR(120) NULL,
    City           VARCHAR(80) NULL,
    State          VARCHAR(80) NULL,
    Postal_Code    VARCHAR(12) NULL,
    Supplier_Type  VARCHAR(30) NULL,
    CONSTRAINT pk_supplier PRIMARY KEY (Supplier_ID),
    CONSTRAINT chk_supplier_name CHECK (CHAR_LENGTH(TRIM(Supplier_Name)) > 0)
) ENGINE=InnoDB;

CREATE TABLE Product (
    Product_ID          INT AUTO_INCREMENT,
    Product_Name        VARCHAR(120) NOT NULL,
    Category            VARCHAR(80) NULL,
    Selling_Price       DECIMAL(12,2) NOT NULL,
    Purchase_Price      DECIMAL(12,2) NOT NULL,
    Product_Description VARCHAR(500) NULL,
    CONSTRAINT pk_product PRIMARY KEY (Product_ID),
    CONSTRAINT chk_product_name CHECK (CHAR_LENGTH(TRIM(Product_Name)) > 0),
    CONSTRAINT chk_product_selling_price CHECK (Selling_Price >= 0),
    CONSTRAINT chk_product_purchase_price CHECK (Purchase_Price >= 0)
) ENGINE=InnoDB;

-- M:N: Business <-> Supplier
CREATE TABLE Business_Supplier (
    Business_ID INT NOT NULL,
    Supplier_ID INT NOT NULL,
    CONSTRAINT pk_business_supplier PRIMARY KEY (Business_ID, Supplier_ID),
    CONSTRAINT fk_bs_business FOREIGN KEY (Business_ID)
      REFERENCES Business (Business_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_bs_supplier FOREIGN KEY (Supplier_ID)
      REFERENCES Supplier (Supplier_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- M:N: Business <-> Product
CREATE TABLE Business_Product (
    Business_ID INT NOT NULL,
    Product_ID  INT NOT NULL,
    CONSTRAINT pk_business_product PRIMARY KEY (Business_ID, Product_ID),
    CONSTRAINT fk_bp_business FOREIGN KEY (Business_ID)
      REFERENCES Business (Business_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_bp_product FOREIGN KEY (Product_ID)
      REFERENCES Product (Product_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

-- M:N with relationship attributes. Date is part of the composite key
-- because the same supplier may supply the same product on multiple dates.
CREATE TABLE Supplier_Product (
    Supplier_ID  INT NOT NULL,
    Product_ID   INT NOT NULL,
    Supply_Date  DATE NOT NULL,
    Supply_Price DECIMAL(12,2) NOT NULL,
    CONSTRAINT pk_supplier_product
      PRIMARY KEY (Supplier_ID, Product_ID, Supply_Date),
    CONSTRAINT chk_supply_price CHECK (Supply_Price >= 0),
    CONSTRAINT fk_sp_supplier FOREIGN KEY (Supplier_ID)
      REFERENCES Supplier (Supplier_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_sp_product FOREIGN KEY (Product_ID)
      REFERENCES Product (Product_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE Transaction_Record (
    Transaction_ID      INT AUTO_INCREMENT,
    Business_ID         INT NOT NULL,
    Customer_ID         INT NULL,
    Transaction_Date    DATE NOT NULL,
    Transaction_Type    VARCHAR(20) NOT NULL,
    Amount              DECIMAL(12,2) NOT NULL,
    Description         VARCHAR(500) NULL,
    Payment_Status      VARCHAR(20) NOT NULL DEFAULT 'Unpaid',
    Due_Date            DATE NULL,
    CONSTRAINT pk_transaction_record PRIMARY KEY (Transaction_ID),
    CONSTRAINT chk_transaction_type
      CHECK (Transaction_Type IN ('Credit', 'Debit', 'Sale', 'Purchase')),
    CONSTRAINT chk_transaction_amount CHECK (Amount >= 0),
    CONSTRAINT chk_transaction_payment_status
      CHECK (Payment_Status IN ('Paid', 'Partially Paid', 'Unpaid', 'Overdue')),
    CONSTRAINT fk_transaction_business FOREIGN KEY (Business_ID)
      REFERENCES Business (Business_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_transaction_customer_same_business
      FOREIGN KEY (Business_ID, Customer_ID)
      REFERENCES Customer (Business_ID, Customer_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_transaction_business_date (Business_ID, Transaction_Date),
    INDEX idx_transaction_customer (Customer_ID),
    INDEX idx_transaction_status_due (Payment_Status, Due_Date)
) ENGINE=InnoDB;

-- M:N: Transaction <-> Product. Quantity, price and discount belong to a line.
CREATE TABLE Transaction_Product (
    Transaction_ID INT NOT NULL,
    Line_No        INT NOT NULL,
    Product_ID     INT NOT NULL,
    Quantity       DECIMAL(12,3) NOT NULL,
    Unit_Price     DECIMAL(12,2) NOT NULL,
    Discount       DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT pk_transaction_product PRIMARY KEY (Transaction_ID, Line_No),
    CONSTRAINT chk_transaction_line_no CHECK (Line_No > 0),
    CONSTRAINT chk_transaction_product_quantity CHECK (Quantity > 0),
    CONSTRAINT chk_transaction_product_unit_price CHECK (Unit_Price >= 0),
    CONSTRAINT chk_transaction_product_discount CHECK (Discount >= 0),
    CONSTRAINT chk_transaction_product_discount_limit
      CHECK (Discount <= Quantity * Unit_Price),
    CONSTRAINT fk_tp_transaction FOREIGN KEY (Transaction_ID)
      REFERENCES Transaction_Record (Transaction_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_tp_product FOREIGN KEY (Product_ID)
      REFERENCES Product (Product_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_transaction_product_product (Product_ID)
) ENGINE=InnoDB;

CREATE TABLE Invoice (
    Invoice_ID     INT AUTO_INCREMENT,
    Transaction_ID INT NOT NULL,
    Invoice_Date   DATE NOT NULL,
    Total_Amount   DECIMAL(12,2) NOT NULL,
    Due_Date       DATE NULL,
    Invoice_Status VARCHAR(20) NOT NULL DEFAULT 'Unpaid',
    Tax_Amount     DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT pk_invoice PRIMARY KEY (Invoice_ID),
    CONSTRAINT uq_invoice_transaction UNIQUE (Transaction_ID),
    CONSTRAINT chk_invoice_total CHECK (Total_Amount >= 0),
    CONSTRAINT chk_invoice_tax CHECK (Tax_Amount >= 0),
    CONSTRAINT chk_invoice_status
      CHECK (Invoice_Status IN ('Paid', 'Partially Paid', 'Unpaid', 'Cancelled')),
    CONSTRAINT chk_invoice_due_date
      CHECK (Due_Date IS NULL OR Due_Date >= Invoice_Date),
    CONSTRAINT fk_invoice_transaction FOREIGN KEY (Transaction_ID)
      REFERENCES Transaction_Record (Transaction_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE Payment (
    Payment_ID       INT AUTO_INCREMENT,
    Transaction_ID   INT NOT NULL,
    Payment_Date     DATE NOT NULL,
    Payment_Amount   DECIMAL(12,2) NOT NULL,
    Payment_Method   VARCHAR(20) NOT NULL,
    Payment_Status   VARCHAR(20) NOT NULL DEFAULT 'Pending',
    Reference_Number VARCHAR(80) NULL,
    CONSTRAINT pk_payment PRIMARY KEY (Payment_ID),
    CONSTRAINT uq_payment_reference UNIQUE (Reference_Number),
    CONSTRAINT chk_payment_amount CHECK (Payment_Amount >= 0),
    CONSTRAINT chk_payment_method
      CHECK (Payment_Method IN ('Cash', 'UPI', 'Card', 'Bank Transfer')),
    CONSTRAINT chk_payment_status
      CHECK (Payment_Status IN ('Pending', 'Successful', 'Failed', 'Refunded')),
    CONSTRAINT fk_payment_transaction FOREIGN KEY (Transaction_ID)
      REFERENCES Transaction_Record (Transaction_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_payment_transaction_status (Transaction_ID, Payment_Status)
) ENGINE=InnoDB;

CREATE TABLE Stock (
    Stock_ID           INT AUTO_INCREMENT,
    Business_ID        INT NOT NULL,
    Product_ID         INT NOT NULL,
    Quantity_Available DECIMAL(12,3) NOT NULL DEFAULT 0.000,
    Reorder_Level      DECIMAL(12,3) NOT NULL DEFAULT 0.000,
    Last_Updated       DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
                       ON UPDATE CURRENT_TIMESTAMP,
    Stock_Status       VARCHAR(20) NOT NULL DEFAULT 'Out of Stock',
    CONSTRAINT pk_stock PRIMARY KEY (Stock_ID),
    CONSTRAINT uq_stock_business_product UNIQUE (Business_ID, Product_ID),
    CONSTRAINT chk_stock_quantity CHECK (Quantity_Available >= 0),
    CONSTRAINT chk_stock_reorder CHECK (Reorder_Level >= 0),
    CONSTRAINT chk_stock_status
      CHECK (Stock_Status IN ('Available', 'Low Stock', 'Out of Stock')),
    CONSTRAINT fk_stock_business FOREIGN KEY (Business_ID)
      REFERENCES Business (Business_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT fk_stock_product FOREIGN KEY (Product_ID)
      REFERENCES Product (Product_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE=InnoDB;

CREATE TABLE Reminder (
    Reminder_ID     INT AUTO_INCREMENT,
    Transaction_ID  INT NOT NULL,
    Reminder_Date   DATE NOT NULL,
    Reminder_Type   VARCHAR(30) NULL,
    Reminder_Status VARCHAR(20) NOT NULL DEFAULT 'Pending',
    Message         VARCHAR(500) NULL,
    CONSTRAINT pk_reminder PRIMARY KEY (Reminder_ID),
    CONSTRAINT chk_reminder_status
      CHECK (Reminder_Status IN ('Sent', 'Pending', 'Failed')),
    CONSTRAINT fk_reminder_transaction FOREIGN KEY (Transaction_ID)
      REFERENCES Transaction_Record (Transaction_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_reminder_transaction (Transaction_ID)
) ENGINE=InnoDB;

CREATE TABLE Business_Expense (
    Expense_ID       INT AUTO_INCREMENT,
    Business_ID      INT NOT NULL,
    Expense_Date     DATE NOT NULL,
    Expense_Amount   DECIMAL(12,2) NOT NULL,
    Expense_Category VARCHAR(80) NOT NULL,
    Description      VARCHAR(500) NULL,
    Payment_Method   VARCHAR(20) NOT NULL,
    CONSTRAINT pk_business_expense PRIMARY KEY (Expense_ID),
    CONSTRAINT chk_expense_amount CHECK (Expense_Amount >= 0),
    CONSTRAINT chk_expense_category CHECK (CHAR_LENGTH(TRIM(Expense_Category)) > 0),
    CONSTRAINT chk_expense_payment_method
      CHECK (Payment_Method IN ('Cash', 'UPI', 'Card', 'Bank Transfer')),
    CONSTRAINT fk_expense_business FOREIGN KEY (Business_ID)
      REFERENCES Business (Business_ID)
      ON UPDATE CASCADE ON DELETE RESTRICT,
    INDEX idx_expense_business_date (Business_ID, Expense_Date)
) ENGINE=InnoDB;

/* --------------------------------------------------------------------------
   2. TRIGGERS - business rules that need more than a simple CHECK constraint
   -------------------------------------------------------------------------- */

DELIMITER $$

CREATE TRIGGER trg_business_owner_before_insert
BEFORE INSERT ON Business_Owner
FOR EACH ROW
BEGIN
    IF NEW.Business_Start_Date > CURRENT_DATE() THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Business_Start_Date cannot be in the future';
    END IF;
END$$

CREATE TRIGGER trg_business_owner_before_update
BEFORE UPDATE ON Business_Owner
FOR EACH ROW
BEGIN
    IF NEW.Business_Start_Date > CURRENT_DATE() THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Business_Start_Date cannot be in the future';
    END IF;
END$$

CREATE TRIGGER trg_expense_before_insert
BEFORE INSERT ON Business_Expense
FOR EACH ROW
BEGIN
    IF NEW.Expense_Date > CURRENT_DATE() THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Expense_Date cannot be in the future';
    END IF;
END$$

CREATE TRIGGER trg_expense_before_update
BEFORE UPDATE ON Business_Expense
FOR EACH ROW
BEGIN
    IF NEW.Expense_Date > CURRENT_DATE() THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Expense_Date cannot be in the future';
    END IF;
END$$

CREATE TRIGGER trg_invoice_before_insert
BEFORE INSERT ON Invoice
FOR EACH ROW
BEGIN
    IF NEW.Due_Date IS NOT NULL AND NEW.Due_Date < NEW.Invoice_Date THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Invoice Due_Date cannot be earlier than Invoice_Date';
    END IF;
END$$

CREATE TRIGGER trg_invoice_before_update
BEFORE UPDATE ON Invoice
FOR EACH ROW
BEGIN
    IF NEW.Due_Date IS NOT NULL AND NEW.Due_Date < NEW.Invoice_Date THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Invoice Due_Date cannot be earlier than Invoice_Date';
    END IF;
END$$

-- Stock_Status is derived from Quantity_Available and Reorder_Level.
CREATE TRIGGER trg_stock_before_insert
BEFORE INSERT ON Stock
FOR EACH ROW
BEGIN
    IF NEW.Quantity_Available = 0 THEN
        SET NEW.Stock_Status = 'Out of Stock';
    ELSEIF NEW.Quantity_Available <= NEW.Reorder_Level THEN
        SET NEW.Stock_Status = 'Low Stock';
    ELSE
        SET NEW.Stock_Status = 'Available';
    END IF;
END$$

CREATE TRIGGER trg_stock_before_update
BEFORE UPDATE ON Stock
FOR EACH ROW
BEGIN
    IF NEW.Quantity_Available = 0 THEN
        SET NEW.Stock_Status = 'Out of Stock';
    ELSEIF NEW.Quantity_Available <= NEW.Reorder_Level THEN
        SET NEW.Stock_Status = 'Low Stock';
    ELSE
        SET NEW.Stock_Status = 'Available';
    END IF;
END$$

-- Lock the parent transaction row before checking the running total. This
-- serializes payment inserts/updates for the same transaction in InnoDB.
CREATE TRIGGER trg_payment_before_insert
BEFORE INSERT ON Payment
FOR EACH ROW
BEGIN
    DECLARE v_transaction_amount DECIMAL(12,2) DEFAULT NULL;
    DECLARE v_successful_total  DECIMAL(14,2) DEFAULT 0.00;

    SELECT Amount
      INTO v_transaction_amount
      FROM Transaction_Record
     WHERE Transaction_ID = NEW.Transaction_ID
     FOR UPDATE;

    IF v_transaction_amount IS NULL THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Payment references an unknown transaction';
    END IF;

    IF NEW.Payment_Status = 'Successful' THEN
        SELECT COALESCE(SUM(Payment_Amount), 0.00)
          INTO v_successful_total
          FROM Payment
         WHERE Transaction_ID = NEW.Transaction_ID
           AND Payment_Status = 'Successful';

        IF v_successful_total + NEW.Payment_Amount > v_transaction_amount THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Payment exceeds the outstanding transaction balance';
        END IF;
    END IF;
END$$

CREATE TRIGGER trg_payment_before_update
BEFORE UPDATE ON Payment
FOR EACH ROW
BEGIN
    DECLARE v_transaction_amount DECIMAL(12,2) DEFAULT NULL;
    DECLARE v_successful_total  DECIMAL(14,2) DEFAULT 0.00;

    IF NEW.Transaction_ID <> OLD.Transaction_ID THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'A payment cannot be moved to another transaction';
    END IF;

    SELECT Amount
      INTO v_transaction_amount
      FROM Transaction_Record
     WHERE Transaction_ID = NEW.Transaction_ID
     FOR UPDATE;

    IF v_transaction_amount IS NULL THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Payment references an unknown transaction';
    END IF;

    IF NEW.Payment_Status = 'Successful' THEN
        SELECT COALESCE(SUM(Payment_Amount), 0.00)
          INTO v_successful_total
          FROM Payment
         WHERE Transaction_ID = NEW.Transaction_ID
           AND Payment_Status = 'Successful'
           AND Payment_ID <> OLD.Payment_ID;

        IF v_successful_total + NEW.Payment_Amount > v_transaction_amount THEN
            SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Payment exceeds the outstanding transaction balance';
        END IF;
    END IF;
END$$

-- Do not physically delete payment history. Mark a payment as Refunded instead.
CREATE TRIGGER trg_payment_before_delete
BEFORE DELETE ON Payment
FOR EACH ROW
BEGIN
    SIGNAL SQLSTATE '45000'
      SET MESSAGE_TEXT = 'Payment history cannot be deleted; update Payment_Status to Refunded';
END$$

-- After every payment insert, update transaction and invoice payment statuses.
CREATE TRIGGER trg_payment_after_insert
AFTER INSERT ON Payment
FOR EACH ROW
BEGIN
    UPDATE Transaction_Record tr
       SET tr.Payment_Status = CASE
           WHEN (SELECT COALESCE(SUM(p.Payment_Amount), 0.00)
                   FROM Payment p
                  WHERE p.Transaction_ID = NEW.Transaction_ID
                    AND p.Payment_Status = 'Successful') >= tr.Amount
             THEN 'Paid'
           WHEN (SELECT COALESCE(SUM(p.Payment_Amount), 0.00)
                   FROM Payment p
                  WHERE p.Transaction_ID = NEW.Transaction_ID
                    AND p.Payment_Status = 'Successful') > 0
             THEN 'Partially Paid'
           WHEN tr.Due_Date IS NOT NULL AND tr.Due_Date < CURRENT_DATE()
             THEN 'Overdue'
           ELSE 'Unpaid'
       END
     WHERE tr.Transaction_ID = NEW.Transaction_ID;

    UPDATE Invoice i
       SET i.Invoice_Status = CASE
           WHEN i.Invoice_Status = 'Cancelled' THEN 'Cancelled'
           WHEN (SELECT COALESCE(SUM(p.Payment_Amount), 0.00)
                   FROM Payment p
                  WHERE p.Transaction_ID = NEW.Transaction_ID
                    AND p.Payment_Status = 'Successful') >= i.Total_Amount
             THEN 'Paid'
           WHEN (SELECT COALESCE(SUM(p.Payment_Amount), 0.00)
                   FROM Payment p
                  WHERE p.Transaction_ID = NEW.Transaction_ID
                    AND p.Payment_Status = 'Successful') > 0
             THEN 'Partially Paid'
           ELSE 'Unpaid'
       END
     WHERE i.Transaction_ID = NEW.Transaction_ID
       AND i.Invoice_Status <> 'Cancelled';
END$$

CREATE TRIGGER trg_payment_after_update
AFTER UPDATE ON Payment
FOR EACH ROW
BEGIN
    UPDATE Transaction_Record tr
       SET tr.Payment_Status = CASE
           WHEN (SELECT COALESCE(SUM(p.Payment_Amount), 0.00)
                   FROM Payment p
                  WHERE p.Transaction_ID = NEW.Transaction_ID
                    AND p.Payment_Status = 'Successful') >= tr.Amount
             THEN 'Paid'
           WHEN (SELECT COALESCE(SUM(p.Payment_Amount), 0.00)
                   FROM Payment p
                  WHERE p.Transaction_ID = NEW.Transaction_ID
                    AND p.Payment_Status = 'Successful') > 0
             THEN 'Partially Paid'
           WHEN tr.Due_Date IS NOT NULL AND tr.Due_Date < CURRENT_DATE()
             THEN 'Overdue'
           ELSE 'Unpaid'
       END
     WHERE tr.Transaction_ID = NEW.Transaction_ID;

    UPDATE Invoice i
       SET i.Invoice_Status = CASE
           WHEN i.Invoice_Status = 'Cancelled' THEN 'Cancelled'
           WHEN (SELECT COALESCE(SUM(p.Payment_Amount), 0.00)
                   FROM Payment p
                  WHERE p.Transaction_ID = NEW.Transaction_ID
                    AND p.Payment_Status = 'Successful') >= i.Total_Amount
             THEN 'Paid'
           WHEN (SELECT COALESCE(SUM(p.Payment_Amount), 0.00)
                   FROM Payment p
                  WHERE p.Transaction_ID = NEW.Transaction_ID
                    AND p.Payment_Status = 'Successful') > 0
             THEN 'Partially Paid'
           ELSE 'Unpaid'
       END
     WHERE i.Transaction_ID = NEW.Transaction_ID
       AND i.Invoice_Status <> 'Cancelled';
END$$

-- A reminder may only be created while some transaction balance is outstanding.
CREATE TRIGGER trg_reminder_before_insert
BEFORE INSERT ON Reminder
FOR EACH ROW
BEGIN
    DECLARE v_transaction_amount DECIMAL(12,2) DEFAULT NULL;
    DECLARE v_successful_total  DECIMAL(14,2) DEFAULT 0.00;

    SELECT Amount
      INTO v_transaction_amount
      FROM Transaction_Record
     WHERE Transaction_ID = NEW.Transaction_ID
     FOR UPDATE;

    IF v_transaction_amount IS NULL THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'Reminder references an unknown transaction';
    END IF;

    SELECT COALESCE(SUM(Payment_Amount), 0.00)
      INTO v_successful_total
      FROM Payment
     WHERE Transaction_ID = NEW.Transaction_ID
       AND Payment_Status = 'Successful';

    IF v_successful_total >= v_transaction_amount THEN
        SIGNAL SQLSTATE '45000'
          SET MESSAGE_TEXT = 'A reminder can only be created for an outstanding transaction';
    END IF;
END$$

DELIMITER ;

/* --------------------------------------------------------------------------
   3. SAMPLE DATA - fictional records for testing all 16 relations
   -------------------------------------------------------------------------- */

INSERT INTO Business_Owner
  (Business_Owner_ID, Name, Email, Business_Start_Date, Business_Type)
VALUES
  (1, 'Dev Retail Owner', 'owner1@apnakhata.example', '2023-04-01', 'Retail'),
  (2, 'Maya Services', 'owner2@apnakhata.example', '2022-06-15', 'Service');

INSERT INTO Owner_Phone (Business_Owner_ID, Phone)
VALUES
  (1, '9876500001'),
  (1, '9876500002'),
  (2, '9876500003');

INSERT INTO Business
  (Business_ID, Business_Owner_ID, Business_Name, Street, City, State,
   Postal_Code, Business_Phone, Business_Type, Registration_Date)
VALUES
  (101, 1, 'Dev General Store', 'Main Market Road', 'Zira', 'Punjab', '142047', '01682-000101', 'Retail', '2023-04-10'),
  (102, 1, 'Dev Wholesale Mart', 'Grain Market', 'Zira', 'Punjab', '142047', '01682-000102', 'Wholesale', '2024-01-15'),
  (103, 2, 'Maya Service Centre', 'College Road', 'Ferozepur', 'Punjab', '152002', '01632-000103', 'Service', '2022-07-01');

INSERT INTO Customer
  (Customer_ID, Business_ID, Customer_Name, Phone, Email, Street, City,
   State, Postal_Code, Customer_Type)
VALUES
  (1001, 101, 'Aman Kumar', '9876510001', 'aman@example.test', 'Ward 4', 'Zira', 'Punjab', '142047', 'Regular'),
  (1002, 101, 'Simran Kaur', '9876510002', 'simran@example.test', 'Ward 5', 'Zira', 'Punjab', '142047', 'Regular'),
  (1003, 102, 'Rahul Traders', '9876510003', NULL, 'Grain Market', 'Zira', 'Punjab', '142047', 'Wholesale'),
  (1004, 103, 'Harpreet Singh', '9876510004', 'harpreet@example.test', 'Model Town', 'Ferozepur', 'Punjab', '152002', 'Service');

INSERT INTO Supplier
  (Supplier_ID, Supplier_Name, Phone, Email, Street, City, State, Postal_Code, Supplier_Type)
VALUES
  (301, 'Punjab Agro Supplies', '9810000301', 'sales@punjab-agro.example', 'Industrial Area', 'Ferozepur', 'Punjab', '152001', 'Distributor'),
  (302, 'North Star Wholesale', '9810000302', 'orders@northstar.example', 'Transport Nagar', 'Ludhiana', 'Punjab', '141003', 'Wholesaler');

INSERT INTO Product
  (Product_ID, Product_Name, Category, Selling_Price, Purchase_Price, Product_Description)
VALUES
  (401, 'Basmati Rice 1kg', 'Grocery', 50.00, 42.00, 'Premium basmati rice, 1 kg pack'),
  (402, 'Cooking Oil 1L', 'Grocery', 30.00, 25.00, 'Refined cooking oil, 1 litre pack'),
  (403, 'Printer Cartridge', 'Office Supplies', 450.00, 390.00, 'Standard black printer cartridge');

INSERT INTO Business_Supplier (Business_ID, Supplier_ID)
VALUES
  (101, 301), (101, 302), (102, 301), (102, 302), (103, 302);

INSERT INTO Business_Product (Business_ID, Product_ID)
VALUES
  (101, 401), (101, 402), (102, 401), (102, 403), (103, 403);

INSERT INTO Supplier_Product (Supplier_ID, Product_ID, Supply_Date, Supply_Price)
VALUES
  (301, 401, '2026-10-05', 42.00),
  (301, 401, '2026-11-05', 43.00),
  (302, 402, '2026-10-07', 25.00),
  (302, 403, '2026-10-08', 390.00);

INSERT INTO Transaction_Record
  (Transaction_ID, Business_ID, Customer_ID, Transaction_Date,
   Transaction_Type, Amount, Description, Payment_Status, Due_Date)
VALUES
  (5001, 101, 1001, '2026-11-10', 'Sale', 130.00,
   'Rice and cooking oil sale', 'Unpaid', '2026-11-30'),
  (5002, 101, 1002, '2026-11-12', 'Sale', 450.00,
   'Printer cartridge sale on credit', 'Unpaid', '2026-12-10'),
  (5003, 102, NULL, '2026-11-13', 'Purchase', 800.00,
   'Wholesale stock purchase', 'Unpaid', '2026-11-25');

INSERT INTO Transaction_Product
  (Transaction_ID, Line_No, Product_ID, Quantity, Unit_Price, Discount)
VALUES
  (5001, 1, 401, 2.000, 50.00, 0.00),
  (5001, 2, 402, 1.000, 30.00, 0.00),
  (5002, 1, 403, 1.000, 450.00, 0.00),
  (5003, 1, 401, 20.000, 40.00, 0.00);

INSERT INTO Invoice
  (Invoice_ID, Transaction_ID, Invoice_Date, Total_Amount, Due_Date, Invoice_Status, Tax_Amount)
VALUES
  (7001, 5001, '2026-11-10', 130.00, '2026-11-30', 'Unpaid', 0.00),
  (7002, 5003, '2026-11-13', 800.00, '2026-11-25', 'Unpaid', 0.00);

-- Successful payment totals: Transaction 5001 has 110/130 outstanding 20;
-- Transaction 5003 has been fully paid (800/800).
INSERT INTO Payment
  (Payment_ID, Transaction_ID, Payment_Date, Payment_Amount,
   Payment_Method, Payment_Status, Reference_Number)
VALUES
  (9001, 5001, '2026-11-11', 80.00, 'UPI', 'Successful', 'UPI-9001'),
  (9002, 5001, '2026-11-12', 30.00, 'Cash', 'Successful', 'CASH-9002'),
  (9003, 5003, '2026-11-14', 800.00, 'Cash', 'Successful', 'CASH-9003');

INSERT INTO Stock
  (Stock_ID, Business_ID, Product_ID, Quantity_Available, Reorder_Level, Stock_Status)
VALUES
  (8001, 101, 401, 20.000, 5.000, 'Available'),
  (8002, 101, 402, 0.000, 4.000, 'Out of Stock'),
  (8003, 102, 403, 2.000, 5.000, 'Low Stock');
-- The stock triggers calculate Stock_Status from quantity and reorder level.

INSERT INTO Reminder
  (Reminder_ID, Transaction_ID, Reminder_Date, Reminder_Type, Reminder_Status, Message)
VALUES
  (9501, 5001, '2026-11-15', 'Payment Due', 'Pending',
   'A balance of INR 20.00 is pending on your transaction.');

INSERT INTO Business_Expense
  (Expense_ID, Business_ID, Expense_Date, Expense_Amount,
   Expense_Category, Description, Payment_Method)
VALUES
  (9901, 101, '2026-11-02', 1500.00, 'Rent', 'Monthly shop rent', 'Bank Transfer'),
  (9902, 101, '2026-11-05', 350.00, 'Electricity', 'Electricity bill', 'UPI'),
  (9903, 103, '2026-11-06', 700.00, 'Maintenance', 'Equipment maintenance', 'Cash');

/* --------------------------------------------------------------------------
   4. VIEW AND PROCEDURE
   -------------------------------------------------------------------------- */

CREATE OR REPLACE VIEW vw_transaction_balance AS
SELECT
    tr.Transaction_ID,
    tr.Business_ID,
    tr.Customer_ID,
    tr.Transaction_Date,
    tr.Transaction_Type,
    tr.Amount AS Transaction_Amount,
    COALESCE(SUM(CASE
        WHEN p.Payment_Status = 'Successful' THEN p.Payment_Amount
        ELSE 0.00
    END), 0.00) AS Successful_Payments,
    GREATEST(
        tr.Amount - COALESCE(SUM(CASE
            WHEN p.Payment_Status = 'Successful' THEN p.Payment_Amount
            ELSE 0.00
        END), 0.00),
        0.00
    ) AS Outstanding_Balance,
    tr.Payment_Status,
    tr.Due_Date
FROM Transaction_Record tr
LEFT JOIN Payment p ON p.Transaction_ID = tr.Transaction_ID
GROUP BY
    tr.Transaction_ID, tr.Business_ID, tr.Customer_ID,
    tr.Transaction_Date, tr.Transaction_Type, tr.Amount,
    tr.Payment_Status, tr.Due_Date;

DELIMITER $$

-- Run this daily (or before overdue reports) so unpaid transactions whose due
-- dates have passed are marked Overdue even when no new payment is entered.
CREATE PROCEDURE sp_refresh_transaction_statuses()
BEGIN
    UPDATE Transaction_Record tr
    LEFT JOIN (
        SELECT Transaction_ID, SUM(Payment_Amount) AS Paid_Total
        FROM Payment
        WHERE Payment_Status = 'Successful'
        GROUP BY Transaction_ID
    ) p ON p.Transaction_ID = tr.Transaction_ID
       SET tr.Payment_Status = CASE
           WHEN COALESCE(p.Paid_Total, 0.00) >= tr.Amount THEN 'Paid'
           WHEN COALESCE(p.Paid_Total, 0.00) > 0.00 THEN 'Partially Paid'
           WHEN tr.Due_Date IS NOT NULL AND tr.Due_Date < CURRENT_DATE() THEN 'Overdue'
           ELSE 'Unpaid'
       END;

    UPDATE Invoice i
    JOIN Transaction_Record tr ON tr.Transaction_ID = i.Transaction_ID
    LEFT JOIN (
        SELECT Transaction_ID, SUM(Payment_Amount) AS Paid_Total
        FROM Payment
        WHERE Payment_Status = 'Successful'
        GROUP BY Transaction_ID
    ) p ON p.Transaction_ID = tr.Transaction_ID
       SET i.Invoice_Status = CASE
           WHEN i.Invoice_Status = 'Cancelled' THEN 'Cancelled'
           WHEN COALESCE(p.Paid_Total, 0.00) >= i.Total_Amount THEN 'Paid'
           WHEN COALESCE(p.Paid_Total, 0.00) > 0.00 THEN 'Partially Paid'
           ELSE 'Unpaid'
       END
     WHERE i.Invoice_Status <> 'Cancelled';
END$$

DELIMITER ;

/* --------------------------------------------------------------------------
   5. VERIFICATION QUERIES - run these after the script completes
   -------------------------------------------------------------------------- */

-- 5.1 Confirm all 16 relations exist.
SHOW TABLES;

-- 5.2 Quick row counts for all tables.
SELECT 'Business_Owner' AS Table_Name, COUNT(*) AS Row_Count FROM Business_Owner
UNION ALL SELECT 'Owner_Phone', COUNT(*) FROM Owner_Phone
UNION ALL SELECT 'Business', COUNT(*) FROM Business
UNION ALL SELECT 'Customer', COUNT(*) FROM Customer
UNION ALL SELECT 'Supplier', COUNT(*) FROM Supplier
UNION ALL SELECT 'Product', COUNT(*) FROM Product
UNION ALL SELECT 'Business_Supplier', COUNT(*) FROM Business_Supplier
UNION ALL SELECT 'Business_Product', COUNT(*) FROM Business_Product
UNION ALL SELECT 'Supplier_Product', COUNT(*) FROM Supplier_Product
UNION ALL SELECT 'Transaction_Record', COUNT(*) FROM Transaction_Record
UNION ALL SELECT 'Transaction_Product', COUNT(*) FROM Transaction_Product
UNION ALL SELECT 'Payment', COUNT(*) FROM Payment
UNION ALL SELECT 'Invoice', COUNT(*) FROM Invoice
UNION ALL SELECT 'Stock', COUNT(*) FROM Stock
UNION ALL SELECT 'Reminder', COUNT(*) FROM Reminder
UNION ALL SELECT 'Business_Expense', COUNT(*) FROM Business_Expense;

-- 5.3 Transaction + Business + Owner + optional Customer.
SELECT
    b.Business_ID,
    b.Business_Name,
    bo.Name AS Owner_Name,
    c.Customer_Name,
    tr.Transaction_ID,
    tr.Transaction_Date,
    tr.Transaction_Type,
    tr.Amount,
    tr.Payment_Status
FROM Transaction_Record tr
JOIN Business b ON b.Business_ID = tr.Business_ID
JOIN Business_Owner bo ON bo.Business_Owner_ID = b.Business_Owner_ID
LEFT JOIN Customer c
  ON c.Business_ID = tr.Business_ID
 AND c.Customer_ID = tr.Customer_ID
ORDER BY tr.Transaction_ID;

-- 5.4 Transaction line items with product names and calculated line totals.
SELECT
    tp.Transaction_ID,
    tp.Line_No,
    p.Product_Name,
    tp.Quantity,
    tp.Unit_Price,
    tp.Discount,
    (tp.Quantity * tp.Unit_Price - tp.Discount) AS Line_Total
FROM Transaction_Product tp
JOIN Product p ON p.Product_ID = tp.Product_ID
ORDER BY tp.Transaction_ID, tp.Line_No;

-- 5.5 Payment totals and outstanding balances.
SELECT *
FROM vw_transaction_balance
ORDER BY Transaction_ID;

-- 5.6 Supplier-product supply history.
SELECT
    s.Supplier_Name,
    p.Product_Name,
    sp.Supply_Date,
    sp.Supply_Price
FROM Supplier_Product sp
JOIN Supplier s ON s.Supplier_ID = sp.Supplier_ID
JOIN Product p ON p.Product_ID = sp.Product_ID
ORDER BY s.Supplier_Name, p.Product_Name, sp.Supply_Date;

-- 5.7 Stock status.
SELECT
    b.Business_Name,
    p.Product_Name,
    st.Quantity_Available,
    st.Reorder_Level,
    st.Stock_Status,
    st.Last_Updated
FROM Stock st
JOIN Business b ON b.Business_ID = st.Business_ID
JOIN Product p ON p.Product_ID = st.Product_ID
ORDER BY b.Business_ID, p.Product_ID;

-- 5.8 Business-wise expense summary.
SELECT
    b.Business_Name,
    COUNT(e.Expense_ID) AS Expense_Count,
    COALESCE(SUM(e.Expense_Amount), 0.00) AS Total_Expenses
FROM Business b
LEFT JOIN Business_Expense e ON e.Business_ID = b.Business_ID
GROUP BY b.Business_ID, b.Business_Name
ORDER BY b.Business_ID;

-- 5.9 Table definitions / keys.
SHOW CREATE TABLE Transaction_Record;
DESCRIBE Transaction_Product;
SHOW CREATE TABLE Invoice;
SHOW CREATE TABLE Stock;

-- 5.10 Refresh statuses against today's date, then inspect.
CALL sp_refresh_transaction_statuses();
SELECT Transaction_ID, Amount, Payment_Status, Due_Date
FROM Transaction_Record
ORDER BY Transaction_ID;

