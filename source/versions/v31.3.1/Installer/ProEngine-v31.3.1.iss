#define StageDir GetEnv("PROENGINE_STAGE_DIR")
#if StageDir == ""
  #error "Set PROENGINE_STAGE_DIR to the validated staged runtime directory before compiling."
#endif
[Setup]
AppId={{B4A5F8E2-7C3D-4A19-9E2B-1F5D8C6A3E71}
Uninstallable=no
AppName=ProEngine
AppVersion=31.3.1
AppVerName=ProEngine 31.3.1
AppPublisher=ProEngine
DefaultDirName={userdocs}\Codex\ProEngine\versions\v31.3.1
DefaultGroupName=ProEngine
DisableProgramGroupPage=yes
OutputDir=.
OutputBaseFilename=ProEngine-31.3.1-Setup
Compression=lzma2/max
SolidCompression=yes
LZMANumBlockThreads=2
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763
PrivilegesRequired=lowest
WizardStyle=modern
SetupIconFile=..\source\ProEngine\proengine.ico
UninstallDisplayIcon={app}\bin\FinalEngine.exe

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
Source: "{#StageDir}\bin\*"; DestDir: "{app}\bin"; Flags: recursesubdirs createallsubdirs ignoreversion
Source: "{#StageDir}\stdlib\*"; DestDir: "{app}\stdlib"; Flags: recursesubdirs createallsubdirs ignoreversion
Source: "{#StageDir}\python\*"; DestDir: "{app}\python"; Flags: recursesubdirs createallsubdirs ignoreversion
Source: "{#StageDir}\curriculum\*"; DestDir: "{app}\curriculum"; Flags: recursesubdirs createallsubdirs ignoreversion

[Run]
Filename: "{app}\bin\FinalEngine.exe"; Description: "Launch ProEngine"; Flags: nowait postinstall skipifsilent

