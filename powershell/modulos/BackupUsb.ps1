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

    Pausar
}
