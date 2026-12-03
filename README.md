# Proyecto Final - Sistemas Operacionales

Herramientas de administración para un data center, en **Bash** y **PowerShell**, con menú interactivo en consola.
Universidad Icesi - Facultad de Ingeniería, Diseño y Ciencias Aplicadas.

Desarrollamos dos herramientas equivalentes, una para Linux (Bash) y otra para Windows (PowerShell), que le facilitan al administrador de un data center consultar usuarios, discos, archivos grandes y memoria, y hacer copias de seguridad a una memoria USB.

## Integrantes

| Persona | Nombre | Usuario GitHub | Responsabilidad |
|---|---|---|---|
| 1 | Angy Hurtado | [LissaAN1](https://github.com/LissaAN1) | Estructura, menú, opciones 1 y 2 |
| 2 | Cristina Angulo | [cristalNova](https://github.com/cristalNova) | Opciones 3 y 4 |
| 3 | Adri Jhoanny Martínez Murillo | [AdriMatinez](https://github.com/AdriMatinez) | Opción 5 y documentación |

## Opciones del menú

| # | Opción | Bash | PowerShell |
|---|---|---|---|
| 1 | Usuarios y fecha/hora de último login | `/etc/passwd` + `lastlog` (o `last`) | `Get-LocalUser` |
| 2 | Discos/filesystems con tamaño y espacio libre (bytes) | `df -B1` | `Win32_LogicalDisk` |
| 3 | 10 archivos más grandes de un disco/filesystem | `find -xdev` + `sort` + `head` | `Get-ChildItem` + `Sort-Object` |
| 4 | Memoria libre y swap en uso (bytes y %) | `/proc/meminfo` | `Win32_OperatingSystem` y `Win32_PageFileUsage` |
| 5 | Backup a USB con catálogo (nombre y fecha de modificación) | `lsblk` + `rsync`/`cp` + CSV | `Win32_LogicalDisk` + `Copy-Item` + `Export-Csv` |
| 6 | Salir | | |

### Cómo funciona cada opción

1. **Usuarios y último login.** En Bash tomamos de `/etc/passwd` solo los usuarios reales (root y los de UID >= 1000) y consultamos su último ingreso con `lastlog`. Como las versiones recientes de Ubuntu ya no traen `lastlog`, si no existe usamos `last`. En PowerShell usamos `Get-LocalUser`, que trae la propiedad `LastLogon`; si un usuario nunca ha ingresado lo indicamos.
2. **Discos y filesystems.** En Bash usamos `df -B1` para que el tamaño y el espacio libre salgan en bytes. En PowerShell consultamos `Win32_LogicalDisk`, que entrega `Size` y `FreeSpace` en bytes, y mostramos el tipo de unidad (local, USB, red, CD/DVD).
3. **Diez archivos más grandes.** Le pedimos al usuario la ruta del disco o filesystem y validamos que exista. En Bash, `find -xdev` recorre solo ese filesystem (no entra a `/proc` ni a otros discos montados), y luego ordenamos por tamaño con `sort -nr` y tomamos los primeros 10 con `head`. En PowerShell usamos `Get-ChildItem -Recurse` y `Sort-Object Length`. Siempre mostramos la ruta completa y el tamaño en bytes.
4. **Memoria libre y swap.** En Bash leemos `/proc/meminfo`: usamos `MemAvailable` como memoria libre real y calculamos el swap en uso como `SwapTotal - SwapFree`. En Windows el equivalente del swap es el archivo de paginación (*pagefile*), que consultamos con `Win32_PageFileUsage`. Mostramos todo en bytes y en porcentaje, y si no hay swap configurado mostramos 0 sin dividir por cero.
5. **Backup a USB.** El flujo es el mismo en las dos herramientas:
   1. Pedimos el directorio de origen y validamos que exista.
   2. Detectamos las memorias USB: en Linux con `lsblk` buscamos los discos con transporte `usb` y sus puntos de montaje (y en WSL las unidades montadas en `/mnt/d` a `/mnt/z`); en Windows buscamos las unidades con `DriveType = 2` (removibles).
   3. El usuario elige la USB destino de una lista que muestra el espacio libre de cada una.
   4. Validamos que el origen no contenga a la USB (si no, la copia se haría dentro de sí misma) y que haya espacio suficiente **antes** de copiar, para no dejar un backup incompleto.
   5. Creamos la carpeta `backup_<directorio>_<fecha>` en la USB y copiamos los archivos conservando su fecha de modificación (`rsync -rt` o `cp --preserve=timestamps` en Bash, `Copy-Item` en PowerShell).
   6. Generamos el catálogo `catalogo_backup.csv` dentro de esa carpeta, con la ruta de cada archivo y su fecha de última modificación.

   Ejemplo del catálogo (igual formato en Bash y PowerShell):

   ```csv
   Archivo,UltimaModificacion
   "/home/usuario/documentos/informe.pdf","2026-11-28 15:42:10"
   "/home/usuario/documentos/fotos/foto 1.jpg","2026-10-02 09:05:33"
   ```

## Estructura

```text
proyecto-final-so-datacenter-admin/
├── README.md
├── .gitattributes                   # finales de línea: LF en .sh y CRLF en .ps1
├── bash/
│   ├── admin_datacenter.sh          # menú y ciclo principal (Persona 1)
│   └── modulos/
│       ├── usuarios_discos.sh       # opciones 1 y 2 (Persona 1)
│       ├── archivos_memoria.sh      # opciones 3 y 4 (Persona 2)
│       └── backup_usb.sh            # opción 5 (Persona 3)
├── powershell/
│   ├── admin_datacenter.ps1         # menú y ciclo principal (Persona 1)
│   └── modulos/
│       ├── UsuariosDiscos.ps1       # opciones 1 y 2 (Persona 1)
│       ├── ArchivosMemoria.ps1      # opciones 3 y 4 (Persona 2)
│       └── BackupUsb.ps1            # opción 5 (Persona 3)
└── docs/
    └── PRUEBAS_OPCIONES_3_Y_4.md    # pruebas de las opciones 3 y 4 (Persona 2)
```

Separamos cada herramienta en un archivo principal (menú) y módulos por integrante. El archivo principal carga los módulos con `source` en Bash y con `.` (*dot-sourcing*) en PowerShell, así cada una pudo trabajar en sus archivos sin generar conflictos.

## Uso

Primero clonamos el repositorio:

```bash
git clone https://github.com/LissaAN1/proyecto-final-so-datacenter-admin.git
cd proyecto-final-so-datacenter-admin
```

**Bash (Linux o WSL):**

```bash
chmod +x bash/admin_datacenter.sh
./bash/admin_datacenter.sh
```

**PowerShell (Windows):**

```powershell
powershell -ExecutionPolicy Bypass -File .\powershell\admin_datacenter.ps1
```

> Para las opciones 1 y 5 puede requerirse ejecutar como administrador o con `sudo`.

### Probar la opción 5 en WSL

WSL monta las unidades de Windows al iniciar. Si la USB se conecta con WSL ya abierto, hay que montarla a mano (en este ejemplo la USB es la unidad `D:`):

```bash
sudo mkdir -p /mnt/d
sudo mount -t drvfs D: /mnt/d -o uid=$(id -u),gid=$(id -g)
```

Con `uid` y `gid` los archivos de la USB quedan a nombre de nuestro usuario. Si la montamos solo con `sudo mount`, quedan a nombre de root y Linux no nos deja cambiarles la fecha: el backup igual se hace y el catálogo guarda las fechas originales, pero los archivos copiados quedan con la fecha de la copia (el script lo avisa).

El montaje se pierde si WSL se cierra (por ejemplo al cerrar todas las terminales de Ubuntu), así que conviene dejar una terminal abierta.

En Linux con entorno gráfico la USB normalmente se monta sola en `/media/<usuario>/<nombre>`.

## Requisitos

- **Bash:** `df`, `find`, `sort`, `awk`, `lsblk` y `mountpoint` (paquetes `coreutils`, `findutils` y `util-linux`); `lastlog` o `last` para la opción 1; `rsync` es opcional (si no está, usamos `cp`).
- **PowerShell:** Windows PowerShell 5.1 o PowerShell 7 (cmdlets `Get-LocalUser` y `Get-CimInstance`).
- Una memoria USB para probar la opción 5.

## Pruebas realizadas

| Opción | Prueba | Sistema | Resultado esperado |
|---|---|---|---|
| Menú | Ingresar una opción inexistente (`9`, `abc`) | Ambos | Mensaje "Opcion no valida. Intente nuevamente." y vuelve al menú |
| 1 | Listar usuarios | Linux / Windows | Usuarios con fecha y hora de último login, o "nunca" |
| 2 | Listar discos | Linux / Windows | Cada disco con tamaño y espacio libre en bytes |
| 3 | Ruta `/home` o `C:\Users` | Linux / Windows | 10 archivos con ruta completa y tamaño en bytes |
| 3 | Ruta inexistente | Ambos | Mensaje de error y vuelve al menú |
| 4 | Consultar memoria | Linux / Windows | Memoria libre y swap/pagefile en bytes y porcentaje |
| 4 | Sistema sin swap | Linux | Swap en 0 sin errores de división |
| 5 | Backup de un directorio a la USB | Linux / WSL / Windows | Carpeta `backup_<dir>_<fecha>` con los archivos y `catalogo_backup.csv` |
| 5 | Fecha de los archivos copiados | Ambos | Conservan su fecha de modificación original |
| 5 | USB montada en WSL con `sudo mount` sin `uid` | WSL | Aviso de que no se pudo conservar la fecha; el backup y el catálogo se generan igual |
| 5 | Nombres con espacios, comas o comillas | Ambos | Se copian bien y el CSV queda bien formado |
| 5 | Directorio vacío | Ambos | Se crea el catálogo solo con el encabezado |
| 5 | Ruta de origen inexistente o vacía | Ambos | Mensaje de error y vuelve al menú |
| 5 | Sin USB conectada | Ambos | Mensaje "No se detectaron memorias USB" |
| 5 | Número de USB no válido | Ambos | Mensaje de error y vuelve al menú |
| 5 | USB sin espacio suficiente | Ambos | Mensaje con el tamaño requerido y el espacio libre; no copia nada |
| 5 | Origen que contiene a la USB (por ejemplo `/` o `E:\`) | Ambos | Mensaje de error; no copia nada |

El detalle de las pruebas de las opciones 3 y 4 está en [docs/PRUEBAS_OPCIONES_3_Y_4.md](docs/PRUEBAS_OPCIONES_3_Y_4.md).

## Flujo de trabajo en Git

- Cada integrante trabajó en su propia rama y la integró a `main` con Pull Request:
  - Persona 1: `feature/menu-usuarios-discos`
  - Persona 2: `feature/archivos-memoria`
  - Persona 3: `feature/backup-usb`
- Cada una hizo sus commits con su propia cuenta de GitHub, usando mensajes con el formato `tipo(alcance): descripción` (`feat`, `fix`, `docs`, `chore`).

## Sustentación

3 de diciembre de 2026, en la mañana.
