[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$FirstName,

    [Parameter(Mandatory = $true)]
    [string]$LastName,

    [Parameter(Mandatory = $true)]
    [string]$SamAccountName,

    [Parameter(Mandatory = $true)]
    [string]$UserPrincipalName,   # napr. john.smith@firma.sk

    [Parameter(Mandatory = $true)]
    [string]$DisplayName,

    [Parameter(Mandatory = $true)]
    [string]$OUPath,              # napr. OU=Users,DC=firma,DC=local

    [Parameter(Mandatory = $true)]
    [string]$Department,

    [Parameter(Mandatory = $true)]
    [string]$JobTitle,

    [Parameter(Mandatory = $true)]
    [string]$ManagerUPN,

    [Parameter(Mandatory = $true)]
    [string]$TemporaryPassword,

    [Parameter(Mandatory = $false)]
    [string[]]$ADGroups = @(),

    [Parameter(Mandatory = $false)]
    [string]$UsageLocation = "SK",

    [Parameter(Mandatory = $false)]
    [string]$LicenseSkuPartNumber = "SPE_E3" # zmeň podľa tenant licencie
)

# =========================
# CONFIG
# =========================
$LogFolder = ".\Logs"
$LogFile = Join-Path $LogFolder ("Onboarding_{0}.log" -f (Get-Date -Format "yyyyMMdd_HHmmss"))

# =========================
# FUNCTIONS
# =========================
function Write-Log {
    param(
        [string]$Message,
        [ValidateSet("INFO","WARN","ERROR")]
        [string]$Level = "INFO"
    )

    if (-not (Test-Path $LogFolder)) {
        New-Item -Path $LogFolder -ItemType Directory -Force | Out-Null
    }

    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $line = "$timestamp [$Level] $Message"
    Write-Host $line
    Add-Content -Path $LogFile -Value $line
}

function Test-Prerequisites {
    Write-Log "Checking required modules..."

    $requiredModules = @("ActiveDirectory", "Microsoft.Graph.Users", "Microsoft.Graph.Identity.DirectoryManagement")

    foreach ($module in $requiredModules) {
        if (-not (Get-Module -ListAvailable -Name $module)) {
            throw "Required module '$module' is not installed."
        }
    }

    Write-Log "All required modules found."
}

function Connect-ToGraph {
    Write-Log "Connecting to Microsoft Graph..."
    try {
        Connect-MgGraph -Scopes "User.ReadWrite.All","Group.Read.All","Directory.ReadWrite.All","Organization.Read.All" -NoWelcome
        $context = Get-MgContext
        Write-Log "Connected to Microsoft Graph as $($context.Account)"
    }
    catch {
        throw "Failed to connect to Microsoft Graph. $($_.Exception.Message)"
    }
}

function Get-LicenseSkuId {
    param(
        [string]$SkuPartNumber
    )

    Write-Log "Looking up license SKU for '$SkuPartNumber'..."

    $skus = Get-MgSubscribedSku
    $sku = $skus | Where-Object { $_.SkuPartNumber -eq $SkuPartNumber }

    if (-not $sku) {
        throw "License SKU '$SkuPartNumber' not found in tenant."
    }

    Write-Log "Found SKU '$SkuPartNumber' with SkuId '$($sku.SkuId)'."
    return $sku.SkuId
}

function New-AdUserAccount {
    param(
        [string]$GivenName,
        [string]$Surname,
        [string]$Sam,
        [string]$UPN,
        [string]$Name,
        [string]$OU,
        [string]$Dept,
        [string]$Title,
        [string]$Manager,
        [string]$Password
    )

    Write-Log "Creating AD user '$Name'..."

    $securePassword = ConvertTo-SecureString $Password -AsPlainText -Force

    $managerUser = Get-ADUser -Filter "UserPrincipalName -eq '$Manager'" -ErrorAction Stop

    New-ADUser `
        -Name $Name `
        -GivenName $GivenName `
        -Surname $Surname `
        -SamAccountName $Sam `
        -UserPrincipalName $UPN `
        -DisplayName $Name `
        -Path $OU `
        -Department $Dept `
        -Title $Title `
        -Manager $managerUser.DistinguishedName `
        -AccountPassword $securePassword `
        -Enabled $true `
        -ChangePasswordAtLogon $true `
        -ErrorAction Stop

    Write-Log "AD user '$Name' created successfully."
}

function Add-AdUserToGroups {
    param(
        [string]$Sam,
        [string[]]$Groups
    )

    if (-not $Groups -or $Groups.Count -eq 0) {
        Write-Log "No AD groups specified. Skipping group assignment." "WARN"
        return
    }

    foreach ($group in $Groups) {
        try {
            Add-ADGroupMember -Identity $group -Members $Sam -ErrorAction Stop
            Write-Log "Added '$Sam' to group '$group'."
        }
        catch {
            Write-Log "Failed to add '$Sam' to group '$group'. $($_.Exception.Message)" "ERROR"
        }
    }
}

function Wait-ForCloudUser {
    param(
        [string]$UPN,
        [int]$MaxAttempts = 12,
        [int]$DelaySeconds = 30
    )

    Write-Log "Waiting for Entra ID / cloud user '$UPN' to become available..."

    for ($i = 1; $i -le $MaxAttempts; $i++) {
        try {
            $user = Get-MgUser -UserId $UPN -ErrorAction Stop
            if ($user) {
                Write-Log "Cloud user '$UPN' found."
                return $user
            }
        }
        catch {
            Write-Log "Attempt $i/$MaxAttempts: cloud user not found yet."
        }

        Start-Sleep -Seconds $DelaySeconds
    }

    throw "Cloud user '$UPN' did not appear within expected time. Check Azure AD Connect sync."
}

function Set-CloudUsageLocation {
    param(
        [string]$UPN,
        [string]$Location
    )

    Write-Log "Setting UsageLocation='$Location' for '$UPN'..."

    Update-MgUser -UserId $UPN -UsageLocation $Location -ErrorAction Stop

    Write-Log "UsageLocation set successfully."
}

function Assign-M365License {
    param(
        [string]$UPN,
        [guid]$SkuId
    )

    Write-Log "Assigning M365 license '$SkuId' to '$UPN'..."

    $addLicenses = @(
        @{
            SkuId = $SkuId
        }
    )

    $removeLicenses = @()

    Set-MgUserLicense -UserId $UPN -AddLicenses $addLicenses -RemoveLicenses $removeLicenses -ErrorAction Stop

    Write-Log "License assigned successfully."
}

# =========================
# MAIN
# =========================
try {
    Write-Log "===== START USER ONBOARDING ====="

    Test-Prerequisites

    Import-Module ActiveDirectory -ErrorAction Stop

    # 1. Check if AD user already exists
    $existingAdUser = Get-ADUser -Filter "SamAccountName -eq '$SamAccountName' -or UserPrincipalName -eq '$UserPrincipalName'" -ErrorAction SilentlyContinue
    if ($existingAdUser) {
        throw "User already exists in Active Directory."
    }

    # 2. Create AD user
    New-AdUserAccount `
        -GivenName $FirstName `
        -Surname $LastName `
        -Sam $SamAccountName `
        -UPN $UserPrincipalName `
        -Name $DisplayName `
        -OU $OUPath `
        -Dept $Department `
        -Title $JobTitle `
        -Manager $ManagerUPN `
        -Password $TemporaryPassword

    # 3. Add to AD groups
    Add-AdUserToGroups -Sam $SamAccountName -Groups $ADGroups

    # 4. Connect to Graph
    Connect-ToGraph

    # 5. Wait for synced cloud user
    $cloudUser = Wait-ForCloudUser -UPN $UserPrincipalName

    # 6. Set usage location
    Set-CloudUsageLocation -UPN $UserPrincipalName -Location $UsageLocation

    # 7. Get license SKU ID
    $skuId = Get-LicenseSkuId -SkuPartNumber $LicenseSkuPartNumber

    # 8. Assign license
    Assign-M365License -UPN $UserPrincipalName -SkuId $skuId

    Write-Log "===== USER ONBOARDING COMPLETED SUCCESSFULLY ====="
}
catch {
    Write-Log "Onboarding failed: $($_.Exception.Message)" "ERROR"
    throw
}
finally {
    Disconnect-MgGraph | Out-Null
    Write-Log "Disconnected from Microsoft Graph."
}