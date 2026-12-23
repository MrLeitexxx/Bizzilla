; Windows installer, made with Inno Setup 6. Built by tool/release.ps1, which
; passes AppVersion, SourceDir (the built app) and OutputDir.

#ifndef AppName
  #define AppName "Bizzilla"
#endif
; Identifies the app to Windows. Never change it, or updates install twice.
#ifndef AppGuid
  #define AppGuid "0AFC6447-0206-4A7E-AA5B-08E648D1B25B"
#endif

[Setup]
AppId={{{#AppGuid}}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=Leitex
; For the current user only, so no administrator password is needed.
PrivilegesRequired=lowest
DefaultDirName={autopf}\{#AppName}
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
CloseApplications=yes
WizardStyle=modern
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\bizzilla.exe
UninstallDisplayName={#AppName}
VersionInfoVersion={#AppVersion}
OutputDir={#OutputDir}
OutputBaseFilename={#AppName}-{#AppVersion}-windows-setup
Compression=lzma2
SolidCompression=yes

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "it"; MessagesFile: "compiler:Languages\Italian.isl"

[Tasks]
Name: desktopicon; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[InstallDelete]
; Files of an older version that the new one no longer has.
Type: filesandordirs; Name: "{app}\data"
Type: files; Name: "{app}\*.dll"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\bizzilla.exe"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\bizzilla.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\bizzilla.exe"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

; Settings and unsaved work are in %APPDATA%\Leitex\Bizzilla. Uninstalling
; keeps them. Projects are wherever the user saved them.
