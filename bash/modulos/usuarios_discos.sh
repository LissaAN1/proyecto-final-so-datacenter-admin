# Modulo de Persona 1: opciones 1 (usuarios y ultimo login) y 2 (discos y filesystems)

mostrar_usuarios() {
    clear
    echo "=============================================="
    echo " USUARIOS DEL SISTEMA Y ULTIMO LOGIN"
    echo "=============================================="
    echo ""

    # Solo usuarios reales: root (UID 0) y usuarios normales (UID >= 1000)
    usuarios=$(awk -F: '$3 == 0 || ($3 >= 1000 && $3 < 65534) {print $1}' /etc/passwd)

    if command -v lastlog >/dev/null 2>&1; then
        lastlog | head -1
        for usuario in $usuarios; do
            lastlog -u "$usuario" | tail -n +2
        done
    elif command -v last >/dev/null 2>&1; then
        # Ubuntu 24.04 y otras distribuciones recientes ya no traen lastlog.
        # En ese caso usamos last, que lee el historial de ingresos de /var/log/wtmp.
        printf "%-20s %s\n" "Usuario" "Ultimo login"
        for usuario in $usuarios; do
            ultimo_login=$(last -F -w -n 1 "$usuario" 2>/dev/null |
                grep -oE '[A-Z][a-z]{2} [A-Z][a-z]{2} +[0-9]+ [0-9:]{8} [0-9]{4}' | head -1)

            if [ -z "$ultimo_login" ]; then
                ultimo_login="Nunca ha iniciado sesion"
            fi

            printf "%-20s %s\n" "$usuario" "$ultimo_login"
        done
    else
        echo "Los comandos lastlog y last no estan disponibles en este sistema."
        echo ""
        echo "Usuarios encontrados en /etc/passwd:"
        echo "$usuarios"
    fi

    pausar
}

mostrar_discos() {
    clear
    echo "=============================================="
    echo " DISCOS / FILESYSTEMS CONECTADOS"
    echo "=============================================="
    echo ""

    if command -v df >/dev/null 2>&1; then
        df -B1 --output=source,target,size,avail
    else
        echo "Error: el comando df no esta disponible en este sistema."
    fi

    pausar
}
