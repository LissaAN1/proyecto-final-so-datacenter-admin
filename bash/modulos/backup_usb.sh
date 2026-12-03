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

    # Si la USB esta dentro del directorio de origen (por ejemplo origen "/" o "/mnt"),
    # el backup se copiaria dentro de si mismo sin fin, asi que no lo permitimos.
    origen_real=$(realpath "$origen")
    destino_real=$(realpath "$destino_base")

    if [ "$origen_real" = "/" ] || [ "$destino_real" = "$origen_real" ] || [[ "$destino_real" == "$origen_real/"* ]]; then
        echo ""
        echo "Error: la USB destino esta dentro del directorio de origen."
        echo "Elija un directorio de origen que no contenga a la USB."
        pausar
        return
    fi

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

    fecha=$(date +"%Y-%m-%d_%H-%M-%S")
    nombre_origen=$(basename "$origen_real")

    if [ -z "$nombre_origen" ] || [ "$nombre_origen" = "/" ]; then
        nombre_origen="Directorio"
    fi

    carpeta_backup="$destino_base/backup_${nombre_origen}_$fecha"

    if ! mkdir -p "$carpeta_backup"; then
        echo ""
        echo "Error: no se pudo crear la carpeta del backup en la USB."
        pausar
        return
    fi

    echo ""
    echo "Copiando archivos a la USB..."
    echo "Origen: $origen"
    echo "Destino: $carpeta_backup"
    echo ""

    # Conservamos la fecha de modificacion de los archivos (-t en rsync,
    # --preserve=timestamps en cp). No copiamos permisos ni dueno porque las
    # USB suelen estar en FAT32/exFAT, que no los soportan.
    #
    # Si la USB esta montada a nombre de otro usuario (por ejemplo con "sudo mount"
    # sin uid), Linux no nos deja cambiar la fecha de los archivos copiados. En ese
    # caso repetimos la copia sin conservar fechas y avisamos; el catalogo igual
    # guarda las fechas originales porque las toma del directorio de origen.
    fechas_conservadas=1

    if command -v rsync >/dev/null 2>&1; then
        if ! rsync -rt --no-perms --no-owner --no-group --omit-dir-times "$origen/" "$carpeta_backup/" 2>/dev/null; then
            fechas_conservadas=0
            rsync -r --no-perms --no-owner --no-group --omit-dir-times "$origen/" "$carpeta_backup/"
        fi
        resultado_copia=$?
    else
        if ! cp -R --preserve=timestamps "$origen/." "$carpeta_backup/" 2>/dev/null; then
            fechas_conservadas=0
            cp -R "$origen/." "$carpeta_backup/"
        fi
        resultado_copia=$?
    fi

    if [ "$fechas_conservadas" -eq 0 ] && [ "$resultado_copia" -eq 0 ]; then
        echo "Aviso: no se pudo conservar la fecha de modificacion en la USB"
        echo "(la USB esta montada a nombre de otro usuario). Los archivos se copiaron"
        echo "y el catalogo guarda las fechas originales."
        echo ""
    fi

    if [ "$resultado_copia" -ne 0 ]; then
        echo "Error: ocurrio un problema al copiar los archivos."
        pausar
        return
    fi

    # Catalogo: ruta completa de cada archivo y su fecha de ultima modificacion.
    # Escapamos las comillas dobles del nombre (regla de CSV) y quitamos las
    # fracciones de segundo que entrega find.
    catalogo="$carpeta_backup/catalogo_backup.csv"

    echo "Archivo,UltimaModificacion" > "$catalogo"
    find "$origen_real" -type f -printf "%p\t%TY-%Tm-%Td %TH:%TM:%TS\n" 2>/dev/null |
        awk -F'\t' '{
            gsub(/"/, "\"\"", $1)
            sub(/\.[0-9]+$/, "", $2)
            printf "\"%s\",\"%s\"\n", $1, $2
        }' >> "$catalogo"

    total_archivos=$(($(wc -l < "$catalogo") - 1))

    echo ""
    echo "Backup realizado correctamente en la memoria USB."
    echo "Archivos respaldados: $total_archivos"
    echo "Carpeta del backup: $carpeta_backup"
    echo "Catalogo generado: $catalogo"

    pausar
}
