; Glow-Setup.exe: installs Glow for the current user (no admin needed).
; Build: iscc /DAppVersion=1.0.0 /DSourceDir=<folder with Glow.exe, Glow.ps1, Glow.ico> Glow.iss

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#ifndef SourceDir
  #define SourceDir ".."
#endif

[Setup]
AppId={{6F1C2B7E-3D4A-4E8B-9A51-0C7D2E9F4B13}
AppName=Glow
AppVersion={#AppVersion}
AppVerName=Glow {#AppVersion}
AppPublisher=Glow
AppComments=Make Windows look better
DefaultDirName={autopf}\Glow
DefaultGroupName=Glow
DisableProgramGroupPage=yes
DisableDirPage=yes
DisableReadyPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputBaseFilename=Glow-Setup
OutputDir=Output
SetupIconFile={#SourceDir}\Glow.ico
UninstallDisplayIcon={app}\Glow.exe
UninstallDisplayName=Glow
WizardStyle=modern
Compression=lzma2
SolidCompression=yes
CloseApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "Put Glow on the desktop"; Flags: unchecked

[Files]
Source: "{#SourceDir}\Glow.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\Glow.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\Glow.ico"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Glow"; Filename: "{app}\Glow.exe"; WorkingDir: "{app}"; Comment: "Make Windows look better"; AppUserModelID: "Glow.App"
Name: "{autodesktop}\Glow"; Filename: "{app}\Glow.exe"; WorkingDir: "{app}"; Comment: "Make Windows look better"; AppUserModelID: "Glow.App"; Tasks: desktopicon

[Run]
Filename: "{app}\Glow.exe"; Description: "Open Glow now"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; Left behind by automatic updates.
Type: files; Name: "{app}\Glow.ps1.bak"
Type: files; Name: "{app}\Glow.ps1.new"

[Code]
var
  UndoChanges: Boolean;

function InitializeUninstall(): Boolean;
begin
  UndoChanges := SuppressibleMsgBox(
    'Put Windows back the way it was before Glow changed it?' + #13#10 + #13#10 +
    'Yes: undo every change Glow made.' + #13#10 +
    'No: keep your current look and settings.',
    mbConfirmation, MB_YESNO or MB_DEFBUTTON2, IDNO) = IDYES;
  Result := True;
end;

procedure RunGlow(Arguments: String);
var
  Code: Integer;
begin
  Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'),
    '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + ExpandConstant('{app}\Glow.ps1') + '" ' + Arguments,
    ExpandConstant('{app}'), SW_HIDE, ewWaitUntilTerminated, Code);
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usUninstall then
  begin
    if UndoChanges then RunGlow('-Undo');
    RunGlow('-Cleanup');
  end;
end;
