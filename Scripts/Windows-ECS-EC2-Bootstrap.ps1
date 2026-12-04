
# ============================================================
# Windows ECS EC2 Instance - Bootstrap Automation
# Purpose:
#   1. Configure Windows environment
#   2. Initialize ECS Agent
#   3. Prepare application log directories
#   4. Configure gMSA and CredentialSpec
#
# Prerequisites:
#   - ECS-optimized Windows Server AMI
#   - EC2 instance joined to Active Directory
#   - Instance computer account authorized for gMSA
#   - IAM permissions and network access configured
# ============================================================

$ErrorActionPreference = "Stop"

# ---------------- CONFIGURATION ----------------

$EcsClusterName   = "YOUR-ECS-CLUSTER"
$GmsaAccountName  = "YOUR-GMSA-ACCOUNT"
$CredentialSpec   = "app_service_account"

$LogRoot          = "C:\AutomationLogs"
$MainLog          = "$LogRoot\bootstrap.log"
$ApplicationLogs  = @(
    "C:\AppLogs",
    "C:\AppLogs\Web",
    "C:\AppLogs\API"
)

# ---------------- LOGGING ----------------

New-Item -Path $LogRoot -ItemType Directory -Force |
    Out-Null

Start-Transcript -Path $MainLog -Append

try {

    Write-Output "===== ECS EC2 Bootstrap Started ====="
    Write-Output "Time: $(Get-Date)"

    # ---------------- STEP 1: WINDOWS SETUP ----------------

    Write-Output "Configuring Windows environment..."

    Set-TimeZone -Id "UTC"

    # Configure ECS execution role override
    [Environment]::SetEnvironmentVariable(
        "ECS_ENABLE_AWSLOGS_EXECUTIONROLE_OVERRIDE",
        "true",
        "Machine"
    )

    # ---------------- STEP 2: ECS INITIALIZATION ----------------

    Write-Output "Initializing ECS Agent..."

    if (-not (Get-Command Initialize-ECSAgent -ErrorAction SilentlyContinue)) {
        throw "Initialize-ECSAgent command not found. Verify ECS-optimized Windows AMI."
    }

    Initialize-ECSAgent `
        -Cluster $EcsClusterName `
        -EnableTaskIAMRole `
        -EnableTaskENI `
        -LoggingDrivers '["json-file","awslogs"]'

    Set-Service -Name AmazonECS -StartupType Automatic

    Start-Service -Name AmazonECS -ErrorAction SilentlyContinue

    Write-Output "ECS Agent initialization completed."

    # ---------------- STEP 3: APPLICATION LOG DIRECTORIES ----------------

    Write-Output "Creating application log directories..."

    foreach ($Directory in $ApplicationLogs) {

        New-Item -Path $Directory `
            -ItemType Directory `
            -Force | Out-Null

        Write-Output "Created: $Directory"
    }

    # ---------------- STEP 4: ACTIVE DIRECTORY CHECK ----------------

    Write-Output "Checking Active Directory membership..."

    $ComputerSystem = Get-CimInstance Win32_ComputerSystem

    if (-not $ComputerSystem.PartOfDomain) {
        throw "Instance is not domain joined. Complete secure domain join first."
    }

    Import-Module ActiveDirectory -ErrorAction Stop

    # ---------------- STEP 5: gMSA CONFIGURATION ----------------

    Write-Output "Configuring gMSA..."

    Install-PackageProvider `
        -Name NuGet `
        -MinimumVersion 2.8.5.208 `
        -Force

    Install-Module `
        -Name CredentialSpec `
        -Repository PSGallery `
        -Scope AllUsers `
        -Force `
        -AllowClobber

    Import-Module CredentialSpec -ErrorAction Stop

    # Install the gMSA on the Windows ECS host
    Install-ADServiceAccount -Identity $GmsaAccountName

    # Verify gMSA functionality
    if (-not (Test-ADServiceAccount -Identity $GmsaAccountName)) {
        throw "gMSA validation failed. Check AD permissions and password retrieval authorization."
    }

    # Generate CredentialSpec
    New-CredentialSpec `
        -Name $CredentialSpec `
        -AccountName $GmsaAccountName

    Write-Output "gMSA and CredentialSpec configured successfully."

    # ---------------- STEP 6: VALIDATION ----------------

    Write-Output "Validating ECS service..."

    $EcsService = Get-Service -Name AmazonECS

    if ($EcsService.Status -ne "Running") {
        throw "ECS Agent service is not running."
    }

    Write-Output "===== Bootstrap Completed Successfully ====="

}
catch {

    Write-Output "BOOTSTRAP FAILED: $($_.Exception.Message)"

    throw
}
finally {

    Stop-Transcript
}