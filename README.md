# Administrador de procesos de desarrollo para Windows (EXE)

Sí: **ahora lo puedes usar como ejecutable (`.exe`)** para no recordar comandos.

## Qué incluye

- Proyecto .NET (`ProcessManagerWin`) que lista procesos de desarrollo y permite terminarlos por índice.
- Opción `all` para cerrar todos los listados.
- Opción `r` para refrescar y `q` para salir.
- Modo `--all` para mostrar todos los procesos detectados por el sistema.

## Requisitos

- Windows 10/11
- .NET SDK 8.0 (solo para compilar)

## Compilar a `.exe`

En PowerShell, desde la raíz del repo:

```powershell
.\build-exe.ps1
```

Salida esperada:

```text
.\ProcessManagerWin\bin\Release\net8.0-windows\win-x64\publish\ProcessManagerWin.exe
```

## Ejecutar

```powershell
.\ProcessManagerWin\bin\Release\net8.0-windows\win-x64\publish\ProcessManagerWin.exe
```

Para mostrar todos los procesos:

```powershell
.\ProcessManagerWin\bin\Release\net8.0-windows\win-x64\publish\ProcessManagerWin.exe --all
```

## Nota de permisos

Si un proceso no se deja cerrar, abre la terminal como **Administrador** y vuelve a intentarlo.
