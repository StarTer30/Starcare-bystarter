Unicode true
!include "MUI2.nsh"
!define VER "1.3.0"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\StarCare"
Name "Star Care"
OutFile "StarCare-Setup.exe"
SetCompressor /SOLID lzma
; Dipasang untuk pengguna ini saja: tidak butuh administrator dan pembaruan bisa mengganti berkasnya
RequestExecutionLevel user
InstallDir "$LOCALAPPDATA\Programs\StarCare"
InstallDirRegKey HKCU "${KEY}" "InstallLocation"
BrandingText "StarTer"
VIProductVersion "${VER}.0"
VIAddVersionKey /LANG=1057 "ProductName" "Star Care"
VIAddVersionKey /LANG=1057 "CompanyName" "StarTer"
VIAddVersionKey /LANG=1057 "FileDescription" "Pemasang Star Care"
VIAddVersionKey /LANG=1057 "FileVersion" "${VER}"
VIAddVersionKey /LANG=1057 "LegalCopyright" "(c) 2026 StarTer"
!define MUI_ICON "starcare.ico"
!define MUI_UNICON "starcare.ico"
!define MUI_WELCOMEPAGE_TITLE "Pasang Star Care"
!define MUI_WELCOMEPAGE_TEXT "Star Care membantu melihat kondisi laptop, membersihkan sampah, dan menemukan file besar serta duplikat.$\r$\n$\r$\nTidak perlu izin administrator. Klik Lanjut untuk mulai."
!define MUI_FINISHPAGE_RUN "$INSTDIR\Star Care.exe"
!define MUI_FINISHPAGE_RUN_TEXT "Buka Star Care sekarang"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Indonesian"

Section
  SetOutPath "$INSTDIR"
  File "..\app\StarCare.ps1"
  File "..\app\tampilan.html"
  File "..\app\Star Care.bat"
  File "..\app\LISENSI-PIHAK-KETIGA.txt"
  File "Star Care.exe"
  WriteUninstaller "$INSTDIR\Hapus Star Care.exe"
  CreateShortcut "$SMPROGRAMS\Star Care.lnk" "$INSTDIR\Star Care.exe"
  CreateShortcut "$DESKTOP\Star Care.lnk" "$INSTDIR\Star Care.exe"
  WriteRegStr HKCU "${KEY}" "DisplayName" "Star Care"
  WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VER}"
  WriteRegStr HKCU "${KEY}" "Publisher" "StarTer"
  WriteRegStr HKCU "${KEY}" "DisplayIcon" "$INSTDIR\Star Care.exe"
  WriteRegStr HKCU "${KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Hapus Star Care.exe"'
  WriteRegStr HKCU "${KEY}" "QuietUninstallString" '"$INSTDIR\Hapus Star Care.exe" /S'
  WriteRegDWORD HKCU "${KEY}" "EstimatedSize" 5700
  WriteRegDWORD HKCU "${KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${KEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  ; Hanya berkas milik Star Care yang dihapus, bukan seluruh isi folder
  Delete "$INSTDIR\StarCare.ps1"
  Delete "$INSTDIR\tampilan.html"
  Delete "$INSTDIR\Star Care.bat"
  Delete "$INSTDIR\LISENSI-PIHAK-KETIGA.txt"
  Delete "$INSTDIR\Star Care.exe"
  Delete "$INSTDIR\Hapus Star Care.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\Star Care.lnk"
  Delete "$DESKTOP\Star Care.lnk"
  DeleteRegKey HKCU "${KEY}"
SectionEnd
