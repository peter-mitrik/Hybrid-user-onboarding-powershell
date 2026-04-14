# Hybrid User Onboarding Automation – Overview

## Purpose

This project demonstrates automation of user onboarding in a hybrid IT environment using PowerShell.

The goal is to reduce manual administrative work and standardize the onboarding process across:

- Active Directory (on-premises)
- Microsoft 365 (cloud)
- Microsoft Entra ID (Azure AD)

---

## Problem

In many organizations, onboarding a new employee involves multiple manual steps:

- Creating a user in Active Directory
- Assigning attributes (department, manager, title)
- Adding to security groups
- Waiting for Azure AD Connect synchronization
- Assigning Microsoft 365 licenses

This process is time-consuming, error-prone, and inconsistent.

---

## Solution

This script automates the entire onboarding workflow:

1. Creates a user in Active Directory
2. Assigns required attributes and manager
3. Adds the user to predefined AD groups
4. Waits for the user to synchronize to Microsoft Entra ID
5. Sets Usage Location
6. Assigns Microsoft 365 license using Microsoft Graph

---

## Architecture

Components used:

- PowerShell (automation engine)
- Active Directory module (on-prem user management)
- Microsoft Graph PowerShell SDK (cloud operations)
- Azure AD Connect (synchronization layer)

---

## Key Features

- Modular functions (easy to extend)
- Logging (for troubleshooting and audit)
- Error handling (try/catch)
- Hybrid environment support
- License assignment via Graph API

---

## Benefits

- Reduces onboarding time
- Minimizes human error
- Standardizes user provisioning
- Improves operational efficiency

---

## Future Improvements

- Bulk onboarding from CSV
- HTML reporting
- Department-based templates
- Integration with ticketing systems (ServiceNow, Jira)
- Automatic mailbox configuration
- Role-based access assignment

---

## Target Audience

- System administrators
- Cloud engineers
- IT operations teams
- Managed service providers (MSPs)

---

## Peter Mitrik Note

This project is part of a personal portfolio demonstrating skills in:

- PowerShell automation
- Microsoft 365 / Entra ID administration
- Hybrid identity environments
- REST API / Microsoft Graph usage