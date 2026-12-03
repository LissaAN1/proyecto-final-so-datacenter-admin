# Modulo de Persona 2: opciones 3 (10 archivos mas grandes) y 4 (memoria libre y swap)

mostrar_archivos_grandes() {
    clear
    echo "=============================================="
    echo " 10 ARCHIVOS MAS GRANDES"
    echo "=============================================="
    echo ""

    read -r -p "Ingrese la ruta o filesystem a analizar: " ruta

    if [ ! -d "$ruta" ]; then
        echo ""
        echo "Error: la ruta ingresada no existe o no es un directorio."
        pausar
        return
    fi

    echo ""
    echo "Buscando archivos grandes..."
    echo "Esto puede tardar dependiendo del tamano de la ruta."
    echo ""

    # -xdev hace que find se quede en el filesystem indicado y no entre a otros
    # montados dentro de el (por ejemplo /proc, /sys o /mnt/c en WSL).
    archivos=$(find "$ruta" -xdev -type f -printf "%s|%p\n" 2>/dev/null | sort -nr | head -10)

    if [ -z "$archivos" ]; then
        echo "No se encontraron archivos en la ruta especificada."
    else
        echo "Los 10 archivos mas grandes encontrados son:"
        echo "----------------------------------------------"

        echo "$archivos" | while IFS="|" read -r tamano archivo; do
            echo "Archivo: $archivo"
            echo "Tamano: $tamano bytes"
            echo "----------------------------------------------"
        done
    fi

    pausar
}

mostrar_memoria_swap() {
    clear
    echo "=============================================="
    echo " MEMORIA LIBRE Y SWAP EN USO"
    echo "=============================================="
    echo ""

    if [ ! -r /proc/meminfo ]; then
        echo "Error: no se pudo leer la informacion de memoria del sistema."
        pausar
        return
    fi

    memoria_total_kb=$(awk '/^MemTotal:/ {print $2}' /proc/meminfo)
    memoria_libre_kb=$(awk '/^MemAvailable:/ {print $2}' /proc/meminfo)

    if [ -z "$memoria_libre_kb" ]; then
        memoria_libre_kb=$(awk '/^MemFree:/ {print $2}' /proc/meminfo)
    fi

    swap_total_kb=$(awk '/^SwapTotal:/ {print $2}' /proc/meminfo)
    swap_libre_kb=$(awk '/^SwapFree:/ {print $2}' /proc/meminfo)

    memoria_total_bytes=$((memoria_total_kb * 1024))
    memoria_libre_bytes=$((memoria_libre_kb * 1024))
    swap_total_bytes=$((swap_total_kb * 1024))
    swap_libre_bytes=$((swap_libre_kb * 1024))
    swap_usado_bytes=$((swap_total_bytes - swap_libre_bytes))

    if [ "$memoria_total_bytes" -gt 0 ]; then
        porcentaje_memoria_libre=$(awk "BEGIN {printf \"%.2f\", ($memoria_libre_bytes / $memoria_total_bytes) * 100}")
    else
        porcentaje_memoria_libre="0.00"
    fi

    if [ "$swap_total_bytes" -gt 0 ]; then
        porcentaje_swap=$(awk "BEGIN {printf \"%.2f\", ($swap_usado_bytes / $swap_total_bytes) * 100}")
    else
        porcentaje_swap="0.00"
    fi

    echo "Memoria total: $memoria_total_bytes bytes"
    echo "Memoria libre: $memoria_libre_bytes bytes"
    echo "Porcentaje de memoria libre: $porcentaje_memoria_libre %"
    echo ""
    echo "Swap total: $swap_total_bytes bytes"
    echo "Swap en uso: $swap_usado_bytes bytes"
    echo "Porcentaje de swap en uso: $porcentaje_swap %"

    pausar
}
