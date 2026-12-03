# Modulo de Persona 2: opciones 3 (10 archivos mas grandes) y 4 (memoria libre y swap)

function Mostrar-ArchivosGrandes {
    Clear-Host
    Write-Host "=============================================="
    Write-Host " 10 ARCHIVOS MAS GRANDES"
    Write-Host "=============================================="
    Write-Host ""

    $ruta = Read-Host "Ingrese la ruta o disco a analizar. Ejemplo: C:\ o C:\Users"

    if (-not (Test-Path -LiteralPath $ruta -PathType Container)) {
        Write-Host ""
        Write-Host "Error: la ruta ingresada no existe o no es un directorio."
        Pausar
        return
    }

    Write-Host ""
    Write-Host "Buscando archivos grandes..."
    Write-Host "Esto puede tardar dependiendo del tamano de la ruta."
    Write-Host ""

    try {
        $archivos = @(Get-ChildItem -LiteralPath $ruta -Recurse -File -Force -ErrorAction SilentlyContinue |
            Sort-Object Length -Descending |
            Select-Object -First 10 FullName, Length)

        if ($archivos.Count -eq 0) {
            Write-Host "No se encontraron archivos en la ruta especificada."
        }
        else {
            Write-Host "Los 10 archivos mas grandes encontrados son:"
            Write-Host "----------------------------------------------"

            foreach ($archivo in $archivos) {
                Write-Host "Archivo: $($archivo.FullName)"
                Write-Host "Tamano: $($archivo.Length) bytes"
                Write-Host "----------------------------------------------"
            }
        }
    }
    catch {
        Write-Host "Error al buscar los archivos."
        Write-Host "Detalle: $_"
    }

    Pausar
}

function Mostrar-MemoriaSwap {
    Clear-Host
    Write-Host "=============================================="
    Write-Host " MEMORIA LIBRE Y SWAP EN USO"
    Write-Host "=============================================="
    Write-Host ""

    try {
        $sistema = Get-CimInstance Win32_OperatingSystem

        $memoriaLibreBytes = [int64]$sistema.FreePhysicalMemory * 1024
        $memoriaTotalBytes = [int64]$sistema.TotalVisibleMemorySize * 1024
        $porcentajeMemoriaLibre = [math]::Round(($memoriaLibreBytes / $memoriaTotalBytes) * 100, 2)

        Write-Host "Memoria fisica total: $memoriaTotalBytes bytes"
        Write-Host "Memoria fisica libre: $memoriaLibreBytes bytes"
        Write-Host "Porcentaje de memoria fisica libre: $porcentajeMemoriaLibre %"
        Write-Host ""

        $pagefiles = @(Get-CimInstance Win32_PageFileUsage)

        if ($pagefiles.Count -eq 0) {
            Write-Host "No se encontro informacion del archivo de paginacion."
        }
        else {
            $swapTotalMB = 0
            $swapUsadoMB = 0

            foreach ($pagefile in $pagefiles) {
                $swapTotalMB += $pagefile.AllocatedBaseSize
                $swapUsadoMB += $pagefile.CurrentUsage
            }

            $swapTotalBytes = [int64]$swapTotalMB * 1024 * 1024
            $swapUsadoBytes = [int64]$swapUsadoMB * 1024 * 1024

            if ($swapTotalBytes -gt 0) {
                $porcentajeSwap = [math]::Round(($swapUsadoBytes / $swapTotalBytes) * 100, 2)
            }
            else {
                $porcentajeSwap = 0
            }

            Write-Host "Swap/Pagefile total: $swapTotalBytes bytes"
            Write-Host "Swap/Pagefile en uso: $swapUsadoBytes bytes"
            Write-Host "Porcentaje de swap/pagefile en uso: $porcentajeSwap %"
        }
    }
    catch {
        Write-Host "Error al obtener informacion de memoria y swap."
        Write-Host "Detalle: $_"
    }

    Pausar
}
