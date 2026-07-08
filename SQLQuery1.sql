/* =============================================================================
   HOTEL MANAGEMENT SYSTEM - COMPLETE DATABASE PROJECT
   =============================================================================
   Database   : HotelManagementSystem
   Hotel      : Himalayan Vista Resort (Fictional), Lakeside Pokhara, Nepal
   ============================================================================= */

/* =============================================================================
   SECTION 1: SAFELY CREATE OR RESET DATABASE
   ============================================================================= */
USE master;
GO

IF DB_ID(N'HotelManagementSystem') IS NOT NULL
BEGIN
    ALTER DATABASE HotelManagementSystem SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE HotelManagementSystem;
END
GO

CREATE DATABASE HotelManagementSystem;
GO

USE HotelManagementSystem;
GO

/* =============================================================================
   SECTION 2: DROP EXISTING OBJECTS (SAFE RE-RUN)
   Drop order: triggers -> procedures -> functions -> views -> tables
   ============================================================================= */

-- Triggers
IF OBJECT_ID(N'dbo.trg_Bookings_PreventDoubleBooking', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_Bookings_PreventDoubleBooking;
GO
IF OBJECT_ID(N'dbo.trg_Bookings_UpdateRoomStatus', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_Bookings_UpdateRoomStatus;
GO
IF OBJECT_ID(N'dbo.trg_BookingServices_ValidateSubtotal', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_BookingServices_ValidateSubtotal;
GO

-- Stored Procedures
IF OBJECT_ID(N'dbo.sp_CreateBooking', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_CreateBooking;
GO
IF OBJECT_ID(N'dbo.sp_GetFinalBill', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_GetFinalBill;
GO
IF OBJECT_ID(N'dbo.sp_SearchAvailableRooms', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_SearchAvailableRooms;
GO
IF OBJECT_ID(N'dbo.sp_RecordPayment', N'P') IS NOT NULL DROP PROCEDURE dbo.sp_RecordPayment;
GO

-- Functions
IF OBJECT_ID(N'dbo.fn_CalculateNights', N'FN') IS NOT NULL DROP FUNCTION dbo.fn_CalculateNights;
GO
IF OBJECT_ID(N'dbo.fn_CalculateRoomCharge', N'IF') IS NOT NULL DROP FUNCTION dbo.fn_CalculateRoomCharge;
GO
IF OBJECT_ID(N'dbo.fn_IsRoomAvailable', N'IF') IS NOT NULL DROP FUNCTION dbo.fn_IsRoomAvailable;
GO
IF OBJECT_ID(N'dbo.fn_GetBookingBalance', N'IF') IS NOT NULL DROP FUNCTION dbo.fn_GetBookingBalance;
GO

-- Views
IF OBJECT_ID(N'dbo.vw_AvailableRooms', N'V') IS NOT NULL DROP VIEW dbo.vw_AvailableRooms;
GO
IF OBJECT_ID(N'dbo.vw_OccupiedRooms', N'V') IS NOT NULL DROP VIEW dbo.vw_OccupiedRooms;
GO
IF OBJECT_ID(N'dbo.vw_FullBookingDetails', N'V') IS NOT NULL DROP VIEW dbo.vw_FullBookingDetails;
GO
IF OBJECT_ID(N'dbo.vw_GuestBookingHistory', N'V') IS NOT NULL DROP VIEW dbo.vw_GuestBookingHistory;
GO
IF OBJECT_ID(N'dbo.vw_PaymentReport', N'V') IS NOT NULL DROP VIEW dbo.vw_PaymentReport;
GO
IF OBJECT_ID(N'dbo.vw_PendingPayments', N'V') IS NOT NULL DROP VIEW dbo.vw_PendingPayments;
GO
IF OBJECT_ID(N'dbo.vw_ServiceRevenue', N'V') IS NOT NULL DROP VIEW dbo.vw_ServiceRevenue;
GO
IF OBJECT_ID(N'dbo.vw_MonthlyBookingPayment', N'V') IS NOT NULL DROP VIEW dbo.vw_MonthlyBookingPayment;
GO
IF OBJECT_ID(N'dbo.vw_FinalBillSummary', N'V') IS NOT NULL DROP VIEW dbo.vw_FinalBillSummary;
GO

-- Tables (child tables first)
IF OBJECT_ID(N'dbo.BookingServices', N'U') IS NOT NULL DROP TABLE dbo.BookingServices;
GO
IF OBJECT_ID(N'dbo.Payments', N'U') IS NOT NULL DROP TABLE dbo.Payments;
GO
IF OBJECT_ID(N'dbo.Bookings', N'U') IS NOT NULL DROP TABLE dbo.Bookings;
GO
IF OBJECT_ID(N'dbo.Services', N'U') IS NOT NULL DROP TABLE dbo.Services;
GO
IF OBJECT_ID(N'dbo.Employees', N'U') IS NOT NULL DROP TABLE dbo.Employees;
GO
IF OBJECT_ID(N'dbo.Rooms', N'U') IS NOT NULL DROP TABLE dbo.Rooms;
GO
IF OBJECT_ID(N'dbo.Guests', N'U') IS NOT NULL DROP TABLE dbo.Guests;
GO
IF OBJECT_ID(N'dbo.RoomTypes', N'U') IS NOT NULL DROP TABLE dbo.RoomTypes;
GO

/* =============================================================================
   SECTION 3: CREATE TABLES WITH PRIMARY KEYS, FOREIGN KEYS, AND CONSTRAINTS
   ============================================================================= */

-- ---------------------------------------------------------------------------
-- RoomTypes: Defines categories of rooms and nightly rate
-- Improvement: MaxOccupancy added to validate guest count per booking
-- ---------------------------------------------------------------------------
CREATE TABLE dbo.RoomTypes
(
    RoomTypeID      INT             NOT NULL IDENTITY(1,1),
    TypeName        VARCHAR(50)     NOT NULL,
    PricePerNight   DECIMAL(10,2)   NOT NULL,
    MaxOccupancy    INT             NOT NULL DEFAULT 2,
    Description     VARCHAR(200)    NULL,

    CONSTRAINT PK_RoomTypes PRIMARY KEY (RoomTypeID),
    CONSTRAINT UQ_RoomTypes_TypeName UNIQUE (TypeName),
    CONSTRAINT CK_RoomTypes_Price CHECK (PricePerNight > 0),
    CONSTRAINT CK_RoomTypes_MaxOccupancy CHECK (MaxOccupancy BETWEEN 1 AND 10)
);
GO

-- ---------------------------------------------------------------------------
-- Guests: Hotel customers / visitors
-- Improvement: Filtered UNIQUE indexes on Email and CitizenshipNo (see Section 3B)
-- Note: SQL Server table-level UNIQUE allows only ONE NULL; international guests
--       often have no Nepali citizenship number, so we use filtered indexes instead.
-- ---------------------------------------------------------------------------
CREATE TABLE dbo.Guests
(
    GuestID         INT             NOT NULL IDENTITY(1,1),
    FullName        VARCHAR(100)    NOT NULL,
    Phone           VARCHAR(20)     NOT NULL,
    Email           VARCHAR(100)    NULL,
    Address         VARCHAR(200)    NULL,
    CitizenshipNo   VARCHAR(50)     NULL,
    RegisteredDate  DATE            NOT NULL DEFAULT CAST(GETDATE() AS DATE),

    CONSTRAINT PK_Guests PRIMARY KEY (GuestID),
    CONSTRAINT CK_Guests_Phone CHECK (LEN(Phone) >= 7)
);
GO

-- ---------------------------------------------------------------------------
-- Rooms: Physical rooms linked to a room type
-- Improvement: CHECK on RoomStatus values
-- ---------------------------------------------------------------------------
CREATE TABLE dbo.Rooms
(
    RoomID          INT             NOT NULL IDENTITY(1,1),
    RoomNumber      VARCHAR(10)     NOT NULL,
    RoomTypeID      INT             NOT NULL,
    RoomStatus      VARCHAR(30)     NOT NULL DEFAULT 'Available',
    FloorNumber     INT             NULL,

    CONSTRAINT PK_Rooms PRIMARY KEY (RoomID),
    CONSTRAINT UQ_Rooms_RoomNumber UNIQUE (RoomNumber),
    CONSTRAINT FK_Rooms_RoomTypes FOREIGN KEY (RoomTypeID)
        REFERENCES dbo.RoomTypes (RoomTypeID),
    CONSTRAINT CK_Rooms_Status CHECK (
        RoomStatus IN ('Available', 'Occupied', 'Maintenance', 'Reserved')
    ),
    CONSTRAINT CK_Rooms_Floor CHECK (FloorNumber IS NULL OR FloorNumber BETWEEN 0 AND 50)
);
GO

-- ---------------------------------------------------------------------------
-- Employees: Hotel staff records
-- ---------------------------------------------------------------------------
CREATE TABLE dbo.Employees
(
    EmployeeID      INT             NOT NULL IDENTITY(1,1),
    FullName        VARCHAR(100)    NOT NULL,
    Position        VARCHAR(50)     NOT NULL,
    Phone           VARCHAR(20)     NULL,
    Email           VARCHAR(100)    NULL,
    Salary          DECIMAL(10,2)   NULL,
    HireDate        DATE            NULL,

    CONSTRAINT PK_Employees PRIMARY KEY (EmployeeID),
    CONSTRAINT CK_Employees_Salary CHECK (Salary IS NULL OR Salary > 0),
    CONSTRAINT CK_Employees_HireDate CHECK (HireDate IS NULL OR HireDate <= CAST(GETDATE() AS DATE))
);
GO

-- ---------------------------------------------------------------------------
-- Bookings: Guest reservations for specific rooms and dates
-- Improvement: CHECK prevents CheckOut <= CheckIn; validates guest count
-- ---------------------------------------------------------------------------
CREATE TABLE dbo.Bookings
(
    BookingID       INT             NOT NULL IDENTITY(1,1),
    GuestID         INT             NOT NULL,
    RoomID          INT             NOT NULL,
    BookingDate     DATE            NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    CheckInDate     DATE            NOT NULL,
    CheckOutDate    DATE            NOT NULL,
    NumberOfGuests  INT             NOT NULL,
    BookingStatus   VARCHAR(30)     NOT NULL DEFAULT 'Booked',

    CONSTRAINT PK_Bookings PRIMARY KEY (BookingID),
    CONSTRAINT FK_Bookings_Guests FOREIGN KEY (GuestID)
        REFERENCES dbo.Guests (GuestID),
    CONSTRAINT FK_Bookings_Rooms FOREIGN KEY (RoomID)
        REFERENCES dbo.Rooms (RoomID),
    CONSTRAINT CK_Bookings_Dates CHECK (CheckOutDate > CheckInDate),
    CONSTRAINT CK_Bookings_GuestCount CHECK (NumberOfGuests BETWEEN 1 AND 10),
    CONSTRAINT CK_Bookings_Status CHECK (
        BookingStatus IN ('Booked', 'Checked-In', 'Checked-Out', 'Cancelled')
    )
);
GO

-- ---------------------------------------------------------------------------
-- Payments: One booking may have multiple partial payments
-- Improvement: PaymentStatus supports Partial and Pending for real billing
-- ---------------------------------------------------------------------------
CREATE TABLE dbo.Payments
(
    PaymentID       INT             NOT NULL IDENTITY(1,1),
    BookingID       INT             NOT NULL,
    PaymentDate     DATE            NOT NULL DEFAULT CAST(GETDATE() AS DATE),
    Amount          DECIMAL(10,2)   NOT NULL,
    PaymentMethod   VARCHAR(30)     NOT NULL,
    PaymentStatus   VARCHAR(30)     NOT NULL DEFAULT 'Paid',
    ReferenceNo     VARCHAR(50)     NULL,

    CONSTRAINT PK_Payments PRIMARY KEY (PaymentID),
    CONSTRAINT FK_Payments_Bookings FOREIGN KEY (BookingID)
        REFERENCES dbo.Bookings (BookingID),
    CONSTRAINT CK_Payments_Amount CHECK (Amount > 0),
    CONSTRAINT CK_Payments_Method CHECK (
        PaymentMethod IN ('Cash', 'Card', 'eSewa', 'Khalti', 'Bank Transfer', 'Fonepay')
    ),
    CONSTRAINT CK_Payments_Status CHECK (
        PaymentStatus IN ('Paid', 'Pending', 'Partial', 'Refunded')
    )
);
GO

-- ---------------------------------------------------------------------------
-- Services: Extra hotel services (breakfast, spa, laundry, etc.)
-- ---------------------------------------------------------------------------
CREATE TABLE dbo.Services
(
    ServiceID       INT             NOT NULL IDENTITY(1,1),
    ServiceName     VARCHAR(100)    NOT NULL,
    ServicePrice    DECIMAL(10,2)   NOT NULL,
    Description     VARCHAR(200)    NULL,
    IsActive        BIT             NOT NULL DEFAULT 1,

    CONSTRAINT PK_Services PRIMARY KEY (ServiceID),
    CONSTRAINT UQ_Services_ServiceName UNIQUE (ServiceName),
    CONSTRAINT CK_Services_Price CHECK (ServicePrice >= 0)
);
GO

-- ---------------------------------------------------------------------------
-- BookingServices: Many-to-many link between bookings and services
-- Improvement: UNIQUE prevents duplicate service line on same booking
-- ---------------------------------------------------------------------------
CREATE TABLE dbo.BookingServices
(
    BookingServiceID INT            NOT NULL IDENTITY(1,1),
    BookingID        INT            NOT NULL,
    ServiceID        INT            NOT NULL,
    Quantity         INT            NOT NULL DEFAULT 1,
    Subtotal         DECIMAL(10,2)  NOT NULL,
    ServiceDate      DATE           NOT NULL DEFAULT CAST(GETDATE() AS DATE),

    CONSTRAINT PK_BookingServices PRIMARY KEY (BookingServiceID),
    CONSTRAINT FK_BookingServices_Bookings FOREIGN KEY (BookingID)
        REFERENCES dbo.Bookings (BookingID),
    CONSTRAINT FK_BookingServices_Services FOREIGN KEY (ServiceID)
        REFERENCES dbo.Services (ServiceID),
    CONSTRAINT UQ_BookingServices_Booking_Service UNIQUE (BookingID, ServiceID),
    CONSTRAINT CK_BookingServices_Quantity CHECK (Quantity > 0),
    CONSTRAINT CK_BookingServices_Subtotal CHECK (Subtotal >= 0)
);
GO

/* =============================================================================
   SECTION 3B: FILTERED UNIQUE INDEXES (NULL-safe uniqueness)
   Allows multiple NULL values while enforcing uniqueness on actual values
   ============================================================================= */
CREATE UNIQUE NONCLUSTERED INDEX UQ_Guests_Email
    ON dbo.Guests (Email)
    WHERE Email IS NOT NULL;
GO

CREATE UNIQUE NONCLUSTERED INDEX UQ_Guests_CitizenshipNo
    ON dbo.Guests (CitizenshipNo)
    WHERE CitizenshipNo IS NOT NULL;
GO

CREATE UNIQUE NONCLUSTERED INDEX UQ_Employees_Email
    ON dbo.Employees (Email)
    WHERE Email IS NOT NULL;
GO

/* =============================================================================
   SECTION 4: INSERT SAMPLE DATA (REALISTIC NEPAL HOTEL DATA - FICTIONAL)
   Insertion order respects foreign key dependencies
   ============================================================================= */

-- ------------------------- RoomTypes (12 records) -------------------------
SET IDENTITY_INSERT dbo.RoomTypes ON;
INSERT INTO dbo.RoomTypes (RoomTypeID, TypeName, PricePerNight, MaxOccupancy, Description) VALUES
(1,  'Standard Single',    2500.00, 1, 'Compact room with single bed, ideal for solo travelers'),
(2,  'Standard Double',    3500.00, 2, 'Comfortable double bed with lake view option'),
(3,  'Deluxe Twin',        4500.00, 2, 'Two twin beds, balcony, and mountain view'),
(4,  'Deluxe King',        5500.00, 2, 'King-size bed with premium amenities'),
(5,  'Family Suite',       7500.00, 4, 'Two-bedroom suite suitable for families'),
(6,  'Executive Suite',    9500.00, 3, 'Living area with work desk and mini bar'),
(7,  'Honeymoon Suite',   12000.00, 2, 'Romantic suite with jacuzzi and lake panorama'),
(8,  'Presidential Suite', 18000.00, 4, 'Top-floor luxury with private butler service'),
(9,  'Dormitory Bed',       800.00, 1, 'Budget shared dormitory for backpackers'),
(10, 'Accessible Room',    4000.00, 2, 'Wheelchair accessible room on ground floor'),
(11, 'Studio Apartment',   6500.00, 3, 'Kitchenette and extended-stay friendly layout'),
(12, 'Penthouse',         22000.00, 4, 'Exclusive penthouse with 360-degree Himalayan view');
SET IDENTITY_INSERT dbo.RoomTypes OFF;
GO

-- ------------------------- Guests (16 records) -------------------------
SET IDENTITY_INSERT dbo.Guests ON;
INSERT INTO dbo.Guests (GuestID, FullName, Phone, Email, Address, CitizenshipNo, RegisteredDate) VALUES
(1,  'Rabin Thapa',           '+977-9841000001', 'rabin.thapa@email.com',      'Lakeside, Pokhara-6, Kaski',           '12-01-75-00001', '2024-01-10'),
(2,  'Sunita Gurung',         '+977-9841000002', 'sunita.gurung@email.com',    'Baneshwor, Kathmandu-10',              '26-02-80-00002', '2024-01-15'),
(3,  'Michael Johnson',       '+1-415-555-0101', 'michael.j@email.com',        'San Francisco, USA',                   NULL,             '2024-02-01'),
(4,  'Priya Sharma',          '+977-9841000004', 'priya.sharma@email.com',     'Jawalakhel, Lalitpur-5',               '22-03-88-00004', '2024-02-05'),
(5,  'Hans Mueller',          '+49-170-555-0105', 'hans.mueller@email.com',    'Berlin, Germany',                      NULL,             '2024-02-10'),
(6,  'Anjali Karki',          '+977-9841000006', 'anjali.karki@email.com',     'Biratnagar-2, Morang',                 '18-04-92-00006', '2024-02-18'),
(7,  'David Chen',            '+86-138-0000-0007', 'david.chen@email.com',     'Shanghai, China',                      NULL,             '2024-03-01'),
(8,  'Maya Tamang',           '+977-9841000008', 'maya.tamang@email.com',      'Dhulikhel, Kavre',                     '30-05-85-00008', '2024-03-05'),
(9,  'Sarah Williams',        '+44-7700-900009', 'sarah.w@email.com',          'London, United Kingdom',               NULL,             '2024-03-12'),
(10, 'Bikash Rai',            '+977-9841000010', 'bikash.rai@email.com',       'Itahari-4, Sunsari',                   '14-06-90-00010', '2024-03-20'),
(11, 'Emily Brown',           '+61-400-000-011', 'emily.brown@email.com',      'Melbourne, Australia',                 NULL,             '2024-04-01'),
(12, 'Nirmala Poudel',        '+977-9841000012', 'nirmala.poudel@email.com',   'Bharatpur-10, Chitwan',                '08-07-87-00012', '2024-04-08'),
(13, 'Rajesh Maharjan',       '+977-9841000013', 'rajesh.maharjan@email.com',  'Patan Durbar Area, Lalitpur',          '25-08-83-00013', '2024-04-15'),
(14, 'Lisa Anderson',         '+1-212-555-0014', 'lisa.anderson@email.com',    'New York, USA',                        NULL,             '2024-05-01'),
(15, 'Kiran Oli',             '+977-9841000015', 'kiran.oli@email.com',        'Dhangadhi-5, Kailali',                 '11-09-91-00015', '2024-05-10'),
(16, 'Sangita Basnet',        '+977-9841000016', 'sangita.basnet@email.com',   'Hetauda-3, Makwanpur',                 '19-10-94-00016', '2024-06-01');
-- Guest 16 (Sangita Basnet) intentionally has no booking for REPORT 15 demo
SET IDENTITY_INSERT dbo.Guests OFF;
GO

-- ------------------------- Rooms (18 records) -------------------------
SET IDENTITY_INSERT dbo.Rooms ON;
INSERT INTO dbo.Rooms (RoomID, RoomNumber, RoomTypeID, RoomStatus, FloorNumber) VALUES
(1,  '101', 1,  'Available',   1),
(2,  '102', 2,  'Available',   1),
(3,  '103', 2,  'Occupied',    1),
(4,  '201', 3,  'Available',   2),
(5,  '202', 3,  'Occupied',    2),
(6,  '203', 4,  'Available',   2),
(7,  '301', 4,  'Reserved',    3),
(8,  '302', 5,  'Available',   3),
(9,  '303', 5,  'Occupied',    3),
(10, '401', 6,  'Available',   4),
(11, '402', 7,  'Occupied',    4),
(12, '501', 8,  'Available',   5),
(13, '502', 8,  'Maintenance', 5),
(14, 'D01', 9,  'Available',   0),
(15, 'D02', 9,  'Available',   0),
(16, 'G01', 10, 'Available',   0),
(17, '601', 11, 'Available',   6),
(18, '701', 12, 'Available',   7);
SET IDENTITY_INSERT dbo.Rooms OFF;
GO

-- ------------------------- Employees (12 records) -------------------------
SET IDENTITY_INSERT dbo.Employees ON;
INSERT INTO dbo.Employees (EmployeeID, FullName, Position, Phone, Email, Salary, HireDate) VALUES
(1,  'Ganesh Adhikari',    'General Manager',      '+977-9842000001', 'ganesh.adhikari@hvr.com.np',  85000.00, '2018-03-01'),
(2,  'Sita Devi Sharma',   'Front Desk Manager',   '+977-9842000002', 'sita.sharma@hvr.com.np',      45000.00, '2019-06-15'),
(3,  'Ram Bahadur Thapa',  'Receptionist',         '+977-9842000003', 'ram.thapa@hvr.com.np',        28000.00, '2020-01-10'),
(4,  'Laxmi Gurung',       'Receptionist',         '+977-9842000004', 'laxmi.gurung@hvr.com.np',     27000.00, '2021-04-20'),
(5,  'Bishnu K.C.',        'Housekeeping Head',    '+977-9842000005', 'bishnu.kc@hvr.com.np',        38000.00, '2019-09-01'),
(6,  'Purna Maya Rai',     'Housekeeper',          '+977-9842000006', 'purna.rai@hvr.com.np',        22000.00, '2022-02-14'),
(7,  'Suresh Pandey',      'Chef',                 '+977-9842000007', 'suresh.pandey@hvr.com.np',    42000.00, '2020-11-05'),
(8,  'Anita Shrestha',     'Restaurant Manager',   '+977-9842000008', 'anita.shrestha@hvr.com.np',   40000.00, '2021-07-01'),
(9,  'Dipak Bohara',       'Security Supervisor',  '+977-9842000009', 'dipak.bohara@hvr.com.np',     30000.00, '2019-12-12'),
(10, 'Kamala B.K.',        'Spa Therapist',        '+977-9842000010', 'kamala.bk@hvr.com.np',        32000.00, '2022-08-20'),
(11, 'Nabin Pradhan',      'Maintenance Engineer', '+977-9842000011', 'nabin.pradhan@hvr.com.np',    35000.00, '2020-05-18'),
(12, 'Rekha Thapa',        'Accountant',           '+977-9842000012', 'rekha.thapa@hvr.com.np',      48000.00, '2018-10-01');
SET IDENTITY_INSERT dbo.Employees OFF;
GO

-- ------------------------- Services (12 records) -------------------------
SET IDENTITY_INSERT dbo.Services ON;
INSERT INTO dbo.Services (ServiceID, ServiceName, ServicePrice, Description, IsActive) VALUES
(1,  'Continental Breakfast',  450.00,  'Daily buffet breakfast at rooftop restaurant', 1),
(2,  'Nepali Thali Dinner',    850.00,  'Traditional Nepali set meal',                    1),
(3,  'Laundry - Per Kg',       200.00,  'Wash and fold laundry service',                1),
(4,  'Airport Pickup',        2500.00,  'Pokhara Airport to hotel transfer',            1),
(5,  'Airport Drop',          2500.00,  'Hotel to Pokhara Airport transfer',            1),
(6,  'Spa - Full Body Massage', 3500.00, '60-minute Ayurvedic massage',                 1),
(7,  'Boating on Phewa Lake',  1800.00,  'One-hour private boat ride',                   1),
(8,  'Paragliding Booking',    9500.00,  'Sarangkot tandem paragliding arrangement',     1),
(9,  'Parking - Per Day',       300.00,  'Secured parking for private vehicles',         1),
(10, 'Room Service',            150.00,  'In-room dining service charge',                1),
(11, 'Extra Bed',              1200.00,  'Rollaway bed per night',                       1),
(12, 'Late Checkout',           800.00,  'Checkout extension until 4 PM',                1);
SET IDENTITY_INSERT dbo.Services OFF;
GO

-- ------------------------- Bookings (22 records) -------------------------
-- Dates spread across months for meaningful reports; no overlapping active bookings per room
SET IDENTITY_INSERT dbo.Bookings ON;
INSERT INTO dbo.Bookings (BookingID, GuestID, RoomID, BookingDate, CheckInDate, CheckOutDate, NumberOfGuests, BookingStatus) VALUES
(1,  1,  3,  '2024-06-01', '2024-06-10', '2024-06-13', 1, 'Checked-Out'),
(2,  2,  5,  '2024-06-05', '2024-06-15', '2024-06-18', 2, 'Checked-Out'),
(3,  3,  9,  '2024-06-08', '2024-06-20', '2024-06-25', 3, 'Checked-Out'),
(4,  4,  11, '2024-06-12', '2024-06-22', '2024-06-26', 2, 'Checked-Out'),
(5,  5,  2,  '2024-07-01', '2024-07-05', '2024-07-08', 2, 'Checked-Out'),
(6,  6,  6,  '2024-07-03', '2024-07-10', '2024-07-12', 2, 'Checked-Out'),
(7,  7,  8,  '2024-07-06', '2024-07-15', '2024-07-20', 4, 'Checked-Out'),
(8,  8,  4,  '2024-07-10', '2024-07-18', '2024-07-21', 2, 'Checked-Out'),
(9,  9,  10, '2024-07-15', '2024-07-25', '2024-07-28', 2, 'Checked-Out'),
(10, 10, 1,  '2024-08-01', '2024-08-05', '2024-08-07', 1, 'Checked-Out'),
(11, 11, 12, '2024-08-05', '2024-08-12', '2024-08-15', 3, 'Checked-Out'),
(12, 12, 17, '2024-08-10', '2024-08-18', '2024-08-22', 3, 'Checked-Out'),
(13, 13, 18, '2024-08-15', '2024-08-25', '2024-08-28', 4, 'Checked-Out'),
(14, 14, 7,  '2024-09-01', '2024-09-05', '2024-09-08', 2, 'Checked-Out'),
(15, 15, 14, '2024-09-05', '2024-09-10', '2024-09-12', 1, 'Checked-Out'),
(16, 1,  3,  '2025-01-10', '2025-01-20', '2025-01-23', 1, 'Checked-In'),
(17, 2,  5,  '2025-01-12', '2025-01-22', '2025-01-25', 2, 'Checked-In'),
(18, 4,  9,  '2025-01-15', '2025-01-25', '2025-01-28', 3, 'Checked-In'),
(19, 3,  11, '2025-02-01', '2025-02-10', '2025-02-14', 2, 'Booked'),
(20, 6,  6,  '2025-02-05', '2025-02-15', '2025-02-17', 2, 'Booked'),
(21, 8,  2,  '2025-02-08', '2025-02-18', '2025-02-20', 2, 'Booked'),
(22, 5,  4,  '2025-02-10', '2025-02-20', '2025-02-22', 2, 'Cancelled');
SET IDENTITY_INSERT dbo.Bookings OFF;
GO

-- ------------------------- Payments (28 records - includes partial payments) -------------------------
SET IDENTITY_INSERT dbo.Payments ON;
INSERT INTO dbo.Payments (PaymentID, BookingID, PaymentDate, Amount, PaymentMethod, PaymentStatus, ReferenceNo) VALUES
(1,  1,  '2024-06-10', 2500.00,  'Cash',          'Paid',    NULL),
(2,  1,  '2024-06-13', 5000.00,  'Card',          'Paid',    'CARD-20240613-001'),
(3,  2,  '2024-06-15', 4500.00,  'eSewa',         'Paid',    'ESW-88421'),
(4,  2,  '2024-06-18', 9000.00,  'eSewa',         'Paid',    'ESW-88455'),
(5,  3,  '2024-06-20', 15000.00, 'Bank Transfer', 'Paid',    'NIBL-TX-3301'),
(6,  3,  '2024-06-25', 22500.00, 'Bank Transfer', 'Paid',    'NIBL-TX-3308'),
(7,  4,  '2024-06-22', 24000.00, 'Card',          'Paid',    'CARD-20240622-004'),
(8,  5,  '2024-07-05', 3500.00,  'Cash',          'Paid',    NULL),
(9,  5,  '2024-07-08', 7000.00,  'Khalti',        'Paid',    'KHL-99201'),
(10, 6,  '2024-07-10', 5500.00,  'eSewa',         'Paid',    'ESW-90112'),
(11, 6,  '2024-07-12', 5500.00,  'Cash',          'Paid',    NULL),
(12, 7,  '2024-07-15', 15000.00, 'Bank Transfer', 'Paid',    'SCB-TX-7712'),
(13, 7,  '2024-07-20', 22500.00, 'Bank Transfer', 'Paid',    'SCB-TX-7720'),
(14, 8,  '2024-07-18', 4500.00,  'Card',          'Paid',    'CARD-20240718-008'),
(15, 8,  '2024-07-21', 9000.00,  'Fonepay',       'Paid',    'FP-22001'),
(16, 9,  '2024-07-25', 9500.00,  'Card',          'Paid',    'CARD-20240725-009'),
(17, 9,  '2024-07-28', 19000.00, 'Card',          'Paid',    'CARD-20240728-009'),
(18, 10, '2024-08-05', 2500.00,  'Cash',          'Paid',    NULL),
(19, 10, '2024-08-07', 2500.00,  'Cash',          'Paid',    NULL),
(20, 11, '2024-08-12', 18000.00, 'Bank Transfer', 'Paid',    'NIBL-TX-4102'),
(21, 12, '2024-08-18', 10000.00, 'eSewa',         'Partial', 'ESW-95001'),
(22, 12, '2024-08-22', 16000.00, 'eSewa',         'Paid',    'ESW-95088'),
(23, 13, '2024-08-25', 44000.00, 'Bank Transfer', 'Paid',    'HBL-TX-9901'),
(24, 14, '2024-09-05', 5500.00,  'Khalti',        'Paid',    'KHL-88001'),
(25, 15, '2024-09-10', 1600.00,  'Cash',          'Paid',    NULL),
(26, 16, '2025-01-20', 2500.00,  'Cash',          'Partial', NULL),
(27, 19, '2025-02-01', 12000.00, 'Card',          'Partial', 'CARD-20250201-019'),
(28, 20, '2025-02-05', 5500.00,  'eSewa',         'Pending', 'ESW-PEND-001');
SET IDENTITY_INSERT dbo.Payments OFF;
GO

-- ------------------------- BookingServices (26 records) -------------------------
SET IDENTITY_INSERT dbo.BookingServices ON;
INSERT INTO dbo.BookingServices (BookingServiceID, BookingID, ServiceID, Quantity, Subtotal, ServiceDate) VALUES
(1,  1,  1,  3,  1350.00,  '2024-06-10'),
(2,  1,  4,  1,  2500.00,  '2024-06-10'),
(3,  2,  1,  3,  1350.00,  '2024-06-15'),
(4,  2,  7,  1,  1800.00,  '2024-06-16'),
(5,  3,  2,  5,  4250.00,  '2024-06-20'),
(6,  3,  9,  5,  1500.00,  '2024-06-20'),
(7,  4,  6,  2,  7000.00,  '2024-06-22'),
(8,  4,  12, 1,   800.00,  '2024-06-26'),
(9,  5,  1,  3,  1350.00,  '2024-07-05'),
(10, 5,  5,  1,  2500.00,  '2024-07-08'),
(11, 6,  3,  4,   800.00,  '2024-07-11'),
(12, 7,  2,  5,  4250.00,  '2024-07-15'),
(13, 7,  11, 1,  1200.00,  '2024-07-15'),
(14, 8,  1,  3,  1350.00,  '2024-07-18'),
(15, 8,  7,  2,  3600.00,  '2024-07-19'),
(16, 9,  6,  1,  3500.00,  '2024-07-25'),
(17, 10, 1,  2,   900.00,  '2024-08-05'),
(18, 11, 8,  2, 19000.00,  '2024-08-12'),
(19, 11, 4,  1,  2500.00,  '2024-08-12'),
(20, 12, 1,  4,  1800.00,  '2024-08-18'),
(21, 13, 6,  4, 14000.00,  '2024-08-25'),
(22, 13, 9,  3,   900.00,  '2024-08-25'),
(23, 14, 1,  3,  1350.00,  '2024-09-05'),
(24, 16, 1,  3,  1350.00,  '2025-01-20'),
(25, 17, 3,  2,   400.00,  '2025-01-22'),
(26, 19, 6,  1,  3500.00,  '2025-02-01');
SET IDENTITY_INSERT dbo.BookingServices OFF;
GO

/* =============================================================================
   SECTION 5: INDEXES (Performance for joins, reports, and searches)
   ============================================================================= */
CREATE NONCLUSTERED INDEX IX_Rooms_RoomTypeID       ON dbo.Rooms (RoomTypeID);
CREATE NONCLUSTERED INDEX IX_Rooms_RoomStatus       ON dbo.Rooms (RoomStatus);
CREATE NONCLUSTERED INDEX IX_Bookings_GuestID       ON dbo.Bookings (GuestID);
CREATE NONCLUSTERED INDEX IX_Bookings_RoomID        ON dbo.Bookings (RoomID);
CREATE NONCLUSTERED INDEX IX_Bookings_CheckInDate   ON dbo.Bookings (CheckInDate);
CREATE NONCLUSTERED INDEX IX_Bookings_CheckOutDate  ON dbo.Bookings (CheckOutDate);
CREATE NONCLUSTERED INDEX IX_Bookings_Status        ON dbo.Bookings (BookingStatus);
CREATE NONCLUSTERED INDEX IX_Payments_BookingID     ON dbo.Payments (BookingID);
CREATE NONCLUSTERED INDEX IX_Payments_PaymentDate   ON dbo.Payments (PaymentDate);
CREATE NONCLUSTERED INDEX IX_BookingServices_BookingID ON dbo.BookingServices (BookingID);
CREATE NONCLUSTERED INDEX IX_BookingServices_ServiceID ON dbo.BookingServices (ServiceID);
GO

/* =============================================================================
   SECTION 6: USER-DEFINED FUNCTIONS
   ============================================================================= */

-- Scalar function: calculate number of nights between two dates
CREATE FUNCTION dbo.fn_CalculateNights
(
    @CheckInDate  DATE,
    @CheckOutDate DATE
)
RETURNS INT
AS
BEGIN
    RETURN DATEDIFF(DAY, @CheckInDate, @CheckOutDate);
END;
GO

-- Inline table-valued function: check room availability for a date range
CREATE FUNCTION dbo.fn_IsRoomAvailable
(
    @RoomID           INT,
    @CheckInDate      DATE,
    @CheckOutDate     DATE,
    @ExcludeBookingID INT = NULL
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        CASE
            WHEN EXISTS (
                SELECT 1
                FROM dbo.Bookings b
                WHERE b.RoomID = @RoomID
                  AND b.BookingStatus <> 'Cancelled'
                  AND b.BookingID <> ISNULL(@ExcludeBookingID, -1)
                  AND @CheckInDate  < b.CheckOutDate
                  AND @CheckOutDate > b.CheckInDate
            ) THEN CAST(0 AS BIT)
            ELSE CAST(1 AS BIT)
        END AS IsAvailable
);
GO

-- Inline function: room charge for a booking (nights * price per night)
CREATE FUNCTION dbo.fn_CalculateRoomCharge
(
    @BookingID INT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        b.BookingID,
        rt.TypeName,
        rt.PricePerNight,
        dbo.fn_CalculateNights(b.CheckInDate, b.CheckOutDate) AS Nights,
        CAST(
            rt.PricePerNight * dbo.fn_CalculateNights(b.CheckInDate, b.CheckOutDate)
            AS DECIMAL(12,2)
        ) AS RoomCharge
    FROM dbo.Bookings b
    INNER JOIN dbo.Rooms r     ON b.RoomID = r.RoomID
    INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID
    WHERE b.BookingID = @BookingID
);
GO

-- Inline function: outstanding balance for a booking
CREATE FUNCTION dbo.fn_GetBookingBalance
(
    @BookingID INT
)
RETURNS TABLE
AS
RETURN
(
    WITH Charges AS (
        SELECT
            b.BookingID,
            CAST(rt.PricePerNight * dbo.fn_CalculateNights(b.CheckInDate, b.CheckOutDate) AS DECIMAL(12,2)) AS RoomCharge,
            ISNULL((
                SELECT SUM(bs.Subtotal)
                FROM dbo.BookingServices bs
                WHERE bs.BookingID = b.BookingID
            ), 0) AS ServiceCharge
        FROM dbo.Bookings b
        INNER JOIN dbo.Rooms r      ON b.RoomID = r.RoomID
        INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID
        WHERE b.BookingID = @BookingID
    ),
    Paid AS (
        SELECT
            p.BookingID,
            ISNULL(SUM(CASE WHEN p.PaymentStatus IN ('Paid', 'Partial') THEN p.Amount ELSE 0 END), 0) AS TotalPaid
        FROM dbo.Payments p
        WHERE p.BookingID = @BookingID
        GROUP BY p.BookingID
    )
    SELECT
        c.BookingID,
        c.RoomCharge,
        c.ServiceCharge,
        c.RoomCharge + c.ServiceCharge AS GrandTotal,
        ISNULL(p.TotalPaid, 0) AS TotalPaid,
        c.RoomCharge + c.ServiceCharge - ISNULL(p.TotalPaid, 0) AS BalanceDue
    FROM Charges c
    LEFT JOIN Paid p ON c.BookingID = p.BookingID
);
GO

/* =============================================================================
   SECTION 7: VIEWS (Reusable report building blocks)
   ============================================================================= */

-- Available rooms right now
CREATE VIEW dbo.vw_AvailableRooms
AS
SELECT
    r.RoomID,
    r.RoomNumber,
    rt.TypeName,
    rt.PricePerNight,
    rt.MaxOccupancy,
    r.FloorNumber,
    r.RoomStatus
FROM dbo.Rooms r
INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID
WHERE r.RoomStatus = 'Available';
GO

-- Currently occupied rooms (active checked-in bookings)
CREATE VIEW dbo.vw_OccupiedRooms
AS
SELECT
    r.RoomID,
    r.RoomNumber,
    rt.TypeName,
    g.FullName AS GuestName,
    b.BookingID,
    b.CheckInDate,
    b.CheckOutDate,
    b.NumberOfGuests,
    b.BookingStatus
FROM dbo.Bookings b
INNER JOIN dbo.Rooms r      ON b.RoomID = r.RoomID
INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID
INNER JOIN dbo.Guests g     ON b.GuestID = g.GuestID
WHERE b.BookingStatus = 'Checked-In';
GO

-- Full booking details with guest, room, and type
CREATE VIEW dbo.vw_FullBookingDetails
AS
SELECT
    b.BookingID,
    b.BookingDate,
    b.CheckInDate,
    b.CheckOutDate,
    dbo.fn_CalculateNights(b.CheckInDate, b.CheckOutDate) AS Nights,
    b.NumberOfGuests,
    b.BookingStatus,
    g.GuestID,
    g.FullName AS GuestName,
    g.Phone AS GuestPhone,
    g.Email AS GuestEmail,
    r.RoomID,
    r.RoomNumber,
    rt.TypeName AS RoomType,
    rt.PricePerNight
FROM dbo.Bookings b
INNER JOIN dbo.Guests g     ON b.GuestID = g.GuestID
INNER JOIN dbo.Rooms r      ON b.RoomID = r.RoomID
INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID;
GO

-- Guest booking history
CREATE VIEW dbo.vw_GuestBookingHistory
AS
SELECT
    g.GuestID,
    g.FullName,
    b.BookingID,
    b.BookingDate,
    b.CheckInDate,
    b.CheckOutDate,
    r.RoomNumber,
    rt.TypeName,
    b.BookingStatus
FROM dbo.Guests g
INNER JOIN dbo.Bookings b   ON g.GuestID = b.GuestID
INNER JOIN dbo.Rooms r      ON b.RoomID = r.RoomID
INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID;
GO

-- Payment report view
CREATE VIEW dbo.vw_PaymentReport
AS
SELECT
    p.PaymentID,
    p.BookingID,
    g.FullName AS GuestName,
    r.RoomNumber,
    p.PaymentDate,
    p.Amount,
    p.PaymentMethod,
    p.PaymentStatus,
    p.ReferenceNo
FROM dbo.Payments p
INNER JOIN dbo.Bookings b ON p.BookingID = b.BookingID
INNER JOIN dbo.Guests g   ON b.GuestID = g.GuestID
INNER JOIN dbo.Rooms r    ON b.RoomID = r.RoomID;
GO

-- Bookings with outstanding balance
CREATE VIEW dbo.vw_PendingPayments
AS
SELECT
    bal.BookingID,
    g.FullName AS GuestName,
    r.RoomNumber,
    bal.GrandTotal,
    bal.TotalPaid,
    bal.BalanceDue,
    b.BookingStatus
FROM dbo.Bookings b
CROSS APPLY dbo.fn_GetBookingBalance(b.BookingID) bal
INNER JOIN dbo.Guests g ON b.GuestID = g.GuestID
INNER JOIN dbo.Rooms r  ON b.RoomID = r.RoomID
WHERE bal.BalanceDue > 0
  AND b.BookingStatus <> 'Cancelled';
GO

-- Service revenue breakdown
CREATE VIEW dbo.vw_ServiceRevenue
AS
SELECT
    s.ServiceID,
    s.ServiceName,
    SUM(bs.Quantity) AS TotalQuantityUsed,
    SUM(bs.Subtotal) AS TotalRevenue
FROM dbo.Services s
INNER JOIN dbo.BookingServices bs ON s.ServiceID = bs.ServiceID
INNER JOIN dbo.Bookings b ON bs.BookingID = b.BookingID
WHERE b.BookingStatus <> 'Cancelled'
GROUP BY s.ServiceID, s.ServiceName;
GO

-- Monthly booking and payment summary
CREATE VIEW dbo.vw_MonthlyBookingPayment
AS
SELECT
    YEAR(b.BookingDate)  AS BookingYear,
    MONTH(b.BookingDate) AS BookingMonth,
    COUNT(DISTINCT b.BookingID) AS TotalBookings,
    ISNULL(SUM(p.Amount), 0) AS TotalPayments
FROM dbo.Bookings b
LEFT JOIN dbo.Payments p
    ON b.BookingID = p.BookingID
   AND p.PaymentStatus IN ('Paid', 'Partial')
WHERE b.BookingStatus <> 'Cancelled'
GROUP BY YEAR(b.BookingDate), MONTH(b.BookingDate);
GO

-- Final bill summary per booking
CREATE VIEW dbo.vw_FinalBillSummary
AS
SELECT
    b.BookingID,
    g.FullName AS GuestName,
    r.RoomNumber,
    rt.TypeName,
    bal.RoomCharge,
    bal.ServiceCharge,
    bal.GrandTotal,
    bal.TotalPaid,
    bal.BalanceDue
FROM dbo.Bookings b
INNER JOIN dbo.Guests g     ON b.GuestID = g.GuestID
INNER JOIN dbo.Rooms r      ON b.RoomID = r.RoomID
INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID
CROSS APPLY dbo.fn_GetBookingBalance(b.BookingID) bal
WHERE b.BookingStatus <> 'Cancelled';
GO

/* =============================================================================
   SECTION 8: STORED PROCEDURES
   ============================================================================= */

-- ---------------------------------------------------------------------------
-- sp_CreateBooking: Safe booking creation with validation and transaction
-- Prevents double booking, validates dates and guest capacity
-- ---------------------------------------------------------------------------
CREATE PROCEDURE dbo.sp_CreateBooking
    @GuestID         INT,
    @RoomID          INT,
    @CheckInDate     DATE,
    @CheckOutDate    DATE,
    @NumberOfGuests  INT,
    @BookingStatus   VARCHAR(30) = 'Booked',
    @NewBookingID    INT OUTPUT,
    @ResultMessage   VARCHAR(500) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @NewBookingID = NULL;
    SET @ResultMessage = '';

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Validate guest exists
        IF NOT EXISTS (SELECT 1 FROM dbo.Guests WHERE GuestID = @GuestID)
        BEGIN
            SET @ResultMessage = 'Error: Guest ID does not exist.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate room exists
        IF NOT EXISTS (SELECT 1 FROM dbo.Rooms WHERE RoomID = @RoomID)
        BEGIN
            SET @ResultMessage = 'Error: Room ID does not exist.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate checkout after checkin
        IF @CheckOutDate <= @CheckInDate
        BEGIN
            SET @ResultMessage = 'Error: Check-out date must be after check-in date.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate booking status
        IF @BookingStatus NOT IN ('Booked', 'Checked-In', 'Checked-Out', 'Cancelled')
        BEGIN
            SET @ResultMessage = 'Error: Invalid booking status.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Validate guest count against room type capacity
        IF @NumberOfGuests > (
            SELECT rt.MaxOccupancy
            FROM dbo.Rooms r
            INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID
            WHERE r.RoomID = @RoomID
        )
        BEGIN
            SET @ResultMessage = 'Error: Number of guests exceeds room type maximum occupancy.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Check room not in maintenance
        IF EXISTS (
            SELECT 1 FROM dbo.Rooms
            WHERE RoomID = @RoomID AND RoomStatus = 'Maintenance'
        )
        BEGIN
            SET @ResultMessage = 'Error: Room is under maintenance and cannot be booked.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Prevent double booking (overlapping dates)
        IF EXISTS (
            SELECT 1
            FROM dbo.Bookings b
            WHERE b.RoomID = @RoomID
              AND b.BookingStatus <> 'Cancelled'
              AND @CheckInDate  < b.CheckOutDate
              AND @CheckOutDate > b.CheckInDate
        )
        BEGIN
            SET @ResultMessage = 'Error: Room is already booked for overlapping dates.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        -- Insert booking
        INSERT INTO dbo.Bookings
            (GuestID, RoomID, BookingDate, CheckInDate, CheckOutDate, NumberOfGuests, BookingStatus)
        VALUES
            (@GuestID, @RoomID, CAST(GETDATE() AS DATE), @CheckInDate, @CheckOutDate, @NumberOfGuests, @BookingStatus);

        SET @NewBookingID = SCOPE_IDENTITY();

        -- Update room status when appropriate
        IF @BookingStatus = 'Checked-In'
            UPDATE dbo.Rooms SET RoomStatus = 'Occupied' WHERE RoomID = @RoomID;
        ELSE IF @BookingStatus = 'Booked'
            UPDATE dbo.Rooms SET RoomStatus = 'Reserved' WHERE RoomID = @RoomID AND RoomStatus = 'Available';

        COMMIT TRANSACTION;
        SET @ResultMessage = 'Success: Booking created. Booking ID = ' + CAST(@NewBookingID AS VARCHAR(20));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SET @ResultMessage = 'Error: ' + ERROR_MESSAGE();
    END CATCH
END;
GO

-- ---------------------------------------------------------------------------
-- sp_GetFinalBill: Display complete bill for a booking
-- ---------------------------------------------------------------------------
CREATE PROCEDURE dbo.sp_GetFinalBill
    @BookingID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.Bookings WHERE BookingID = @BookingID)
    BEGIN
        RAISERROR('Booking ID does not exist.', 16, 1);
        RETURN;
    END

    -- Header: guest and room info
    SELECT
        b.BookingID,
        g.FullName AS GuestName,
        g.Phone,
        g.Email,
        r.RoomNumber,
        rt.TypeName AS RoomType,
        b.CheckInDate,
        b.CheckOutDate,
        dbo.fn_CalculateNights(b.CheckInDate, b.CheckOutDate) AS Nights,
        rt.PricePerNight,
        b.BookingStatus
    FROM dbo.Bookings b
    INNER JOIN dbo.Guests g     ON b.GuestID = g.GuestID
    INNER JOIN dbo.Rooms r      ON b.RoomID = r.RoomID
    INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID
    WHERE b.BookingID = @BookingID;

    -- Service line items
    SELECT
        s.ServiceName,
        bs.Quantity,
        s.ServicePrice AS UnitPrice,
        bs.Subtotal,
        bs.ServiceDate
    FROM dbo.BookingServices bs
    INNER JOIN dbo.Services s ON bs.ServiceID = s.ServiceID
    WHERE bs.BookingID = @BookingID;

    -- Payment history
    SELECT
        p.PaymentDate,
        p.Amount,
        p.PaymentMethod,
        p.PaymentStatus,
        p.ReferenceNo
    FROM dbo.Payments p
    WHERE p.BookingID = @BookingID
    ORDER BY p.PaymentDate;

    -- Totals
    SELECT
        bal.RoomCharge,
        bal.ServiceCharge,
        bal.GrandTotal,
        bal.TotalPaid,
        bal.BalanceDue,
        CASE
            WHEN bal.BalanceDue <= 0 THEN 'Fully Paid'
            WHEN bal.TotalPaid > 0  THEN 'Partially Paid'
            ELSE 'Payment Pending'
        END AS PaymentSummary
    FROM dbo.fn_GetBookingBalance(@BookingID) bal;
END;
GO

-- ---------------------------------------------------------------------------
-- sp_SearchAvailableRooms: Find rooms free for a given date range
-- ---------------------------------------------------------------------------
CREATE PROCEDURE dbo.sp_SearchAvailableRooms
    @CheckInDate  DATE,
    @CheckOutDate DATE,
    @RoomTypeID   INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @CheckOutDate <= @CheckInDate
    BEGIN
        RAISERROR('Check-out date must be after check-in date.', 16, 1);
        RETURN;
    END

    SELECT
        r.RoomID,
        r.RoomNumber,
        rt.TypeName,
        rt.PricePerNight,
        rt.MaxOccupancy,
        r.FloorNumber,
        r.RoomStatus
    FROM dbo.Rooms r
    INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID
    CROSS APPLY dbo.fn_IsRoomAvailable(r.RoomID, @CheckInDate, @CheckOutDate, NULL) av
    WHERE av.IsAvailable = 1
      AND r.RoomStatus <> 'Maintenance'
      AND (@RoomTypeID IS NULL OR r.RoomTypeID = @RoomTypeID)
    ORDER BY rt.PricePerNight, r.RoomNumber;
END;
GO

-- ---------------------------------------------------------------------------
-- sp_RecordPayment: Record a payment with validation
-- ---------------------------------------------------------------------------
CREATE PROCEDURE dbo.sp_RecordPayment
    @BookingID      INT,
    @Amount         DECIMAL(10,2),
    @PaymentMethod  VARCHAR(30),
    @PaymentStatus  VARCHAR(30) = 'Paid',
    @ReferenceNo    VARCHAR(50) = NULL,
    @NewPaymentID   INT OUTPUT,
    @ResultMessage  VARCHAR(500) OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET @NewPaymentID = NULL;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM dbo.Bookings WHERE BookingID = @BookingID)
        BEGIN
            SET @ResultMessage = 'Error: Booking not found.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        IF @Amount <= 0
        BEGIN
            SET @ResultMessage = 'Error: Payment amount must be greater than zero.';
            ROLLBACK TRANSACTION;
            RETURN;
        END

        INSERT INTO dbo.Payments (BookingID, PaymentDate, Amount, PaymentMethod, PaymentStatus, ReferenceNo)
        VALUES (@BookingID, CAST(GETDATE() AS DATE), @Amount, @PaymentMethod, @PaymentStatus, @ReferenceNo);

        SET @NewPaymentID = SCOPE_IDENTITY();
        COMMIT TRANSACTION;
        SET @ResultMessage = 'Success: Payment recorded. Payment ID = ' + CAST(@NewPaymentID AS VARCHAR(20));
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        SET @ResultMessage = 'Error: ' + ERROR_MESSAGE();
    END CATCH
END;
GO

/* =============================================================================
   SECTION 9: TRIGGERS
   ============================================================================= */

-- ---------------------------------------------------------------------------
-- trg_Bookings_PreventDoubleBooking
-- Database-level safety net in addition to sp_CreateBooking
-- ---------------------------------------------------------------------------
CREATE TRIGGER dbo.trg_Bookings_PreventDoubleBooking
ON dbo.Bookings
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.Bookings b
            ON i.RoomID = b.RoomID
           AND i.BookingID <> b.BookingID
           AND i.BookingStatus <> 'Cancelled'
           AND b.BookingStatus <> 'Cancelled'
           AND i.CheckInDate  < b.CheckOutDate
           AND i.CheckOutDate > b.CheckInDate
    )
    BEGIN
        RAISERROR('Double booking prevented: room already reserved for overlapping dates.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END
END;
GO

-- ---------------------------------------------------------------------------
-- trg_Bookings_UpdateRoomStatus
-- Keeps room status in sync when booking status changes
-- ---------------------------------------------------------------------------
CREATE TRIGGER dbo.trg_Bookings_UpdateRoomStatus
ON dbo.Bookings
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Set room to Occupied on check-in
    UPDATE r
    SET r.RoomStatus = 'Occupied'
    FROM dbo.Rooms r
    INNER JOIN inserted i ON r.RoomID = i.RoomID
    WHERE i.BookingStatus = 'Checked-In';

    -- Set room to Available on check-out or cancellation
    UPDATE r
    SET r.RoomStatus = 'Available'
    FROM dbo.Rooms r
    INNER JOIN inserted i ON r.RoomID = i.RoomID
    WHERE i.BookingStatus IN ('Checked-Out', 'Cancelled');

    -- Set room to Reserved for future booked status
    UPDATE r
    SET r.RoomStatus = 'Reserved'
    FROM dbo.Rooms r
    INNER JOIN inserted i ON r.RoomID = i.RoomID
    WHERE i.BookingStatus = 'Booked'
      AND r.RoomStatus = 'Available';
END;
GO

-- ---------------------------------------------------------------------------
-- trg_BookingServices_ValidateSubtotal
-- Ensures subtotal matches quantity * service price
-- ---------------------------------------------------------------------------
CREATE TRIGGER dbo.trg_BookingServices_ValidateSubtotal
ON dbo.BookingServices
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.Services s ON i.ServiceID = s.ServiceID
        WHERE i.Subtotal <> CAST(i.Quantity * s.ServicePrice AS DECIMAL(10,2))
    )
    BEGIN
        RAISERROR('Subtotal must equal Quantity multiplied by Service Price.', 16, 1);
        ROLLBACK TRANSACTION;
        RETURN;
    END
END;
GO

/* =============================================================================
   SECTION 10: TRANSACTION EXAMPLES (COMMIT and ROLLBACK)
   ============================================================================= */

-- Example 10A: Successful transaction - add service to booking and record payment
BEGIN TRANSACTION;
BEGIN TRY
  DECLARE @TestBookingID INT = 16;

  INSERT INTO dbo.BookingServices (BookingID, ServiceID, Quantity, Subtotal, ServiceDate)
  VALUES (@TestBookingID, 10, 1, 150.00, CAST(GETDATE() AS DATE));

  INSERT INTO dbo.Payments (BookingID, PaymentDate, Amount, PaymentMethod, PaymentStatus)
  VALUES (@TestBookingID, CAST(GETDATE() AS DATE), 150.00, 'Cash', 'Paid');

  COMMIT TRANSACTION;
  PRINT 'Transaction 10A: COMMITTED - Service and payment added successfully.';
END TRY
BEGIN CATCH
  ROLLBACK TRANSACTION;
  PRINT 'Transaction 10A: ROLLED BACK - ' + ERROR_MESSAGE();
END CATCH;
GO

-- Example 10B: Failed transaction - invalid subtotal triggers rollback
BEGIN TRANSACTION;
BEGIN TRY
  INSERT INTO dbo.BookingServices (BookingID, ServiceID, Quantity, Subtotal, ServiceDate)
  VALUES (17, 1, 2, 999.00, CAST(GETDATE() AS DATE)); -- Wrong subtotal on purpose

  COMMIT TRANSACTION;
  PRINT 'Transaction 10B: COMMITTED (unexpected).';
END TRY
BEGIN CATCH
  ROLLBACK TRANSACTION;
  PRINT 'Transaction 10B: ROLLED BACK (expected) - ' + ERROR_MESSAGE();
END CATCH;
GO

/* =============================================================================
   SECTION 11: DML EXAMPLES (INSERT, UPDATE, DELETE)
   ============================================================================= */

-- UPDATE: Mark a booked reservation as checked-in
UPDATE dbo.Bookings
SET BookingStatus = 'Checked-In'
WHERE BookingID = 19 AND BookingStatus = 'Booked';
GO

-- UPDATE: Correct guest phone number
UPDATE dbo.Guests
SET Phone = '+977-9841000099'
WHERE GuestID = 10;
GO

-- DELETE: Remove a cancelled booking's pending payment (if any)
DELETE FROM dbo.Payments
WHERE BookingID = 22 AND PaymentStatus = 'Pending';
GO

/* =============================================================================
   SECTION 12: TEST QUERIES (Demonstrate SQL features for coursework)
   ============================================================================= */

-- 12A: INNER JOIN - Active bookings with guest and room details
SELECT
    b.BookingID,
    g.FullName,
    r.RoomNumber,
    rt.TypeName,
    b.CheckInDate,
    b.CheckOutDate,
    b.BookingStatus
FROM dbo.Bookings b
INNER JOIN dbo.Guests g     ON b.GuestID = g.GuestID
INNER JOIN dbo.Rooms r      ON b.RoomID = r.RoomID
INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID
WHERE b.BookingStatus IN ('Booked', 'Checked-In')
ORDER BY b.CheckInDate;
GO

-- 12B: LEFT JOIN - All guests including those with no booking
SELECT
    g.GuestID,
    g.FullName,
    b.BookingID,
    COALESCE(b.BookingStatus, 'No Booking') AS BookingStatus
FROM dbo.Guests g
LEFT JOIN dbo.Bookings b ON g.GuestID = b.GuestID
ORDER BY g.GuestID;
GO

-- 12C: Aggregate + GROUP BY + HAVING - Room types booked more than once
SELECT
    rt.TypeName,
    COUNT(b.BookingID) AS BookingCount
FROM dbo.RoomTypes rt
INNER JOIN dbo.Rooms r      ON rt.RoomTypeID = r.RoomTypeID
INNER JOIN dbo.Bookings b   ON r.RoomID = b.RoomID
WHERE b.BookingStatus <> 'Cancelled'
GROUP BY rt.TypeName
HAVING COUNT(b.BookingID) > 1
ORDER BY BookingCount DESC;
GO

-- 12D: Subquery - Guests who spent above average total payment
SELECT
    g.GuestID,
    g.FullName,
    GuestTotal.TotalSpent
FROM dbo.Guests g
INNER JOIN (
    SELECT
        b.GuestID,
        SUM(p.Amount) AS TotalSpent
    FROM dbo.Bookings b
    INNER JOIN dbo.Payments p ON b.BookingID = p.BookingID
    WHERE p.PaymentStatus IN ('Paid', 'Partial')
    GROUP BY b.GuestID
) GuestTotal ON g.GuestID = GuestTotal.GuestID
WHERE GuestTotal.TotalSpent > (
    SELECT AVG(GuestAvg.AvgSpent)
    FROM (
        SELECT
            b2.GuestID,
            SUM(p2.Amount) AS AvgSpent
        FROM dbo.Bookings b2
        INNER JOIN dbo.Payments p2 ON b2.BookingID = p2.BookingID
        WHERE p2.PaymentStatus IN ('Paid', 'Partial')
        GROUP BY b2.GuestID
    ) GuestAvg
)
ORDER BY GuestTotal.TotalSpent DESC;
GO

-- 12E: Date functions - Bookings in year 2024
SELECT
    BookingID,
    CheckInDate,
    CheckOutDate,
    YEAR(CheckInDate)  AS CheckInYear,
    MONTH(CheckInDate) AS CheckInMonth,
    DATEDIFF(DAY, CheckInDate, CheckOutDate) AS Nights
FROM dbo.Bookings
WHERE YEAR(BookingDate) = 2024
ORDER BY CheckInDate;
GO

-- 12F: CASE and ISNULL - Categorize bookings by length of stay
SELECT
    BookingID,
    DATEDIFF(DAY, CheckInDate, CheckOutDate) AS Nights,
    CASE
        WHEN DATEDIFF(DAY, CheckInDate, CheckOutDate) = 1 THEN 'Short Stay (1 night)'
        WHEN DATEDIFF(DAY, CheckInDate, CheckOutDate) BETWEEN 2 AND 4 THEN 'Medium Stay'
        ELSE 'Long Stay (5+ nights)'
    END AS StayCategory
FROM dbo.Bookings
WHERE BookingStatus <> 'Cancelled';
GO

/* =============================================================================
   SECTION 13: HOTEL MANAGEMENT REPORTS (Required for coursework)
   ============================================================================= */

-- REPORT 1: Available Rooms
SELECT * FROM dbo.vw_AvailableRooms ORDER BY FloorNumber, RoomNumber;
GO

-- REPORT 2: Occupied Rooms
SELECT * FROM dbo.vw_OccupiedRooms ORDER BY RoomNumber;
GO

-- REPORT 3: Guest Booking History
SELECT * FROM dbo.vw_GuestBookingHistory ORDER BY GuestID, CheckInDate DESC;
GO

-- REPORT 4: Full Booking Details
SELECT * FROM dbo.vw_FullBookingDetails ORDER BY BookingID;
GO

-- REPORT 5: Payment Report
SELECT * FROM dbo.vw_PaymentReport ORDER BY PaymentDate DESC;
GO

-- REPORT 6: Pending Payment Report
SELECT * FROM dbo.vw_PendingPayments ORDER BY BalanceDue DESC;
GO

-- REPORT 7: Total Hotel Revenue (room + services + payments received)
SELECT
    ISNULL(SUM(p.Amount), 0) AS TotalPaymentRevenue
FROM dbo.Payments p
WHERE p.PaymentStatus IN ('Paid', 'Partial');
GO

-- REPORT 8: Revenue by Room Type
SELECT
    rt.TypeName,
    COUNT(DISTINCT b.BookingID) AS TotalBookings,
    SUM(dbo.fn_CalculateNights(b.CheckInDate, b.CheckOutDate)) AS TotalNights,
    SUM(
        rt.PricePerNight * dbo.fn_CalculateNights(b.CheckInDate, b.CheckOutDate)
    ) AS RoomRevenue
FROM dbo.Bookings b
INNER JOIN dbo.Rooms r      ON b.RoomID = r.RoomID
INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID
WHERE b.BookingStatus <> 'Cancelled'
GROUP BY rt.TypeName
ORDER BY RoomRevenue DESC;
GO

-- REPORT 9: Revenue by Payment Method
SELECT
    p.PaymentMethod,
    COUNT(*) AS PaymentCount,
    SUM(p.Amount) AS TotalAmount,
    AVG(p.Amount) AS AverageAmount,
    MIN(p.Amount) AS MinPayment,
    MAX(p.Amount) AS MaxPayment
FROM dbo.Payments p
WHERE p.PaymentStatus IN ('Paid', 'Partial')
GROUP BY p.PaymentMethod
ORDER BY TotalAmount DESC;
GO

-- REPORT 10: Service Revenue Report
SELECT * FROM dbo.vw_ServiceRevenue ORDER BY TotalRevenue DESC;
GO

-- REPORT 11: Most Used Hotel Service
SELECT TOP 1
    s.ServiceName,
    SUM(bs.Quantity) AS TotalQuantity,
    SUM(bs.Subtotal) AS TotalRevenue
FROM dbo.Services s
INNER JOIN dbo.BookingServices bs ON s.ServiceID = bs.ServiceID
GROUP BY s.ServiceName
ORDER BY TotalQuantity DESC;
GO

-- REPORT 12: Most Booked Room Type
SELECT TOP 1
    rt.TypeName,
    COUNT(b.BookingID) AS BookingCount
FROM dbo.RoomTypes rt
INNER JOIN dbo.Rooms r    ON rt.RoomTypeID = r.RoomTypeID
INNER JOIN dbo.Bookings b ON r.RoomID = b.RoomID
WHERE b.BookingStatus <> 'Cancelled'
GROUP BY rt.TypeName
ORDER BY BookingCount DESC;
GO

-- REPORT 13: Guest Who Spent the Highest Amount
SELECT TOP 1
    g.FullName,
    SUM(p.Amount) AS TotalSpent
FROM dbo.Guests g
INNER JOIN dbo.Bookings b ON g.GuestID = b.GuestID
INNER JOIN dbo.Payments p ON b.BookingID = p.BookingID
WHERE p.PaymentStatus IN ('Paid', 'Partial')
GROUP BY g.FullName
ORDER BY TotalSpent DESC;
GO

-- REPORT 14: Rooms Never Booked
SELECT
    r.RoomID,
    r.RoomNumber,
    rt.TypeName,
    r.RoomStatus
FROM dbo.Rooms r
INNER JOIN dbo.RoomTypes rt ON r.RoomTypeID = rt.RoomTypeID
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.Bookings b WHERE b.RoomID = r.RoomID
)
ORDER BY r.RoomNumber;
GO

-- REPORT 15: Guests With No Booking
SELECT
    g.GuestID,
    g.FullName,
    g.Phone,
    g.Email
FROM dbo.Guests g
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.Bookings b WHERE b.GuestID = g.GuestID
);
GO

-- REPORT 16: Employees With Salary Above Average
SELECT
    e.EmployeeID,
    e.FullName,
    e.Position,
    e.Salary
FROM dbo.Employees e
WHERE e.Salary > (SELECT AVG(Salary) FROM dbo.Employees)
ORDER BY e.Salary DESC;
GO

-- REPORT 17: Monthly Booking and Payment Report
SELECT * FROM dbo.vw_MonthlyBookingPayment ORDER BY BookingYear, BookingMonth;
GO

-- REPORT 18: Final Bill Report (Room + Service Charge)
SELECT * FROM dbo.vw_FinalBillSummary ORDER BY BookingID;
GO

-- REPORT 19: Booking Date Range Report (example: June-August 2024)
SELECT
    b.BookingID,
    g.FullName,
    r.RoomNumber,
    b.BookingDate,
    b.CheckInDate,
    b.CheckOutDate,
    b.BookingStatus
FROM dbo.Bookings b
INNER JOIN dbo.Guests g ON b.GuestID = g.GuestID
INNER JOIN dbo.Rooms r  ON b.RoomID = r.RoomID
WHERE b.BookingDate BETWEEN '2024-06-01' AND '2024-08-31'
ORDER BY b.BookingDate;
GO

-- REPORT 20: Room Availability Search for Selected Date Range
EXEC dbo.sp_SearchAvailableRooms
    @CheckInDate  = '2025-03-01',
    @CheckOutDate = '2025-03-05',
    @RoomTypeID   = NULL;
GO

/* =============================================================================
   SECTION 14: STORED PROCEDURE DEMONSTRATION
   ============================================================================= */

-- Demo: Create a new valid booking
DECLARE @NewID INT, @Msg VARCHAR(500);
EXEC dbo.sp_CreateBooking
    @GuestID        = 9,
    @RoomID         = 1,
    @CheckInDate    = '2025-03-10',
    @CheckOutDate   = '2025-03-12',
    @NumberOfGuests = 1,
    @BookingStatus  = 'Booked',
    @NewBookingID   = @NewID OUTPUT,
    @ResultMessage  = @Msg OUTPUT;
SELECT @NewID AS NewBookingID, @Msg AS ResultMessage;
GO

-- Demo: Attempt double booking (should fail)
DECLARE @NewID2 INT, @Msg2 VARCHAR(500);
EXEC dbo.sp_CreateBooking
    @GuestID        = 10,
    @RoomID         = 3,
    @CheckInDate    = '2025-01-21',
    @CheckOutDate   = '2025-01-24',
    @NumberOfGuests = 1,
    @BookingStatus  = 'Booked',
    @NewBookingID   = @NewID2 OUTPUT,
    @ResultMessage  = @Msg2 OUTPUT;
SELECT @NewID2 AS NewBookingID, @Msg2 AS ResultMessage;
GO

-- Demo: Final bill for booking
EXEC dbo.sp_GetFinalBill @BookingID = 4;
GO

/* =============================================================================
   SECTION 15: FINAL VERIFICATION QUERIES
   ============================================================================= */

-- Count records in every table
SELECT 'RoomTypes'       AS TableName, COUNT(*) AS RecordCount FROM dbo.RoomTypes
UNION ALL SELECT 'Guests',         COUNT(*) FROM dbo.Guests
UNION ALL SELECT 'Rooms',          COUNT(*) FROM dbo.Rooms
UNION ALL SELECT 'Employees',      COUNT(*) FROM dbo.Employees
UNION ALL SELECT 'Bookings',       COUNT(*) FROM dbo.Bookings
UNION ALL SELECT 'Payments',       COUNT(*) FROM dbo.Payments
UNION ALL SELECT 'Services',       COUNT(*) FROM dbo.Services
UNION ALL SELECT 'BookingServices',COUNT(*) FROM dbo.BookingServices
ORDER BY TableName;
GO

-- List all constraints on core tables
SELECT
    t.name AS TableName,
    c.name AS ConstraintName,
    c.type_desc AS ConstraintType
FROM sys.tables t
INNER JOIN sys.check_constraints c ON t.object_id = c.parent_object_id
WHERE t.schema_id = SCHEMA_ID('dbo')
ORDER BY TableName, ConstraintName;
GO

-- List all indexes
SELECT
    t.name AS TableName,
    i.name AS IndexName,
    i.type_desc AS IndexType
FROM sys.indexes i
INNER JOIN sys.tables t ON i.object_id = t.object_id
WHERE t.schema_id = SCHEMA_ID('dbo')
  AND i.name IS NOT NULL
ORDER BY TableName, IndexName;
GO

-- List views, procedures, functions, triggers
SELECT name, type_desc
FROM sys.objects
WHERE schema_id = SCHEMA_ID('dbo')
  AND type IN ('V', 'P', 'FN', 'IF', 'TR')
ORDER BY type_desc, name;
GO

-- Data load verification (stops false "success" if inserts failed earlier)
DECLARE @GuestCount    INT = (SELECT COUNT(*) FROM dbo.Guests);
DECLARE @BookingCount  INT = (SELECT COUNT(*) FROM dbo.Bookings);
DECLARE @PaymentCount  INT = (SELECT COUNT(*) FROM dbo.Payments);

IF @GuestCount < 16 OR @BookingCount < 22 OR @PaymentCount < 28
BEGIN
    RAISERROR(
        'DATA LOAD INCOMPLETE: Guests=%d, Bookings=%d, Payments=%d. Re-run the full script from Section 1.',
        16, 1, @GuestCount, @BookingCount, @PaymentCount
    );
END
ELSE
BEGIN
    PRINT '=============================================================================';
    PRINT ' HotelManagementSystem database built successfully.';
    PRINT ' All tables, data, constraints, indexes, views, procedures,';
    PRINT ' functions, triggers, transactions, and reports are ready.';
    PRINT '=============================================================================';
END
GO
