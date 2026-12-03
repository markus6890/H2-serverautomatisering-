$session = New-PSSession -ComputerName $serverIP -Credential $cred -ErrorAction Stop
$result = Invoke-Command -Session $session -ScriptBlock {

    
}