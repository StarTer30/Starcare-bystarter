; Peluncur kecil: menjalankan StarCare.ps1 tanpa jendela hitam
Unicode true
Name "Star Care"
OutFile "Star Care.exe"
Icon "starcare.ico"
SilentInstall silent
RequestExecutionLevel user
VIProductVersion "1.2.0.0"
VIAddVersionKey "ProductName" "Star Care"
VIAddVersionKey "CompanyName" "StarTer"
VIAddVersionKey "FileDescription" "Star Care"
VIAddVersionKey "FileVersion" "1.2.0"
VIAddVersionKey "LegalCopyright" "(c) 2026 StarTer"
Section
  ; Program ini 32-bit; Sysnative membuka PowerShell 64-bit bawaan Windows
  StrCpy $0 "$WINDIR\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
  IfFileExists $0 +2
    StrCpy $0 "$SYSDIR\WindowsPowerShell\v1.0\powershell.exe"
  SetOutPath "$EXEDIR"
  ExecShell "open" "$0" '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "$EXEDIR\StarCare.ps1"' SW_HIDE
SectionEnd
