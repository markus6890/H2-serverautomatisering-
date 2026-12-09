$cred = Get-Credential
$serverIP = Read-Host("Enter the server IP address")

$session = New-PSSession -ComputerName $serverIP -Credential $cred -ErrorAction Stop
$result = Invoke-Command -Session $session -ScriptBlock {
    netsh ras add registeredserver
    $choice = 0
    function addRADIUSDevice {
        $sharedSecret = Read-Host "Enter the RADIUS shared secret" -AsSecureString
        $ipAddress = Read-Host "Enter device for RADIUS usage"
        $deviceName = Read-Host "Enter device name"

        New-NpsRadiusClient `
    -Address $ipAddress `
    -Name $deviceName `
    -SharedSecret ([System.Net.NetworkCredential]::new('', $sharedSecret).Password) `
    -AuthAttributeRequired $false

        Remove-Variable sharedSecret
    }

    function createCert {
        $fqdn = "$env:COMPUTERNAME." + (Get-CimInstance Win32_ComputerSystem).Domain
        $existing = Get-ChildItem Cert:\LocalMachine\My | Where-Object {
            $_.Subject -eq "CN=$fqdn" -and $_.NotAfter -gt (Get-Date)
        }
        if ($existing) {
            "Certificate for $fqdn already exists."
        } else {
            New-SelfSignedCertificate -DnsName $fqdn -CertStoreLocation Cert:\LocalMachine\My -NotAfter (Get-Date).AddYears(2) -TextExtension "2.5.29.37={text}1.3.6.1.5.5.7.3.1" | Out-Null
            "Created certificate for $fqdn."
        }
    }

    do {
        addRADIUSDevice

        $choicestring = Read-Host "configure more devices? yes/no"
        if($choicestring -eq "no") {
            $choice = 1
        }
    } while($choice -eq 0)
    Restart-Service -Name IAS
    createCert
}
Write-Host $result
Remove-PSSession $session



