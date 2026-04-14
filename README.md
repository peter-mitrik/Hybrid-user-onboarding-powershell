# Hybrid User Onboarding with PowerShell

PowerShell onboarding script for hybrid environments using:

- Active Directory
- Microsoft Graph
- Microsoft 365 license assignment

## Features

- Creates user in Active Directory
- Assigns manager, department, title
- Adds user to AD groups
- Waits for Entra ID sync
- Sets usage location
- Assigns M365 license

## Technologies

- PowerShell
- Active Directory module
- Microsoft Graph PowerShell SDK

## Example use case

Automating the onboarding of new employees in hybrid AD + Microsoft 365 environments.

## Future improvements

- CSV bulk onboarding
- HTML reporting
- department-based templates
- Exchange Online mailbox configuration