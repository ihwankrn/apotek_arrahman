; ============================================================
; Apotek Arrahmanfarma Desktop — Inno Setup Installer Script
; Prerequisites:
;   1. Build release Windows app first:
;        cd apps\desktop
;        flutter build windows --release --dart-define=API_BASE_URL=https://api.apotek-anda.com/api/v1
;   2. Install Inno Setup 6 (https://jrsoftware.org/isdl.php)
;   3. Compile this script in Inno Setup Compiler or run:
;        iscc apps\desktop\windows\installer\apotek_installer.iss
; ============================================================

#define MyAppName "Apotek Arrahmanfarma"
#define MyAppVersion "1.0.0"
#define MyAppPublisher "Apotek Arrahmanfarma"
#define MyAppExeName "apotek_desktop.exe"
#define ReleaseDir "..\..\build\windows\x64\runner\Release"

[Setup]
AppId={{8D4F6F42-59C3-4E2A-9D1C-5E7B8C90A101}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
OutputDir=..\..\build\installer
OutputBaseFilename=Setup-Apotek-Arrahmanfarma-v{#MyAppVersion}
Compression=lzma
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: checkedonce

[Files]
Source: "{#ReleaseDir}\{#MyAppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent
