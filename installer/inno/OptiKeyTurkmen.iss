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
english.SetVoice=Turkmen voice for speaking aloud (offline, about 230 MB; non-commercial licence)
turkmen.SetVoice=Sesli okamak üçin türkmen sesi (internetsiz, takmynan 230 MB; diňe täjirçilik däl ulanmak üçin)
russian.SetVoice=Туркменский голос для озвучки (без интернета, около 230 МБ; только некоммерческое использование)
turkish.SetVoice=Sesli okuma için Türkmence ses (çevrimdışı, yaklaşık 230 MB; yalnızca ticari olmayan kullanım)
english.LanguageGroup=Language:
turkmen.LanguageGroup=Dil:
russian.LanguageGroup=Язык:
turkish.LanguageGroup=Dil:

[Tasks]
Name: "setturkmen"; Description: "{cm:SetTurkmen}"; GroupDescription: "{cm:LanguageGroup}"
Name: "turkmenvoice"; Description: "{cm:SetVoice}"; GroupDescription: "{cm:LanguageGroup}"
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
; Everything from the build output, as the official installer does. Do not exclude *.xml:
; OptiKey needs Resources\EyeGestures\*.xml and Resources\Keyboards\*.xml at startup.
Source: "{#SourceDir}\*"; DestDir: "{app}"; Excludes: "*.pdb,*.vshost.*"; Flags: ignoreversion recursesubdirs createallsubdirs

; Offline Turkmen voice (Meta MMS-TTS, CC BY-NC 4.0) with a MaryTTS-compatible local server
Source: "..\..\voice_build\TurkmenVoice\*"; DestDir: "{app}\TurkmenVoice"; Tasks: turkmenvoice; Flags: ignoreversion recursesubdirs createallsubdirs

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
// Writes default settings into Optikey<Variant>.exe.config: values there apply until the
// user changes them in the program. The file is plain text that Setup has just copied, so
// the lines are inserted as text right after the settings section's opening tag. (An earlier
// build used the MSXML DOM here, and .NET then refused the file with "Unrecognized element
// 'setting'", so OptiKey closed right after its splash screen.)
const
  BeginMark = '<!-- Turkmen setup: begin -->';
  EndMark = '<!-- Turkmen setup: end -->';

function XmlEscape(S: String): String;
begin
  Result := S;
  StringChangeEx(Result, '&', '&amp;', True);
  StringChangeEx(Result, '<', '&lt;', True);
  StringChangeEx(Result, '>', '&gt;', True);
end;

procedure AddSetting(var Lines: TArrayOfString; Name, Value: String);
var
  N: Integer;
begin
  N := GetArrayLength(Lines);
  SetArrayLength(Lines, N + 3);
  Lines[N] := '        <setting name="' + Name + '" serializeAs="String">';
  Lines[N + 1] := '          <value>' + XmlEscape(Value) + '</value>';
  Lines[N + 2] := '        </setting>';
end;

procedure ApplySettings(Language, Voice: Boolean);
var
  ConfigPath, OpenTag: String;
  OldLines, NewLines, Added: TArrayOfString;
  I, J, N: Integer;
  Skipping, Inserted: Boolean;
begin
  ConfigPath := ExpandConstant('{app}\{#ExeName}.config');
  OpenTag := '<JuliusSweetland.OptiKey.{#Variant}.Properties.Settings>';
  if not LoadStringsFromFile(ConfigPath, OldLines) then
  begin
    Log('Could not read ' + ConfigPath);
    Exit;
  end;

  // Do not carry a byte order mark into the text, Save adds its own
  if (GetArrayLength(OldLines) > 0) and (Length(OldLines[0]) > 0) and (OldLines[0][1] = #$FEFF) then
    Delete(OldLines[0], 1, 1);

  SetArrayLength(Added, 0);
  if Language then
  begin
    AddSetting(Added, 'KeyboardAndDictionaryLanguage', 'TurkmenTurkmenistan');
    AddSetting(Added, 'UiLanguage', 'TurkmenTurkmenistan');
  end;
  if Voice then
  begin
    // OptiKey starts ...\bin\marytts-server.bat and talks to it like a MaryTTS server
    AddSetting(Added, 'MaryTTSEnabled', 'True');
    AddSetting(Added, 'MaryTTSLocation', ExpandConstant('{app}\TurkmenVoice\bin\marytts-server.bat'));
    AddSetting(Added, 'MaryTTSVoice', 'mms-tuk tk_TM female vits');
  end;

  SetArrayLength(NewLines, 0);
  Skipping := False;
  Inserted := False;
  for I := 0 to GetArrayLength(OldLines) - 1 do
  begin
    // Drop anything an earlier run of this Setup inserted
    if Pos(BeginMark, OldLines[I]) > 0 then Skipping := True;
    if Skipping then
    begin
      if Pos(EndMark, OldLines[I]) > 0 then Skipping := False;
      Continue;
    end;
    N := GetArrayLength(NewLines);
    SetArrayLength(NewLines, N + 1);
    NewLines[N] := OldLines[I];
    if (not Inserted) and (Pos(OpenTag, OldLines[I]) > 0) then
    begin
      N := GetArrayLength(NewLines);
      SetArrayLength(NewLines, N + GetArrayLength(Added) + 2);
      NewLines[N] := '        ' + BeginMark;
      for J := 0 to GetArrayLength(Added) - 1 do
        NewLines[N + 1 + J] := Added[J];
      NewLines[N + 1 + GetArrayLength(Added)] := '        ' + EndMark;
      Inserted := True;
    end;
  end;

  if not Inserted then
  begin
    Log('Settings section not found in ' + ConfigPath);
    Exit;
  end;
  if SaveStringsToUTF8File(ConfigPath, NewLines, False) then
    Log('Settings written to ' + ConfigPath)
  else
    Log('Could not write ' + ConfigPath);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if (CurStep = ssPostInstall) and (WizardIsTaskSelected('setturkmen') or WizardIsTaskSelected('turkmenvoice')) then
    ApplySettings(WizardIsTaskSelected('setturkmen'), WizardIsTaskSelected('turkmenvoice'));
end;
