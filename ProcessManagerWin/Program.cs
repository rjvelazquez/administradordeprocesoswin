using System.Diagnostics;
using System.Management;

var includeAll = args.Any(a => a.Equals("--all", StringComparison.OrdinalIgnoreCase));

Console.OutputEncoding = System.Text.Encoding.UTF8;
Console.WriteLine("Administrador de procesos de desarrollo (EXE para Windows)");
Console.WriteLine("Tip: ejecuta la terminal como administrador si algún proceso no se puede cerrar.");

while (true)
{
    var processes = GetProcesses(includeAll);
    ShowTable(processes);

    if (processes.Count == 0)
    {
        Console.WriteLine("No hay procesos para gestionar. Pulsa Q para salir o R para refrescar.");
    }

    Console.WriteLine();
    Console.WriteLine("Opciones: [números] cerrar (1,3) | [all] cerrar todos | [r] refrescar | [q] salir");
    Console.Write("Selecciona una opción: ");

    var input = Console.ReadLine()?.Trim() ?? string.Empty;
    if (input.Equals("q", StringComparison.OrdinalIgnoreCase))
    {
        break;
    }

    if (input.Equals("r", StringComparison.OrdinalIgnoreCase))
    {
        continue;
    }

    if (input.Equals("all", StringComparison.OrdinalIgnoreCase))
    {
        foreach (var process in processes)
        {
            StopProcess(process);
        }
        continue;
    }

    var indexes = input.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries)
        .Select(token => int.TryParse(token, out var index) ? index : -1)
        .Where(index => index > 0)
        .Distinct()
        .ToList();

    if (indexes.Count == 0)
    {
        Console.WriteLine("Entrada no válida.");
        continue;
    }

    foreach (var index in indexes)
    {
        if (index > processes.Count)
        {
            Console.WriteLine($"Índice fuera de rango: {index}");
            continue;
        }

        StopProcess(processes[index - 1]);
    }
}

Console.WriteLine("Hasta luego 👋");

return;

static List<DevProcess> GetProcesses(bool includeAll)
{
    var trackedNames = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
    {
        "node", "npm", "pnpm", "yarn", "bun", "vite", "webpack", "ts-node", "deno", "python", "java", "dotnet"
    };

    var commandLineByPid = GetCommandLines();

    var all = Process.GetProcesses()
        .Select(process =>
        {
            commandLineByPid.TryGetValue(process.Id, out var commandLine);
            return new DevProcess(process.Id, process.ProcessName, commandLine ?? string.Empty);
        })
        .OrderBy(p => p.Name)
        .ThenBy(p => p.Pid)
        .ToList();

    if (includeAll)
    {
        return all;
    }

    return all.Where(process =>
    {
        var byName = trackedNames.Any(name => process.Name.StartsWith(name, StringComparison.OrdinalIgnoreCase));
        var cmd = process.CommandLine.ToLowerInvariant();
        var byCommand = cmd.Contains("next") || cmd.Contains("vite") || cmd.Contains("webpack") || cmd.Contains("nodemon") ||
                        cmd.Contains("ts-node") || cmd.Contains("react-scripts") || cmd.Contains("ng serve") || cmd.Contains("astro") ||
                        cmd.Contains("turbo") || cmd.Contains("storybook") || cmd.Contains(" dev") || cmd.Contains(" start");

        return byName || byCommand;
    }).ToList();
}

static Dictionary<int, string> GetCommandLines()
{
    var commandLines = new Dictionary<int, string>();

    try
    {
        using var searcher = new ManagementObjectSearcher("SELECT ProcessId, CommandLine FROM Win32_Process");
        using var results = searcher.Get();

        foreach (var item in results)
        {
            if (item is not ManagementObject mo)
            {
                continue;
            }

            if (mo["ProcessId"] is uint pid)
            {
                commandLines[(int)pid] = mo["CommandLine"]?.ToString() ?? string.Empty;
            }
        }
    }
    catch
    {
        // Si no se puede leer WMI por permisos, continuamos sin línea de comando.
    }

    return commandLines;
}

static void ShowTable(List<DevProcess> processes)
{
    Console.WriteLine();
    Console.WriteLine("=== Procesos detectados ===");

    if (processes.Count == 0)
    {
        Console.WriteLine("No se encontraron procesos de desarrollo activos.");
        return;
    }

    Console.WriteLine($"{"#",-4} {"PID",-8} {"Nombre",-25} Comando");

    for (var i = 0; i < processes.Count; i++)
    {
        var process = processes[i];
        var command = string.IsNullOrWhiteSpace(process.CommandLine) ? "(sin comando visible)" : process.CommandLine;
        Console.WriteLine($"{i + 1,-4} {process.Pid,-8} {process.Name,-25} {command}");
    }
}

static void StopProcess(DevProcess process)
{
    try
    {
        using var target = Process.GetProcessById(process.Pid);
        target.Kill(entireProcessTree: true);
        Console.WriteLine($"✅ Proceso detenido: {process.Name} (PID {process.Pid})");
    }
    catch (Exception ex)
    {
        Console.WriteLine($"❌ No se pudo detener PID {process.Pid}: {ex.Message}");
    }
}

internal sealed record DevProcess(int Pid, string Name, string CommandLine);
