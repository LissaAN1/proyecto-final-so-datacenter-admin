# Pruebas de las opciones 3 y 4

| Prueba | Sistema | Resultado esperado |
|---|---|---|
| Opción 3 con `/home` | Linux | 10 archivos con ruta completa y tamaño en bytes |
| Opción 3 con `C:\Users` | Windows | 10 archivos con ruta completa y tamaño en bytes |
| Opción 3 con ruta inexistente | Ambos | Mensaje de error y vuelve al menú |
| Opción 4 | Linux | Memoria libre y swap en bytes y porcentaje |
| Opción 4 | Windows | Memoria libre y pagefile en bytes y porcentaje |
| Opción 4 sin swap configurado | Linux | Swap en 0 sin errores de división |