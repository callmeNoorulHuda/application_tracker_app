# Application Tracker

[![Flutter Desktop](https://img.shields.io/badge/Flutter-3.x--Desktop-blue.svg?logo=flutter)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/Platform-Windows%20x64-0078D6.svg?logo=windows)](https://microsoft.com)
[![Database](https://img.shields.io/badge/Database-Microsoft%20SQL%20Server-CC292B.svg?logo=microsoftsqlserver)](https://www.microsoft.com/sql-server)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

**Application Tracker** is a feature-rich, high-performance **Windows Desktop application** built with **Flutter** (Material 3 design system) and backed by **Microsoft SQL Server**.

It is specifically designed for job seekers, students, and professionals to streamline, organize, and track applications for **Jobs, Internships, Master's (MS) / PhD Programs, Scholarships, Fellowships**, and custom career opportunities.

---

## 📸 Overview & Key Highlights

Application Tracker eliminates chaotic spreadsheets and lost application links by centralizing your entire application lifecycle into a responsive desktop dashboard.

```
+-----------------------------------------------------------------------------------+
|                        APPLICATION TRACKER DESKTOP SHELL                          |
+==================+================================================================+
|  [Icon] Tracker  |  📊 SUMMARY CARDS (Total | Applied | Pending | Due Soon...)    |
|                  |  ------------------------------------------------------------  |
|  [F] Apps        |  🔍 SEARCH & FILTERS (Search Org, Role, Status, Type...)       |
|  [E] Deadlines   |  ------------------------------------------------------------  |
|  [S] Settings    |  📋 APPLICATIONS TABLE (Type | Org | Role | Link | Actions)   |
|                  |  ------------------------------------------------------------  |
|  (o) Connected   |  ✅ CHECKLIST PROGRESS BARS & ACTION STEPS                     |
+------------------+================================================================+
```

---

## 🌟 Comprehensive Feature Set

### 1. 💼 All Applications Dashboard (`ApplicationsScreen`)
- **Full Application Lifecycle Tracking:** Record and maintain complete details for every opportunity:
  - Application Type (Job, Internship, MS Program, Scholarship, Fellowship, Other)
  - Organization / University name & Position / Program title
  - Application Deadline & Date Applied
  - Application Status (*Planned, Applied, Under Review, Interview / Test, Offer, Accepted, Rejected, Waitlisted, Withdrawn*)
  - Resume Version used & Other Documents submitted (SOP, Cover Letter, Portfolios)
  - Specific Options chosen (Track, Sub-specialization, Location, Intake term)
  - Direct Application Web Links & Referral/Contact Details
  - Follow-up Dates & Outcome / Interview Feedback Notes
- **Dynamic Responsive Summary Cards:**
  - **Total Applications:** Overall count of tracked opportunities.
  - **Applied:** Applications submitted.
  - **Not Applied Yet:** Opportunities currently in progress or planned.
  - **Due in 7 Days:** High-priority upcoming deadlines requiring immediate focus.
  - **Deadline Passed:** Opportunities whose deadline date has passed without submission.
  - **Offers / Accepted:** Success metrics and accepted offers.
- **Adaptive Layout Engine:** Automatically reflows summary cards and search toolbars across window resizes (2 to 6 columns) to eliminate horizontal scrolling and layout overflows.
- **Instant Search & Multi-Criteria Filtering:**
  - Real-time text search across Organization, Role, Resume, Options, and Notes.
  - Type & Status dropdown filter chips with instant reset button.
- **Interactive Data Table:**
  - Color-coded status chips.
  - One-click **"Open Link"** web browser launch for application portals.
  - Quick action buttons for Editing and Deleting applications.

### 2. ⏰ Deadlines & Action Steps Checklists (`DeadlinesScreen`)
- **Categorized Timeline Buckets:**
  1. **Still to Apply:** Active opportunities sorted by upcoming deadline.
  2. **Deadline Passed, Not Applied:** Past opportunities needing status updates.
  3. **Already Applied:** Submitted applications undergoing review/interview.
- **Urgency Badges:** Visual badges highlighting time remaining (*DUE TODAY*, *In 3 days*, *Passed X days ago*).
- **Checklist Progress Bar:** Visual linear progress indicator (`LinearProgressIndicator`) with live percentage score (e.g. `4/6 steps completed - 67%`).
- **Interactive Checklist Management:**
  - **Standard Checklist Template:** One-click insertion of default steps (*Update resume/CV*, *Cover letter/SOP*, *Transcripts*, *Recommendation letters*, *Fill application form*, *Final submit*).
  - **Custom Step Addition:** Add custom steps directly to any application card (supports pressing **`Enter`** to submit).
  - Quick check/uncheck status updates with instant database persistence.

### 3. 📊 Data Exporting & Reporting
- **Microsoft Excel (`.xlsx`) Export:** Generates formatted Excel workbooks containing two structured sheets:
  - **Sheet 1 (`Applications`):** Full record of all application fields, dates, links, and remaining steps.
  - **Sheet 2 (`Steps`):** Detailed breakdown of every checklist item across all applications.

### 4. ⚙️ SQL Server Settings (`SettingsScreen`)
- **Direct ADO.NET Integration:** Communicates with SQL Server via lightweight parameterized PowerShell scripts, avoiding bulky external server proxies.
- **Authentication Modes:**
  - **Windows Authentication (Trusted Connection):** Uses current Windows credentials.
  - **SQL Server Authentication:** Custom SQL username & password login.
- **One-Click Local SQLEXPRESS Preset:** Automatically fills `localhost\SQLEXPRESS` and defaults to Windows Authentication.
- **Diagnostic Connection Tester:** Validates server connectivity and returns human-readable diagnostic messages.

---

## 🏗️ System Architecture & Data Flow

```mermaid
graph TD
    A[Flutter Main Shell UI] -->|User Actions| B[TrackerProvider]
    B -->|State Management| C[DatabaseService]
    C -->|Executes .ps1 Scripts| D[Windows PowerShell Runtime]
    D -->|ADO.NET System.Data.SqlClient| E[Microsoft SQL Server]
    E -->|Database Table / Views| D
    D -->|UTF-8 JSON Output| C
    C -->|Parses Models| B
    B -->|NotifyListeners| A
```

---

## 🗄️ SQL Server Setup & Initialization Script

To set up the database in **SQL Server Management Studio (SSMS)** or via **Azure Data Studio / sqlcmd**, run the script below:

```sql
-- 1. Create Database
IF NOT EXISTS (SELECT * FROM sys.databases WHERE name = 'ApplicationTracker')
BEGIN
    CREATE DATABASE ApplicationTracker;
END
GO

USE ApplicationTracker;
GO

-- 2. Create Applications Table
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'dbo.Applications') AND type in (N'U'))
BEGIN
    CREATE TABLE dbo.Applications (
        AppId VARCHAR(50) NOT NULL PRIMARY KEY,
        AppType NVARCHAR(50) NOT NULL,
        Organization NVARCHAR(150) NOT NULL,
        RoleProgram NVARCHAR(150) NULL,
        Deadline DATE NULL,
        DateApplied DATE NULL,
        Status NVARCHAR(50) NOT NULL DEFAULT 'Planned',
        ResumeUsed NVARCHAR(100) NULL,
        OtherDocs NVARCHAR(MAX) NULL,
        OptionsChosen NVARCHAR(200) NULL,
        ApplicationLink NVARCHAR(500) NULL,
        Contact NVARCHAR(150) NULL,
        FollowUpDate DATE NULL,
        Notes NVARCHAR(MAX) NULL,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSDATETIME()
    );
END
GO

-- 3. Create ApplicationSteps Table
IF NOT EXISTS (SELECT * FROM sys.objects WHERE object_id = OBJECT_ID(N'dbo.ApplicationSteps') AND type in (N'U'))
BEGIN
    CREATE TABLE dbo.ApplicationSteps (
        StepId INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        AppId VARCHAR(50) NOT NULL,
        StepText NVARCHAR(200) NOT NULL,
        IsDone BIT NOT NULL DEFAULT 0,
        CONSTRAINT FK_ApplicationSteps_Applications FOREIGN KEY (AppId) 
            REFERENCES dbo.Applications(AppId) ON DELETE CASCADE
    );
END
GO

-- 4. Create Deadlines View
IF EXISTS (SELECT * FROM sys.views WHERE object_id = OBJECT_ID(N'dbo.vw_Deadlines'))
    DROP VIEW dbo.vw_Deadlines;
GO

CREATE VIEW dbo.vw_Deadlines AS
SELECT 
    a.AppId,
    a.AppType,
    a.Organization,
    a.RoleProgram,
    a.Deadline,
    a.DateApplied,
    a.Status AS AppliedState,
    CASE 
        WHEN a.DateApplied IS NOT NULL THEN 1
        WHEN a.Status IN ('Applied', 'Under Review', 'Interview / Test', 'Offer', 'Accepted', 'Rejected', 'Waitlisted') THEN 1
        ELSE 0
    END AS IsApplied
FROM dbo.Applications a;
GO
```

---

## 📁 Project Directory Structure

```
application_tracker/
├── lib/
│   ├── db/
│   │   └── database_service.dart       # SQL Server ADO.NET / PowerShell communication layer
│   ├── models/
│   │   ├── app_settings.dart          # Connection settings & connection string generator
│   │   ├── application.dart           # Application model & status constants
│   │   ├── application_step.dart      # Checklist action step model
│   │   └── deadline_view.dart         # Computed deadline view model
│   ├── providers/
│   │   └── tracker_provider.dart      # Provider state management & Excel exporter
│   ├── screens/
│   │   ├── application_form_dialog.dart# Form dialog to add/edit applications
│   │   ├── applications_screen.dart   # Main applications dashboard table & summary metrics
│   │   ├── deadlines_screen.dart      # Action checklist, progress bars, & deadlines view
│   │   ├── main_shell.dart            # Main Shell layout with NavigationRail sidebar
│   │   └── settings_screen.dart       # SQL Server connection configuration screen
│   └── main.dart                      # Flutter app entry point & desktop window setup
├── pubspec.yaml                       # Package dependencies (provider, excel, file_picker, etc.)
└── README.md                          # Project documentation
```

---

## ⚡ Setup & Execution Guide

### Prerequisites
- **Operating System:** Windows 10 / 11 (x64)
- **Flutter SDK:** Flutter 3.x with Windows desktop support (`flutter config --enable-windows-desktop`)
- **SQL Server:** Microsoft SQL Server / SQL Server Express (`SQLEXPRESS`)
- **Developer Mode:** Enabled under Windows Settings -> **Privacy & Security > For developers**.

### Step-by-Step Instructions

1. **Clone the Repository:**
   ```powershell
   git clone https://github.com/your-username/application_tracker.git
   cd application_tracker
   ```

2. **Install Flutter Packages:**
   ```powershell
   flutter pub get
   ```

3. **Run the Application on Windows:**
   ```powershell
   flutter run -d windows
   ```

4. **Connect Database:**
   - On initial launch, if database connection fails, the app automatically navigates to **Settings**.
   - Click **Use Local SQLEXPRESS** (populates `localhost\SQLEXPRESS`).
   - Click **Test Connection** -> **Save Settings**.

---

## 🔧 Troubleshooting Common Build & Connection Issues

### 1. `PathExistsException: Cannot create link... (OS Error: errno = 183)`
- **Cause:** Stale symlinks left over in `windows\flutter\ephemeral\.plugin_symlinks\` from interrupted builds.
- **Fix:** Run the clean command in PowerShell:
  ```powershell
  flutter clean
  Remove-Item -Recurse -Force windows\flutter\ephemeral
  flutter pub get
  flutter run -d windows
  ```

### 2. `Could not connect to SQL Server database "ApplicationTracker" on server "localhost"`
- **Cause:** SQL Server Express instance name is `localhost\SQLEXPRESS` (or `.\SQLEXPRESS`), whereas `localhost` looks for a non-existent default instance (`MSSQLSERVER`).
- **Fix:** In **Settings**, change Server Name to `localhost\SQLEXPRESS`.

### 3. `A RenderFlex overflowed by X pixels`
- **Fix:** All screen layouts (`ApplicationsScreen`, `DeadlinesScreen`, `SettingsScreen`) use responsive `Wrap`, `ConstrainedBox`, and `Expanded` boundaries so overflow errors do not occur.

---

## ⌨️ Keyboard Shortcuts & UX Conveniences

- **`Enter` Key in Step Input:** Type a custom step in the checklist field and press `Enter` to submit immediately.
- **Filter Reset Button:** Click **Reset Filters** in `ApplicationsScreen` to clear search text and reset type/status dropdowns.
- **Sidebar Status Dot:** Live green/red indicator in the Navigation Rail showing database connection status.

---

## 📜 License

This project is open-source and available under the [MIT License](LICENSE).
