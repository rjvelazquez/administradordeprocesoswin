param(
    [switch]$IncludeAllDevProcesses
)

$ErrorActionPreference = 'Stop'

function Get-DevProcesses {
    param(
        [switch]$IncludeAll
    )

    $targetNames = @(
        'node',
        'npm',
        'pnpm',
        'yarn',
        'bun',
        'vite',
        'webpack',
        'ts-node',
        'deno',
        'python',
        'java',
        'dotnet'
    )

    $all = Get-CimInstance Win32_Process |
        Select-Object ProcessId, Name, CommandLine

    if ($IncludeAll) {
        return $all |
            Sort-Object Name, ProcessId
    }

    return $all |
        Where-Object {
            $name = $_.Name.ToLowerInvariant()
            $cmd = ($_.CommandLine ?? '').ToLowerInvariant()

            $matchesName = $targetNames | ForEach-Object { $name -like "$($_)*" }
            $isDevCommand = $cmd -match 'next|vite|webpack|nodemon|ts-node|react-scripts|ng serve|astro|turbo|storybook|serve|dev|start'

            ($matchesName -contains $true) -or $isDevCommand
        } |
        Sort-Object Name, ProcessId
}

function Show-ProcessTable {
    param(
        [Parameter(Mandatory = $true)]
        [array]$Processes
    )

    Write-Host ''
    Write-Host '=== Procesos de desarrollo detectados ===' -ForegroundColor Cyan
    Write-Host ''

    if (-not $Processes -or $Processes.Count -eq 0) {
        Write-Host 'No se encontraron procesos de desarrollo activos.' -ForegroundColor Yellow
        return
    }

    $index = 1
    $rows = foreach ($p in $Processes) {
        [PSCustomObject]@{
            '# '      = $index
            PID       = $p.ProcessId
            Nombre    = $p.Name
            Comando   = if ([string]::IsNullOrWhiteSpace($p.CommandLine)) { '(sin comando visible)' } else { $p.CommandLine }
        }
        $index++
    }

    $rows | Format-Table -AutoSize
}

function Stop-SelectedProcesses {
    param(
        [Parameter(Mandatory = $true)]
        [array]$Processes
    )

    if (-not $Processes -or $Processes.Count -eq 0) {
        return
    }

    while ($true) {
        Write-Host ''
        Write-Host 'Opciones:' -ForegroundColor Green
        Write-Host '  [números] Terminar uno o varios procesos (ejemplo: 1,3,5)'
        Write-Host '  [all]     Terminar todos los procesos listados'
        Write-Host '  [r]       Refrescar lista'
        Write-Host '  [q]       Salir'

        $inputValue = Read-Host 'Selecciona una opción'

        switch ($inputValue.ToLowerInvariant()) {
            'q' { return 'quit' }
            'r' { return 'refresh' }
            'all' {
                foreach ($proc in $Processes) {
                    try {
                        Stop-Process -Id $proc.ProcessId -Force -ErrorAction Stop
                        Write-Host "✅ Proceso detenido: $($proc.Name) (PID $($proc.ProcessId))" -ForegroundColor Green
                    }
                    catch {
                        Write-Host "❌ No se pudo detener PID $($proc.ProcessId): $($_.Exception.Message)" -ForegroundColor Red
                    }
                }
                return 'refresh'
            }
            default {
                $parts = $inputValue -split ',' |
                    ForEach-Object { $_.Trim() } |
                    Where-Object { $_ -match '^\d+$' } |
                    ForEach-Object { [int]$_ }

                if (-not $parts -or $parts.Count -eq 0) {
                    Write-Host 'Entrada no válida. Usa números separados por coma, all, r o q.' -ForegroundColor Yellow
                    continue
                }

                foreach ($i in $parts | Select-Object -Unique) {
                    if ($i -lt 1 -or $i -gt $Processes.Count) {
                        Write-Host "Índice fuera de rango: $i" -ForegroundColor Yellow
                        continue
                    }

                    $proc = $Processes[$i - 1]
                    try {
                        Stop-Process -Id $proc.ProcessId -Force -ErrorAction Stop
                        Write-Host "✅ Proceso detenido: $($proc.Name) (PID $($proc.ProcessId))" -ForegroundColor Green
                    }
                    catch {
                        Write-Host "❌ No se pudo detener PID $($proc.ProcessId): $($_.Exception.Message)" -ForegroundColor Red
                    }
                }
                return 'refresh'
            }
        }
    }
}

Write-Host 'Administrador de procesos de desarrollo (Windows)' -ForegroundColor Magenta
Write-Host 'Tip: ejecuta como administrador si algún proceso no se puede cerrar.' -ForegroundColor DarkGray

while ($true) {
    $processes = Get-DevProcesses -IncludeAll:$IncludeAllDevProcesses
    Show-ProcessTable -Processes $processes

    $result = Stop-SelectedProcesses -Processes $processes

    if ($result -eq 'quit') {
        break
    }
}

Write-Host ''
Write-Host 'Hasta luego 👋' -ForegroundColor Cyan
