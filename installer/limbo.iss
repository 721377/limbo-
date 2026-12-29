; Makes one setup file from the release build. Before compiling this, run:
;   flutter build windows --release

#define ReleaseDir "..\build\windows\x64\runner\Release"
#define ExeName "limbo.exe"
#define Exe AddBackslash(SourcePath) + ReleaseDir + "\" + ExeName

#if !FileExists(Exe)
  #error No release build found. Run "flutter build windows --release" first.
#endif

; The name and version come from the app, so they are not repeated here.
#define AppName GetStringFileInfo(Exe, "ProductName")
#define AppVersion RemoveFileExt(GetVersionNumbersString(Exe))

; Visual C++ files that the app needs and that not every PC has.
#define RedistDir "C:\Program Files\Microsoft Visual Studio\2022\Community\VC\Redist\MSVC"
#define CrtDir RedistDir + "\" + FindGetFileName(FindFirst(RedistDir + "\14.*", faDirectory)) + "\x64\Microsoft.VC143.CRT"

[Setup]
; Never change the AppId: Windows uses it to recognise an update.
AppId={{CB75CA46-471E-4FC1-A374-76DCDE368A3F}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppName}
DefaultDirName={autopf}\{#AppName}
DisableProgramGroupPage=yes
UninstallDisplayIcon={app}\{#ExeName}
SetupIconFile=..\windows\runner\resources\app_icon.ico
WizardStyle=modern dynamic
; Installs for the current user, without asking for an administrator.
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; Limbo stays in the tray when its window is closed, so an update must end it.
CloseApplications=force
RestartApplications=no
Compression=lzma2
SolidCompression=yes
OutputDir=..\build\installer
OutputBaseFilename={#AppName}-{#AppVersion}-setup

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[Files]
Source: "{#ReleaseDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "{#CrtDir}\msvcp140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#CrtDir}\vcruntime140.dll"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#CrtDir}\vcruntime140_1.dll"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#ExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#ExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#ExeName}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent

; The projects and tasks in %LOCALAPPDATA%\limbo are kept on purpose.
[UninstallRun]
Filename: "{sys}\taskkill.exe"; Parameters: "/F /IM {#ExeName}"; Flags: runhidden; RunOnceId: "EndApp"
