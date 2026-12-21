; Windows installer and uninstaller for WinTidy (Inno Setup 6.3 or later).
; Build: installer\Build-Installer.ps1 (reads the version from WinTidy.ps1, output in dist\).
; Installs for all users to %ProgramFiles%\WinTidy: only administrators can change the scripts there, which matters
; because WinTidy runs with administrator rights. The portable ZIP stays available.
; Data stays outside the program folder: %ProgramData%\WinTidy (checks, reports, undo backups), %LOCALAPPDATA%\WinTidy
; (without administrator rights) and %APPDATA%\WinTidy (settings of the app).

#ifndef AppVersion
  #error AppVersion is missing - use installer\Build-Installer.ps1
#endif
#define PowerShell "{sys}\WindowsPowerShell\v1.0\powershell.exe"

[Setup]
; Never change the AppId: updates and the engine (Get-WtInstallKey in WinTidy.ps1) find the installation by it
AppId={{301CFCAA-CFB7-4A84-8BBC-5C0FB569614F}
AppName=WinTidy
AppVersion={#AppVersion}
AppVerName=WinTidy {#AppVersion}
AppPublisher=nicoflbr
AppPublisherURL=https://github.com/nicoflbr/WinTidy
AppSupportURL=https://github.com/nicoflbr/WinTidy/issues
AppUpdatesURL=https://github.com/nicoflbr/WinTidy/releases
VersionInfoVersion={#AppVersion}
DefaultDirName={autopf}\WinTidy
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.19041
OutputDir=..\dist
OutputBaseFilename=WinTidy-Setup-v{#AppVersion}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
SetupIconFile=wintidy.ico
WizardSmallImageFile=wizard-small.bmp,wizard-small-2x.bmp
UninstallDisplayIcon={app}\wintidy.ico
UninstallDisplayName=WinTidy
; Mutex of the running app: setup and uninstaller ask to close WinTidy first
AppMutex=Global\WinTidyApp
CloseApplications=no

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "de"; MessagesFile: "compiler:Languages\German.isl"

[CustomMessages]
en.AppComment=Check and tidy up this PC
de.AppComment=Diesen PC prüfen und aufräumen
en.CommandLine=WinTidy (command line)
de.CommandLine=WinTidy (Kommandozeile)
en.LaunchNow=Start WinTidy now
de.LaunchNow=WinTidy jetzt starten
en.WrongFolder=The program folder must be called "WinTidy" (current choice: %1).
de.WrongFolder=Der Programmordner muss "WinTidy" heißen (aktuelle Auswahl: %1).
en.NewerInstalled=A newer version of WinTidy is already installed (%1). Replace it with version %2?
de.NewerInstalled=Eine neuere Version von WinTidy ist bereits installiert (%1). Durch Version %2 ersetzen?
en.AskData=Also delete the stored WinTidy data (checks, reports, exclusions, settings and the backups for undoing optimizations)?%n%nOptimizations stay in effect after uninstalling. Without the backups WinTidy can no longer undo them.%n%nChoose No to keep the data, for example for a later reinstallation.
de.AskData=Auch die gespeicherten WinTidy-Daten löschen (Prüfungen, Berichte, Ausschlüsse, Einstellungen und die Sicherungen zum Rückgängigmachen)?%n%nOptimierungen bleiben nach der Deinstallation wirksam. Ohne die Sicherungen kann WinTidy sie nicht mehr rückgängig machen.%n%nMit Nein bleiben die Daten erhalten, zum Beispiel für eine spätere Neuinstallation.

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

; Same files as in the release ZIP (release.yml), plus the icon. The icon must not be added to the ZIP: the updater of
; older versions only accepts text files. tests\Test-Installer.ps1 compares both lists.
[Files]
Source: "..\WinTidy.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\WinTidy-App.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\WinTidy.cmd"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\WinTidy App.cmd"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\WinTidy.config.json"; DestDir: "{app}"; Flags: onlyifdoesntexist uninsneveruninstall
Source: "..\WinTidy.config.example.json"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\USAGE.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\CHANGELOG.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\THIRD-PARTY-NOTICES.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\lang\de.psd1"; DestDir: "{app}\lang"; Flags: ignoreversion
Source: "wintidy.ico"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\WinTidy"; Filename: "{#PowerShell}"; Parameters: "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\WinTidy-App.ps1"""; WorkingDir: "{app}"; IconFilename: "{app}\wintidy.ico"; Comment: "{cm:AppComment}"; Flags: runminimized
Name: "{autoprograms}\{cm:CommandLine}"; Filename: "{app}\WinTidy.cmd"; WorkingDir: "{app}"; IconFilename: "{app}\wintidy.ico"
Name: "{autodesktop}\WinTidy"; Filename: "{#PowerShell}"; Parameters: "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\WinTidy-App.ps1"""; WorkingDir: "{app}"; IconFilename: "{app}\wintidy.ico"; Comment: "{cm:AppComment}"; Flags: runminimized; Tasks: desktopicon

[Run]
Filename: "{#PowerShell}"; Parameters: "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""{app}\WinTidy-App.ps1"""; WorkingDir: "{app}"; Description: "{cm:LaunchNow}"; Flags: postinstall nowait skipifsilent runminimized

[Code]
const
  SetupVersion = '{#AppVersion}';
  ShippedConfigHash = '{#GetSHA256OfFile(SourcePath + "..\WinTidy.config.json")}';
  UninstallKey = 'Software\Microsoft\Windows\CurrentVersion\Uninstall\{301CFCAA-CFB7-4A84-8BBC-5C0FB569614F}_is1';

var
  DeleteData: Boolean;

{ Never replaces a newer version without asking; an unattended setup stops instead. }
function InitializeSetup(): Boolean;
var
  Installed: String;
  OldVersion, NewVersion: Int64;
begin
  Result := True;
  if RegQueryStringValue(HKA, UninstallKey, 'DisplayVersion', Installed)
    and StrToVersion(Installed, OldVersion) and StrToVersion(SetupVersion, NewVersion)
    and (ComparePackedVersion(OldVersion, NewVersion) > 0) then
  begin
    Log('Newer version installed: ' + Installed);
    Result := (not WizardSilent) and
      (MsgBox(FmtMessage(CustomMessage('NewerInstalled'), [Installed, SetupVersion]), mbConfirmation, MB_YESNO or MB_DEFBUTTON2) = IDYES);
  end;
end;

{ The uninstaller also removes files that the updater added later. A folder of its own (/DIR) makes sure that these are ours. }
function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
  Result := '';
  if CompareText(ExtractFileName(RemoveBackslashUnlessRoot(ExpandConstant('{app}'))), 'WinTidy') <> 0 then
    Result := FmtMessage(CustomMessage('WrongFolder'), [ExpandConstant('{app}')]);
end;

function HasParam(Name: String): Boolean;
var
  I: Integer;
begin
  Result := False;
  for I := 1 to ParamCount do
    if CompareText(ParamStr(I), Name) = 0 then
      Result := True;
end;

{ Desktop shortcut that the app itself created (Settings > Create desktop shortcut): only if it starts this installation. }
procedure RemoveAppShortcut();
var
  Shell, Link: Variant;
  Path, Arguments: String;
begin
  Path := ExpandConstant('{userdesktop}\WinTidy.lnk');
  if not FileExists(Path) then
    exit;
  try
    Shell := CreateOleObject('WScript.Shell');
    Link := Shell.CreateShortcut(Path);
    Arguments := Link.Arguments;
    if Pos(Lowercase(ExpandConstant('{app}\')), Lowercase(Arguments)) > 0 then
      DeleteFile(Path);
  except
    Log('Desktop shortcut not checked: ' + GetExceptionMessage);
  end;
end;

{ WinTidy.config.local.json, and WinTidy.config.json if it was edited (the app opens it for editing in expert mode). }
function IsOwnConfig(Path: String): Boolean;
begin
  Result := CompareText(ExtractFileName(Path), 'WinTidy.config.local.json') = 0;
  if CompareText(ExtractFileName(Path), 'WinTidy.config.json') = 0 then
    try
      Result := CompareText(GetSHA256OfFile(Path), ShippedConfigHash) <> 0;
    except
      Result := True;
    end;
end;

{ Files the updater may have added after the installation (the shipped types of Test-WtUpdatePath in WinTidy.ps1). Anything else stays. }
procedure RemoveProgramFiles();
var
  App, Ext: String;
  Find: TFindRec;
begin
  App := ExpandConstant('{app}');
  if FindFirst(App + '\*', Find) then
  begin
    try
      repeat
        if Find.Attributes and FILE_ATTRIBUTE_DIRECTORY = 0 then
        begin
          Ext := Lowercase(ExtractFileExt(Find.Name));
          if IsOwnConfig(App + '\' + Find.Name) then
          begin
            { personal settings: part of the data }
            if DeleteData then
              DeleteFile(App + '\' + Find.Name);
          end
          else if (Ext = '.ps1') or (Ext = '.psd1') or (Ext = '.cmd') or (Ext = '.json') or (Ext = '.md')
            or (Ext = '.wtnew') or (Ext = '.wtold') or (CompareText(Find.Name, 'LICENSE') = 0) then
            DeleteFile(App + '\' + Find.Name);
        end;
      until not FindNext(Find);
    finally
      FindClose(Find);
    end;
  end;
  DelTree(App + '\lang', True, True, True);
  RemoveDir(App);
end;

{ DelTree does not follow junctions and symbolic links. }
procedure RemoveData();
begin
  DelTree(ExpandConstant('{commonappdata}\WinTidy'), True, True, True);
  DelTree(ExpandConstant('{localappdata}\WinTidy'), True, True, True);
  DelTree(ExpandConstant('{userappdata}\WinTidy'), True, True, True);
  DeleteFile(ExpandConstant('{%TEMP}\WinTidy-App-Fehler.log'));
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usUninstall then
  begin
    { Unattended: the data stays unless /DELETEDATA is given }
    if UninstallSilent then
      DeleteData := HasParam('/DELETEDATA')
    else
      DeleteData := MsgBox(CustomMessage('AskData'), mbConfirmation, MB_YESNO or MB_DEFBUTTON2) = IDYES;
    RemoveAppShortcut();
  end
  else if CurUninstallStep = usPostUninstall then
  begin
    RemoveProgramFiles();
    if DeleteData then
      RemoveData();
  end;
end;
