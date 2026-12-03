# Modulo de Persona 3: opcion 5 (backup a USB con catalogo)

# Devuelve, una por linea, las rutas donde hay memorias USB montadas.
obtener_usb_montadas() {
    {
        # En Linux normal se detectan memorias USB por el transporte "usb".
        if command -v lsblk >/dev/null 2>&1; then
            while IFS= read -r disco_usb; do
                # En modo -r lsblk escapa los espacios como \x20 (por ejemplo
                # /media/usuario/MI\x20USB), por eso decodificamos con printf %b.
                lsblk -nrpo MOUNTPOINT "$disco_usb" 2>/dev/null | awk 'NF {print}' |
                    while IFS= read -r punto_montaje; do
                        printf '%b\n' "$punto_montaje"
                    done
            done < <(lsblk -nrpo NAME,TRAN,TYPE 2>/dev/null | awk '$2 == "usb" && ($3 == "disk" || $3 == "part") {print $1}')
        fi

        # En WSL la USB de Windows suele aparecer como una unidad montada, por ejemplo /mnt/d.
        if grep -qi microsoft /proc/version 2>/dev/null; then
            for punto_montaje in /mnt/[d-z]; do
                if [ -d "$punto_montaje" ] && mountpoint -q "$punto_montaje"; then
                    echo "$punto_montaje"
                fi
            done
        fi
    } | sort -u
}

hacer_backup() {
    clear
    echo "=============================================="
    echo " BACKUP DE DIRECTORIO A USB"
    echo "=============================================="
    echo ""

    read -r -p "Ingrese la ruta del directorio que desea respaldar: " origen

    if [ ! -d "$origen" ]; then
        echo ""
        echo "Error: la ruta de origen no existe o no es un directorio."
        pausar
        return
    fi

    mapfile -t usb_montadas < <(obtener_usb_montadas)

    if [ "${#usb_montadas[@]}" -eq 0 ]; then
        echo ""
        echo "No se detectaron memorias USB montadas."
        echo "Conecte y monte una USB, luego intente de nuevo."
        pausar
        return
    fi

    echo ""
    echo "Memorias USB montadas detectadas:"
    echo "----------------------------------------------"

    for i in "${!usb_montadas[@]}"; do
        libre=$(df -B1 --output=avail "${usb_montadas[$i]}" 2>/dev/null | tail -1 | tr -d ' ')
        echo "$((i + 1)). ${usb_montadas[$i]} - Libre: $libre bytes"
    done

    echo "----------------------------------------------"
    read -r -p "Seleccione el numero de la USB destino: " seleccion

    if ! [[ "$seleccion" =~ ^[0-9]+$ ]] || [ "$seleccion" -lt 1 ] || [ "$seleccion" -gt "${#usb_montadas[@]}" ]; then
        echo ""
        echo "Error: seleccion de USB no valida."
        pausar
        return
    fi

    destino_base="${usb_montadas[$((seleccion - 1))]}"
    tamano_origen=$(find "$origen" -type f -printf "%s\n" 2>/dev/null | awk '{s += $1} END {print s + 0}')
    espacio_libre=$(df -B1 --output=avail "$destino_base" 2>/dev/null | tail -1 | tr -d ' ')

    # Si df falla no tenemos un numero para comparar, asi que no seguimos.
    if ! [[ "$espacio_libre" =~ ^[0-9]+$ ]]; then
        echo ""
        echo "Error: no se pudo obtener el espacio libre de la USB."
        pausar
        return
    fi

    # Validamos el espacio antes de copiar para no dejar un backup incompleto.
    if [ "$espacio_libre" -lt "$tamano_origen" ]; then
        echo ""
        echo "Error: la USB no tiene espacio libre suficiente."
        echo "Tamano aproximado del directorio: $tamano_origen bytes"
        echo "Espacio libre en USB: $espacio_libre bytes"
        pausar
        return
    fi

    pausar
}
