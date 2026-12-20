; Inno Setup script for OptiKey builds with Turkmen language support.
; Build:  ISCC.exe /DVariant=Chat installer\inno\OptiKeyTurkmen.iss
; Variant is one of: Chat, Pro, Mouse, Symbol. Binaries are taken from the Release x64 output.

#ifndef Variant
  #define Variant "Chat"
#endif
#ifndef AppVersion
  #define AppVersion "4.2.2-tk"
#endif

#define AppName "OptiKey " + Variant
#define ExeName "Optikey" + Variant + ".exe"
#define SourceDir "..\..\src\JuliusSweetland.OptiKey." + Variant + "\bin\x64\Release"

[Setup]
AppId=OptiKeyTurkmen{#Variant}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion} (Türkmen)
AppPublisher=OptiKey community build
AppPublisherURL=https://www.optikey.org
DefaultDirName={autopf}\OptiKey\{#AppName}
DefaultGroupName=OptiKey
OutputDir=..\SetupFiles
OutputBaseFilename=OptiKey{#Variant}-Turkmen-Setup
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
WizardStyle=modern
LicenseFile=..\..\LICENSE.txt
UninstallDisplayIcon={app}\{#ExeName}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "turkmen"; MessagesFile: "compiler:Default.isl,Turkmen.isl"
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "turkish"; MessagesFile: "compiler:Languages\Turkish.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
; Everything from the build output, as the official installer does. Do not exclude *.xml:
; OptiKey needs Resources\EyeGestures\*.xml and Resources\Keyboards\*.xml at startup.
Source: "{#SourceDir}\*"; DestDir: "{app}"; Excludes: "*.pdb,*.vshost.*"; Flags: ignoreversion recursesubdirs createallsubdirs

[InstallDelete]
; An earlier test build shipped without the XML resources, so OptiKey created an empty
; EyeGestures folder in AppData and then crashed on every start. Remove it if it is empty,
; so OptiKey copies the bundled files again on the next start.
Type: dirifempty; Name: "{userappdata}\OptiKey\OptiKey\EyeGestures"

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#ExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#ExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#ExeName}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
