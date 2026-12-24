# Backup Manager

### Windows Backup & Management Utility

A Windows-based backup management application designed to simplify backup job configuration, scheduling, and data management through an intuitive graphical interface.

---

## 📸 Screenshots

![Backup Manager Main Interface](Images/Screenshot.png)

*Backup Manager – Main Interface*

---

## ✨ Features

- **User-Friendly Interface** – Simple Windows Forms graphical interface.
- **Backup Job Management** – Create and manage backup job configurations.
- **JSON Storage** – Store backup configurations using JSON.
- **Folder Browsing** – Browse and select folders for backup configuration.
- **Task Scheduler Integration** – Windows scheduled task management (currently in development).
- **UAC Privilege Management** – Support for Normal and Highest privilege execution options.

---

## 📖 How to Use

### 1. Create a Backup Job

1. Open Backup Manager.
2. Click **Create Job** to configure a new backup job.
3. Add the configured job to the job list.
4. Review your job configuration.

### 2. Save Backup Jobs

Click **Save Job** to apply and save your configurations.

When you save:

- The backup job configuration is saved into a JSON file.
- The job is registered in Windows Task Scheduler.
- The scheduled task is automatically created based on the configured job settings.
- Your saved jobs are displayed in the job list.

> **Note:** Saving the job triggers the task registration process. Ensure Backup Manager has the required Windows permissions.

---

### 🗑️ How to Remove a Backup Job

To remove an existing scheduled backup job:

1. Open Backup Manager.
2. Select the job you want to remove.
3. Remove the selected job from the job list.
4. Click **Save Job** to apply the changes.

**Automatic Task Removal:**

- The corresponding scheduled task is automatically deleted from Windows Task Scheduler.
- The JSON configuration is updated.
- If all jobs are removed, the job list will be empty.
- No manual deletion through Windows Task Scheduler is required.

---

## 🛠️ Development

| Component | Technology |
|---|---|
| Platform | Microsoft Windows |
| Interface | Windows Forms |
| Language | PowerShell |
| Configuration Storage | JSON |
| Scheduling | Windows Task Scheduler |

---

## 🚀 Development Roadmap

| Version | Feature | Status |
|---|---|---|
| Beta 1 | User Interface | ✅ Completed |
| Beta 2 | JSON Storage | ✅ Completed |
| Beta 3 | Browse & Job Management | ✅ Completed |
| Beta 4 | Task Scheduler Integration | ✅ Completed |
| Beta 5 | Backup Engine | ✅ Completed |
| Beta 6 | 7-Zip Backup Integration | ✅ Completed |
| Beta 7 | Testing & Validation | ✅ Completed |
| Beta 8 | Versioned Backup & Retention Days | ✅ Completed |
| **v2.1.0** | **Official Initial Stable Release** | ✅ **Released** |

---

## 📥 Download

Download the latest release from the GitHub Releases section.

**Requirements:**
- Microsoft Windows
- PowerShell
- Appropriate Windows permissions for scheduled task management

---

## 🔒 License & Copyright

Copyright © 2026 JC. All rights reserved.

This project is distributed under its own proprietary license.

See [LICENSE](LICENSE.md) for details.

---

## 👨‍💻 Developer

Developed by JC.

GitHub: [GitHub Profile](https://github.com/JackChoo-JC)

---

*Backup Manager – Simplifying Windows Backup Management.*
