$ErrorActionPreference = 'Stop'

Write-Host 'Publicando ejecutable para Windows x64...' -ForegroundColor Cyan
dotnet publish .\ProcessManagerWin\ProcessManagerWin.csproj `
  -c Release `
  -r win-x64 `
  --self-contained true `
  /p:PublishSingleFile=true `
  /p:IncludeNativeLibrariesForSelfExtract=true

Write-Host ''
Write-Host 'Listo. Ejecutable generado en:' -ForegroundColor Green
Write-Host '.\ProcessManagerWin\bin\Release\net8.0-windows\win-x64\publish\ProcessManagerWin.exe'
