$base = "DC=lab,DC=internal"
"LabUsers","LabComputers","LabGroups" | ForEach-Object { New-ADOrganizationalUnit -Name $_ -Path $base }
"IT","Finance" | ForEach-Object { New-ADGroup -Name $_ -GroupScope Global -Path "OU=LabGroups,$base" }

$pw = Read-Host "Password for test users" -AsSecureString
Import-Csv .\users.csv | ForEach-Object {
  New-ADUser -Name $_.Name -SamAccountName $_.Sam -UserPrincipalName "$($_.Sam)@lab.internal" `
    -Path "OU=LabUsers,$base" -AccountPassword $pw -Enabled $true
  Add-ADGroupMember -Identity $_.Group -Members $_.Sam
}
