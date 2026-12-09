$dsrmPwd = Read-Host "DSRM password" -AsSecureString
$cred = Get-Credential
$serverIP = Read-Host("Enter the server IP address")
$session = New-PSSession -ComputerName $serverIP -Credential $cred -ErrorAction Stop
$result = Invoke-Command -Session $session -ScriptBlock {
    param($domainName, $domainBiosName, $dsrmPwd)
    $addsInstalled = (Get-WindowsFeature -Name AD-Domain-Services).Installed
    $dnsInstalled = (Get-WindowsFeature -Name DNS).Installed
    $RADIUSInstalled = (Get-WindowsFeature -Name NPAS).Installed

    $output = @()

    if (-not $dnsInstalled) {
        $output += "DNS not installed. Installing DNS Server..."
        $dns = Install-WindowsFeature -Name DNS -IncludeManagementTools -ErrorAction Stop
        if ($dns.Success) {
            $output += "DNS Server installed successfully."
            $dnsInstalled = $true
        } else {
            throw "Failed to install DNS Server."
        }
    } else {
        $output += "DNS Server already installed."
    }

    if (-not $RADIUSInstalled) {
        $output += "Radius not installed. Installing Radius Server..."
        $radius = Install-WindowsFeature -Name NPAS -IncludeManagementTools -ErrorAction Stop
        if ($radius.Success) {
            $output += "Radius Server installed successfully."

            $RADIUSInstalled = $true
        } else {
            throw "Failed to install Radius Server."
        }
    } else {
        $output += "Radius Server already installed."
    }
    if (-not $addsInstalled) {
        $output += "adds not installed. Installing DNS Server..."
        $adds = Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools -ErrorAction Stop
        if ($adds.Success) {
            Install-ADDSForest -DomainName $domainName -DomainNetbiosName $domainBiosName -InstallDns -SafeModeAdministratorPassword $dsrmPwd -NoRebootOnCompletion -Force -ErrorAction Stop | Out-Null
            $output += "adds Server installed successfully."
            $addsInstalled = $true
        } else {
            throw "Failed to install DNS Server."
        }
    } else {
        $output += "adds Server already installed."
    }

    Set-Service -Name DNS -StartupType Automatic
    Start-Service -Name DNS -ErrorAction SilentlyContinue

    Set-Service -Name IAS -StartupType Automatic
    Start-Service -Name IAS -ErrorAction SilentlyContinue

    return ($output -join "`n")
} -ArgumentList "ZBH.local", "ZBH", $dsrmPwd
Write-Host $result
Remove-PSSession $session
Restart-Computer -ComputerName $serverIP -Credential $cred -Wait -For PowerShell -Timeout 900 -Force