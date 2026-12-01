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

    pausar
}