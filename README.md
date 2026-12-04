# Windows ECS on EC2 – PowerShell Automation

Automating Windows-based Amazon ECS container instances using PowerShell and EC2 User Data, with Active Directory and Group Managed Service Account (gMSA) integration.

## Overview

Running legacy applications on containers sometimes requires additional infrastructure configuration, especially when applications depend on Windows authentication and Active Directory integration.

This project demonstrates how to automate the initialization and configuration of Windows EC2 instances used as Amazon ECS container hosts.

The automation uses PowerShell through EC2 User Data to prepare Windows instances, initialize the ECS agent, configure logging directories, and integrate gMSA for Windows container workloads.

## Why ECS on EC2 instead of Fargate?

The application in this use case is built on the .NET Framework and requires Windows container authentication through gMSA.

Although Amazon ECS on Fargate supports Windows containers, it does not support gMSA for Windows containers.

Therefore, ECS with the EC2 launch type is selected to provide the required gMSA integration and control over the Windows container host.

| Requirement | ECS on EC2 | ECS on Fargate |
|---|---|---|
| Windows containers | Supported | Supported |
| Windows container gMSA | Supported | Not supported |
| Host-level configuration | Available | Limited |
| Infrastructure management | Customer managed | AWS managed |

## Architecture

The architecture follows this workflow:

1. Launch a Windows EC2 instance.
2. Execute PowerShell automation through EC2 User Data.
3. Configure the Windows environment.
4. Initialize and register the ECS agent with the ECS cluster.
5. Enable Task IAM Roles and Task ENI.
6. Prepare application and IIS logging directories.
7. Integrate the instance with Active Directory.
8. Install and validate the gMSA account.
9. Generate the CredentialSpec file.
10. Prepare the instance to run Windows container workloads.

## Automation Features

### 1. Windows Instance Initialization
- Configure Windows environment settings.
- Set the required time zone.
- Create automation log directories.
- Enable execution of the bootstrap workflow.

### 2. ECS Agent Configuration
- Initialize the ECS agent.
- Register the EC2 instance with the configured ECS cluster.
- Enable Task IAM Role support.
- Enable Task ENI support.
- Configure supported logging drivers.
- Configure the ECS service to start automatically.

### 3. Application Logging Setup
- Automatically create application log directories.
- Prepare separate directories for web and API workloads.
- Configure directory permissions according to operational requirements.

### 4. Active Directory Integration
- Validate domain membership.
- Load the Active Directory PowerShell module.
- Prepare the Windows host for domain-integrated container workloads.

### 5. gMSA Configuration
- Install the required PowerShell modules.
- Install and validate the Group Managed Service Account.
- Generate the CredentialSpec file.
- Prepare the Windows host for gMSA-enabled containers.

## Technologies Used

- Amazon Web Services (AWS)
- Amazon ECS
- Amazon EC2
- Windows Server
- PowerShell
- Active Directory
- Group Managed Service Accounts (gMSA)
- CredentialSpec
- Windows Containers
- .NET Framework

## Repository Structure

```text
windows-ecs-ec2-automation/
│
├── README.md
│
├── scripts/
│   └── Windows-ECS-EC2-Bootstrap.ps1
│
├── diagrams/
│   └── ecs-ec2-architecture.png
│
└── docs/
    └── prerequisites.md
```

## Prerequisites

Before executing the automation, ensure the following:

- An ECS-optimized Windows Server AMI.
- An existing Amazon ECS cluster.
- An EC2 instance profile with the required ECS permissions.
- Network connectivity to AWS services and Active Directory.
- Active Directory domain membership.
- An existing gMSA account.
- Appropriate permissions for the EC2 computer account to retrieve the gMSA managed password.
- Required Windows PowerShell modules.
- Appropriate ECS task execution and task IAM roles.

**Important:** Domain joining and gMSA authorization must be completed through an approved and secure workflow before running the relevant gMSA configuration steps.

## Deployment Workflow

1. Configure the ECS cluster name and gMSA account in the PowerShell script.
2. Prepare the ECS-optimized Windows Server AMI.
3. Configure the EC2 instance profile and network access.
4. Ensure the instance is domain joined and authorized for gMSA.
5. Add the PowerShell bootstrap script to EC2 User Data or execute it through an approved automation mechanism.
6. Launch the EC2 instance.
7. Review the bootstrap logs.
8. Validate ECS agent registration and gMSA functionality.
9. Configure the ECS task definition with the generated CredentialSpec.

## Validation

Useful commands to validate the configuration:

**Check ECS Agent service:**

```powershell
Get-Service AmazonECS
```

**Check Active Directory membership:**

```powershell
Get-CimInstance Win32_ComputerSystem |
Select-Object Name, Domain, PartOfDomain
```

**Validate gMSA:**

```powershell
Test-ADServiceAccount -Identity "YOUR-GMSA-ACCOUNT"
```

**Check generated CredentialSpec files:**

```powershell
Get-ChildItem "C:\ProgramData\Docker\CredentialSpecs"
```

**Review automation logs:**

```powershell
Get-Content "C:\AutomationLogs\bootstrap.log" -Tail 50
```

## Benefits

- Reduces repetitive Windows EC2 configuration.
- Standardizes ECS container host initialization.
- Simplifies infrastructure onboarding.
- Automates gMSA preparation.
- Improves operational consistency.
- Reduces manual configuration errors.

## Security Considerations

- Never hardcode Active Directory passwords or AWS credentials.
- Use IAM roles instead of embedded AWS access keys.
- Avoid granting unnecessary permissions to Everyone.
- Follow least-privilege principles for directory access.
- Store secrets in approved secret-management systems.
- Validate domain and gMSA permissions before production deployment.

## References

- [Amazon ECS Documentation](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/Welcome.html)
- [Amazon ECS Windows Containers](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/ECS_Windows.html)
- [Amazon ECS gMSA Configuration](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/windows-gmsa.html)
- [AWS Fargate Documentation](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/AWS_Fargate.html)

## Disclaimer

This repository is a sanitized technical demonstration intended for learning and knowledge sharing.

Adapt the configuration, permissions, and deployment steps to your own AWS and Active Directory environment before production use.

---

**Author:** Cloud & Infrastructure Engineering  
**Project:** Windows ECS EC2 Bootstrap Automation  
**Focus:** AWS | PowerShell | DevOps | Windows Containers | Automation