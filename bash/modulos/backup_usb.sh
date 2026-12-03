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
