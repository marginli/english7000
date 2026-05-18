[Setup]
AppName=English 7000
AppVersion=1.0.0
AppPublisher=English 7000
AppPublisherURL=https://github.com
AppSupportURL=https://github.com
AppUpdatesURL=https://github.com
DefaultDirName={autopf}\English7000
DefaultGroupName=English 7000
AllowNoIcons=yes
OutputDir=..\installer_output
OutputBaseFilename=English7000_Setup
SetupIconFile=
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
PrivilegesRequiredOverridesAllowed=dialog

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\English 7000"; Filename: "{app}\english7000.exe"
Name: "{group}\{cm:UninstallProgram,English 7000}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\English 7000"; Filename: "{app}\english7000.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\english7000.exe"; Description: "{cm:LaunchProgram,English 7000}"; Flags: nowait postinstall skipifsilent
