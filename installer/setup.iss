[Setup]
AppName=Win10 Liquid Glass 64
AppVersion=0.2.0
DefaultDirName={autopf}\Win10LiquidGlass64
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir=..\dist
OutputBaseFilename=Win10LiquidGlass64-Setup
Compression=lzma2
SolidCompression=yes
DisableProgramGroupPage=yes

[Files]
Source: "..\publish\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\src\scripts\apply-profile.ps1"; DestDir: "{app}\scripts"; Flags: ignoreversion
Source: "..\src\scripts\restore-stock.ps1"; DestDir: "{app}\scripts"; Flags: ignoreversion
Source: "..\presets\*.json"; DestDir: "{app}\presets"; Flags: ignoreversion

[Icons]
Name: "{autodesktop}\Win10 Liquid Glass 64"; Filename: "{app}\Win10LiquidGlass.exe"
Name: "{autoprograms}\Win10 Liquid Glass 64"; Filename: "{app}\Win10LiquidGlass.exe"

[Run]
Filename: "{app}\Win10LiquidGlass.exe"; Description: "Launch Win10 Liquid Glass 64"; Flags: nowait postinstall skipifsilent