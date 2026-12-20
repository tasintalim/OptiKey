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

[CustomMessages]
english.SetTurkmen=Use Turkmen for the keyboard and the program (Türkmen dili)
turkmen.SetTurkmen=Klawiatura we programma üçin türkmen dilini ulan
russian.SetTurkmen=Туркменский язык для клавиатуры и программы (Türkmen dili)
turkish.SetTurkmen=Klavye ve program için Türkmence kullan (Türkmen dili)
english.LanguageGroup=Language:
turkmen.LanguageGroup=Dil:
russian.LanguageGroup=Язык:
turkish.LanguageGroup=Dil:

[Tasks]
Name: "setturkmen"; Description: "{cm:SetTurkmen}"; GroupDescription: "{cm:LanguageGroup}"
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

[Code]
// Writes default settings into Optikey<Variant>.exe.config, the same way the official
// installer does: values there apply until the user changes them in the program.
procedure SetConfigSetting(Doc, SettingsNode: Variant; Name, Value: String);
var
  Children, Child, Setting, ValueNode: Variant;
  I: Integer;
begin
  // Remove any existing <setting name="Name">
  Children := SettingsNode.childNodes;
  for I := Children.length - 1 downto 0 do
  begin
    Child := Children.item(I);
    if (Child.nodeType = 1) and (Child.nodeName = 'setting') then
      if Child.getAttribute('name') = Name then
        SettingsNode.removeChild(Child);
  end;
  Setting := Doc.createElement('setting');
  Setting.setAttribute('name', Name);
  Setting.setAttribute('serializeAs', 'String');
  ValueNode := Doc.createElement('value');
  ValueNode.text := Value;
  Setting.appendChild(ValueNode);
  SettingsNode.appendChild(Setting);
end;

procedure ApplyTurkmenDefaults();
var
  Doc, Nodes, SettingsNode: Variant;
  ConfigPath: String;
begin
  ConfigPath := ExpandConstant('{app}\{#ExeName}.config');
  try
    Doc := CreateOleObject('Msxml2.DOMDocument.6.0');
    Doc.async := False;
    Doc.preserveWhiteSpace := True;
    if not Doc.load(ConfigPath) then
    begin
      Log('Could not load ' + ConfigPath);
      Exit;
    end;
    Nodes := Doc.getElementsByTagName('JuliusSweetland.OptiKey.{#Variant}.Properties.Settings');
    if Nodes.length = 0 then
    begin
      Log('Settings section not found in ' + ConfigPath);
      Exit;
    end;
    SettingsNode := Nodes.item(0);
    SetConfigSetting(Doc, SettingsNode, 'KeyboardAndDictionaryLanguage', 'TurkmenTurkmenistan');
    SetConfigSetting(Doc, SettingsNode, 'UiLanguage', 'TurkmenTurkmenistan');
    Doc.save(ConfigPath);
    Log('Turkmen set as default language in ' + ConfigPath);
  except
    Log('Could not set Turkmen defaults: ' + GetExceptionMessage);
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if (CurStep = ssPostInstall) and WizardIsTaskSelected('setturkmen') then
    ApplyTurkmenDefaults();
end;
