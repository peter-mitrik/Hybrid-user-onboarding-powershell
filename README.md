# M365 Security Audit Tool (PowerShell + Microsoft Graph)

## Overview

This project provides an automated security audit for Microsoft 365 tenants using PowerShell and Microsoft Graph API.

It helps administrators quickly identify security gaps such as missing Multi-Factor Authentication (MFA) and review Conditional Access configurations.

---

## Problem

In many organizations, security checks in Microsoft 365 are performed manually or inconsistently.

Common challenges include:
- Lack of visibility into users without MFA
- Limited insight into Conditional Access policies
- Time-consuming manual audits
- Inconsistent reporting for compliance and security reviews

---

## Solution

This tool automates key security checks by:

- Retrieving all users from Microsoft Entra ID
- Detecting users without MFA enabled
- Extracting Conditional Access policy configurations
- Generating structured CSV reports for further analysis

---

## Features

- MFA status audit for all users
- Conditional Access policy overview
- Automated data collection via Microsoft Graph API
- CSV report generation
- Lightweight and easy to run

---

## Technologies Used

- PowerShell
- Microsoft Graph API
- Microsoft Graph PowerShell SDK
- Microsoft Entra ID (Azure AD)

---

## Requirements

- PowerShell 5.1 or PowerShell 7+
- Microsoft Graph PowerShell SDK
- Microsoft 365 tenant
- Required permissions:
  - User.Read.All
  - Directory.Read.All
  - AuditLog.Read.All
  - Policy.Read.All

Install required modules:

```powershell
Install-Module Microsoft.Graph -Scope CurrentUser