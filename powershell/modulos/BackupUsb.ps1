# Modulo de Persona 3: opcion 5 (backup a USB con catalogo)

function Hacer-Backup {
    Clear-Host
    Write-Host "=============================================="
    Write-Host " BACKUP DE DIRECTORIO A USB"
    Write-Host "=============================================="
    Write-Host ""

    $origen = Read-Host "Ingrese la ruta del directorio que desea respaldar"

    if ([string]::IsNullOrWhiteSpace($origen) -or -not (Test-Path -LiteralPath $origen -PathType Container)) {
        Write-Host ""
        Write-Host "Error: la ruta de origen no existe o no es un directorio."
        Pausar
        return
    }

    # En Windows las memorias USB aparecen como unidades removibles (DriveType = 2).
    # Filtramos las que tienen tamano para descartar lectores de tarjeta vacios.
    $usbDetectadas = @(Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DriveType -eq 2 -and $_.DeviceID -and $_.Size })

    if ($usbDetectadas.Count -eq 0) {
        Write-Host ""
        Write-Host "No se detectaron memorias USB. Conecte una USB e intente de nuevo."
        Pausar
        return
    }

    Write-Host ""
    Write-Host "Memorias USB detectadas:"
    Write-Host "----------------------------------------------"

    for ($i = 0; $i -lt $usbDetectadas.Count; $i++) {
        $usb = $usbDetectadas[$i]
        Write-Host "$($i + 1). Unidad: $($usb.DeviceID) - Nombre: $($usb.VolumeName) - Libre: $($usb.FreeSpace) bytes"
    }

    Write-Host "----------------------------------------------"
    $seleccion = Read-Host "Seleccione el numero de la USB destino"

    if (-not ($seleccion -as [int]) -or [int]$seleccion -lt 1 -or [int]$seleccion -gt $usbDetectadas.Count) {
        Write-Host ""
        Write-Host "Error: seleccion de USB no valida."
        Pausar
        return
    }

    $usbDestino = $usbDetectadas[[int]$seleccion - 1]
    $destinoBase = "$($usbDestino.DeviceID)\"

    # Si la USB esta dentro del directorio de origen (por ejemplo origen "E:\" siendo E: la USB),
    # el backup se copiaria dentro de si mismo, asi que no lo permitimos.
    $origenReal = (Resolve-Path -LiteralPath $origen).ProviderPath.TrimEnd('\')
    $destinoReal = $destinoBase.TrimEnd('\')

    if ($destinoReal -eq $origenReal -or $destinoReal.StartsWith("$origenReal\", [StringComparison]::OrdinalIgnoreCase)) {
        Write-Host ""
        Write-Host "Error: la USB destino esta dentro del directorio de origen."
        Write-Host "Elija un directorio de origen que no contenga a la USB."
        Pausar
        return
    }

    $tamanoOrigen = (Get-ChildItem -LiteralPath $origen -Recurse -File -Force -ErrorAction SilentlyContinue |
        Measure-Object -Property Length -Sum).Sum

    if ($null -eq $tamanoOrigen) {
        $tamanoOrigen = 0
    }

    # Validamos el espacio antes de copiar para no dejar un backup incompleto.
    if ([int64]$usbDestino.FreeSpace -lt [int64]$tamanoOrigen) {
        Write-Host ""
        Write-Host "Error: la USB no tiene espacio libre suficiente."
        Write-Host "Tamano aproximado del directorio: $tamanoOrigen bytes"
        Write-Host "Espacio libre en USB: $($usbDestino.FreeSpace) bytes"
        Pausar
        return
    }

    $fecha = Get-Date -Format "yyyy-MM-dd_HH-mm-ss"

    # Quitamos caracteres no validos en nombres de carpeta (por ejemplo si el origen es "C:\").
    $nombreOrigen = (Split-Path -Path $origenReal -Leaf) -replace '[\\/:*?"<>|]', ''

    if ([string]::IsNullOrWhiteSpace($nombreOrigen)) {
        $nombreOrigen = "Directorio"
    }

    $carpetaBackup = Join-Path $destinoBase "backup_${nombreOrigen}_$fecha"

    try {
        New-Item -Path $carpetaBackup -ItemType Directory -Force -ErrorAction Stop | Out-Null

        Write-Host ""
        Write-Host "Copiando archivos a la USB..."
        Write-Host "Origen: $origenReal"
        Write-Host "Destino: $carpetaBackup"
        Write-Host ""

        # Copy-Item conserva la fecha de ultima modificacion de cada archivo.
        Get-ChildItem -LiteralPath $origenReal -Force |
            Copy-Item -Destination $carpetaBackup -Recurse -Force -ErrorAction Stop

        # Catalogo: ruta completa de cada archivo y su fecha de ultima modificacion,
        # con las mismas columnas y formato de fecha que la version en Bash.
        $catalogo = Join-Path $carpetaBackup "catalogo_backup.csv"

        $archivosCatalogo = @(Get-ChildItem -LiteralPath $origenReal -Recurse -File -Force -ErrorAction SilentlyContinue |
            Select-Object @{ Name = "Archivo"; Expression = { $_.FullName } },
                          @{ Name = "UltimaModificacion"; Expression = { $_.LastWriteTime.ToString("yyyy-MM-dd HH:mm:ss") } })

        if ($archivosCatalogo.Count -gt 0) {
            $archivosCatalogo | Export-Csv -LiteralPath $catalogo -NoTypeInformation -Encoding UTF8
        }
        else {
            Set-Content -LiteralPath $catalogo -Value '"Archivo","UltimaModificacion"' -Encoding UTF8
        }

        Write-Host "Backup realizado correctamente en la memoria USB."
        Write-Host "Archivos respaldados: $($archivosCatalogo.Count)"
        Write-Host "Carpeta del backup: $carpetaBackup"
        Write-Host "Catalogo generado: $catalogo"
    }
    catch {
        Write-Host ""
        Write-Host "Error al realizar el backup."
        Write-Host "Detalle: $_"
    }

    Pausar
}
