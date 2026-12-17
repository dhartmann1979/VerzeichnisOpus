; NSIS-Installer fuer VerzeichnisOpus – wird unter Linux mit makensis gebaut.
;   makensis -DVERSION=0.1.0 -DSRCDIR=<Release-Ordner> -DOUTFILE=<setup.exe> installer.nsi
Unicode true
SetCompressor /SOLID lzma
RequestExecutionLevel admin
ManifestDPIAware true

!include "MUI2.nsh"
!include "x64.nsh"

!ifndef VERSION
  !define VERSION "0.0.0"
!endif
!define APPNAME "VerzeichnisOpus"
!define EXE "verzeichnis_opus.exe"
!define UNINSTKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPNAME}"

Name "${APPNAME} ${VERSION}"
OutFile "${OUTFILE}"
InstallDir "$PROGRAMFILES64\${APPNAME}"
InstallDirRegKey HKLM "Software\${APPNAME}" "InstallDir"
BrandingText "${APPNAME} ${VERSION}"
VIProductVersion "${VERSION}.0"
VIAddVersionKey /LANG=1031 "ProductName" "${APPNAME}"
VIAddVersionKey /LANG=1031 "FileDescription" "${APPNAME} Installer"
VIAddVersionKey /LANG=1031 "FileVersion" "${VERSION}"
VIAddVersionKey /LANG=1031 "LegalCopyright" "MIT-Lizenz"

!define MUI_ICON "${ICONFILE}"
!define MUI_UNICON "${ICONFILE}"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\${EXE}"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "${LICENSEFILE}"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "German"
!insertmacro MUI_LANGUAGE "English"

Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP "VerzeichnisOpus benoetigt ein 64-Bit-Windows."
    Abort
  ${EndIf}
  !insertmacro MUI_LANGDLL_DISPLAY
FunctionEnd

Section "VerzeichnisOpus (erforderlich)" SecMain
  SectionIn RO
  SetOutPath "$INSTDIR"
  File /r "${SRCDIR}\*.*"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr HKLM "Software\${APPNAME}" "InstallDir" "$INSTDIR"
  WriteRegStr HKLM "${UNINSTKEY}" "DisplayName" "${APPNAME}"
  WriteRegStr HKLM "${UNINSTKEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKLM "${UNINSTKEY}" "Publisher" "VerzeichnisOpus-Projekt"
  WriteRegStr HKLM "${UNINSTKEY}" "DisplayIcon" "$INSTDIR\${EXE}"
  WriteRegStr HKLM "${UNINSTKEY}" "URLInfoAbout" "https://github.com/dhartmann1979/VerzeichnisOpus"
  WriteRegStr HKLM "${UNINSTKEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegDWORD HKLM "${UNINSTKEY}" "NoModify" 1
  WriteRegDWORD HKLM "${UNINSTKEY}" "NoRepair" 1
  CreateDirectory "$SMPROGRAMS\${APPNAME}"
  CreateShortcut "$SMPROGRAMS\${APPNAME}\${APPNAME}.lnk" "$INSTDIR\${EXE}"
  CreateShortcut "$SMPROGRAMS\${APPNAME}\Deinstallieren.lnk" "$INSTDIR\Uninstall.exe"
SectionEnd

Section "Desktop-Verknuepfung" SecDesktop
  CreateShortcut "$DESKTOP\${APPNAME}.lnk" "$INSTDIR\${EXE}"
SectionEnd

Section "Ordner-Kontextmenue: Mit VerzeichnisOpus oeffnen" SecContext
  ; Rechtsklick auf Ordner, Laufwerke und Ordnerhintergrund im Explorer
  WriteRegStr HKLM "Software\Classes\Directory\shell\VerzeichnisOpus" "" "Mit VerzeichnisOpus öffnen"
  WriteRegStr HKLM "Software\Classes\Directory\shell\VerzeichnisOpus" "Icon" "$INSTDIR\${EXE}"
  WriteRegStr HKLM "Software\Classes\Directory\shell\VerzeichnisOpus\command" "" '"$INSTDIR\${EXE}" "%1"'
  WriteRegStr HKLM "Software\Classes\Directory\Background\shell\VerzeichnisOpus" "" "Mit VerzeichnisOpus öffnen"
  WriteRegStr HKLM "Software\Classes\Directory\Background\shell\VerzeichnisOpus" "Icon" "$INSTDIR\${EXE}"
  WriteRegStr HKLM "Software\Classes\Directory\Background\shell\VerzeichnisOpus\command" "" '"$INSTDIR\${EXE}" "%V"'
  WriteRegStr HKLM "Software\Classes\Drive\shell\VerzeichnisOpus" "" "Mit VerzeichnisOpus öffnen"
  WriteRegStr HKLM "Software\Classes\Drive\shell\VerzeichnisOpus" "Icon" "$INSTDIR\${EXE}"
  WriteRegStr HKLM "Software\Classes\Drive\shell\VerzeichnisOpus\command" "" '"$INSTDIR\${EXE}" "%1"'
SectionEnd

Section /o "Als Standard fuer Ordner (statt Explorer)" SecDefault
  ; Doppelklick auf Ordner (z. B. auf dem Desktop) oeffnet VerzeichnisOpus.
  ; Rueckgaengig: Deinstallation oder Abwahl bei erneuter Installation.
  WriteRegStr HKCU "Software\Classes\Directory\shell" "" "VerzeichnisOpus"
  WriteRegStr HKCU "Software\Classes\Directory\shell\VerzeichnisOpus" "" "Mit VerzeichnisOpus öffnen"
  WriteRegStr HKCU "Software\Classes\Directory\shell\VerzeichnisOpus\command" "" '"$INSTDIR\${EXE}" "%1"'
  WriteRegStr HKCU "Software\Classes\Drive\shell" "" "VerzeichnisOpus"
  WriteRegStr HKCU "Software\Classes\Drive\shell\VerzeichnisOpus\command" "" '"$INSTDIR\${EXE}" "%1"'
SectionEnd

Section "Uninstall"
  DeleteRegKey HKLM "Software\Classes\Directory\shell\VerzeichnisOpus"
  DeleteRegKey HKLM "Software\Classes\Directory\Background\shell\VerzeichnisOpus"
  DeleteRegKey HKLM "Software\Classes\Drive\shell\VerzeichnisOpus"
  DeleteRegKey HKCU "Software\Classes\Directory\shell\VerzeichnisOpus"
  DeleteRegKey HKCU "Software\Classes\Drive\shell\VerzeichnisOpus"
  ReadRegStr $0 HKCU "Software\Classes\Directory\shell" ""
  StrCmp $0 "VerzeichnisOpus" 0 +2
    DeleteRegValue HKCU "Software\Classes\Directory\shell" ""
  ReadRegStr $0 HKCU "Software\Classes\Drive\shell" ""
  StrCmp $0 "VerzeichnisOpus" 0 +2
    DeleteRegValue HKCU "Software\Classes\Drive\shell" ""
  Delete "$DESKTOP\${APPNAME}.lnk"
  RMDir /r "$SMPROGRAMS\${APPNAME}"
  RMDir /r "$INSTDIR"
  DeleteRegKey HKLM "${UNINSTKEY}"
  DeleteRegKey HKLM "Software\${APPNAME}"
SectionEnd
