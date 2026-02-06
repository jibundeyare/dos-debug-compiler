# DOS debug

This repository contains a project that aims to compile assembly code solely using tools that are shipped with vanilla MS DOS 6.21.

The `asm` directory contains assembly code and tools to compile it.

The `tools` directory contains the source of the compilation tools, written in QBasic 1.1.

## Prerequisites

- MS-DOS 6.21
- a virtual machine running MS-DOS 6.21 (VirtualBox for example)
- a blank floppy disk image that can be mounted as a loop device with the `mount` command
- unix2dos (optional but useful to convert your `asm` files Unix line endings to DOS line endings)

## The compilation tools

`mk.bat` stands for Make.
This tool is used to automate the compilation of assembly code.

`clean.bat` stands for Clean.
This tool is used to automate the process of cleaning intermediate build files when compilation is done.

`dcp.bas` stands for Debug compiler preparator.
This tool, is used for preparing `asm` files before processing them with `debug.com`.
This tool is called by `mk.bat`, you don't have to call it manualy.

`dcr.bas` stands for Debug compiler resolver.
This tool is mainly used to find memory addresses of identifiers and the length of the assembly code so `asm` files can be compiled with `debug.com`.
This tool is called by `mk.bat`, you don't have to call it manualy.

`inc.bas` stands for Include preprocessor.
This tool is used to resolve `include` directives in `asm` files.
This tool is called by `mk.bat`, you don't have to call it manualy.

## Install

This procedure will prepare a floppy disk image you can use as a working directory with a DOS virtual machine.

Clone the repository:

```
git clone https://github.com/jibundeyare/dos-debug-compiler
```

Create a blank floppy disk image:

```
cd dos-debug
dd bs=512 count=2880 if=/dev/zero of=floppy.img
mkfs.msdos floppy.img
```

Check you user name and group name:

```
uid=1000(foo) gid=984(users) groups=984(users),98(power),986(u
ucp),987(storage),998(wheel)
```

In this example the user name is `foo` and the group name is `users`.

Mount the blank floppy disk image using the user name and group name:

```bash
sudo mount -o loop -o uid=foo -o gid=users floppy.img ./floppy/
```

Copy the `tools` and the `asm` directories to the mounted floppy disk image:

```
./install.sh
```

Don't forget to unmount the floppy disk image:

```
sudo umount floppy
```

The `floppy.img` floppy disk image is ready to be used in a DOS virtual machine.

## Pre-usage check

Launch your DOS virtual machine.

In the DOS virtual machine, check that you have access to `qbasic.exe` and `debug.com`:

```
C:\> debug /?
Lance DEBUG, un utilitaire de mise au point de programmes.

DEBUG [[lecteur:][chem]fichier [param]]

 [lecteur:][chem]fichier  Programme ou fichier à tester.
 param                    Paramètres à passer au fichier lors de son chargement.

Après avoir lancé Debug, tapez ? pour afficher une liste des commandes.

C:\> qbasic /?
Lance l'environnement de programmation MS-DOS QBasic.
 
QBASIC [/B] [/EDITOR] [/G] [/H] [/MBF] [/NOHI] [[/RUN] [lecteur][chem]fichier]
 
 /B         Permet d'utiliser un écran monochrome avec adaptateur couleur.
 /EDITOR    Lance l'Editeur MS-DOS.
 /G         Active une mise à jour plus rapide d'un écran CGA.
 /H         Choisit la résolution la plus haute possible pour votre matériel.
 /MBF       Convertit les fonctions intrinsèques MKS$, MKD$, CVS et CVD
            en MKSMBF$, MKDMBF$, CVSMBF et CVDMBF, respectivement.
 /NOHI      Permet l'utilisation d'un écran qui ne gère pas la double intensité
 /RUN       Exécute un fichier programme QBasic avant de l'afficher.
 [[lecteur][chem]fichier] Spécifie le fichier programme à charger ou à exécuter.
```

Note that I have a french version but the language does not matter.

If `qbasic.exe` and `debug.com` are available, everything is in order.

## Usage

We will compile the `hello.asm` assembly code.

Launch your DOS virtual machine and wait DOS finish booting before attaching the `floppy.img` floppy disk image.

In the DOS virtual machine, compile the assembly code:

```
C:\> A:
A:\> cd dbg
A:\DBG> mk hello
clear all build files
process incluides
prepare debug code
create debug log file
        1 ficvhier(s) copié(s)
resolve debug code
compile program file
compile log: hello.log
```

This creates `hello.com` and `hello.log`.

In the DOS virtual machine, test the compiled binary:

```
A:\DBG> hello
Hello World!
```

You can use `template.asm` as a starter to create new assembly code files.

If something goes wrong, you can always have a look at the `debug.log` file wich contain the logs of the last compilation process.

You can use the cleaning script to get rid of intermediate build files:

```
A:\DBG> clean hello
clear build files for 'hello'
```

You can also run the cleaning script without any parameter to get rid of all intermediate build files:

```
A:\DBG> clean
clear all build files
```

## Recovering your files when finished working

In the host machine, mount the floppy disk image:

```
sudo mount -o loop -o uid=foo -o gid=users floppy.img ./floppy/
```

Copy whatever from `./floppy/asm` to `./asm` directory:

```
cp ./floppy/asm/MY.ASM ./asm
cp ./floppy/asm/MY.LOG ./asm
cp ./floppy/asm/MY.COM ./asm
```

Note that DOS create uppercase file names.

Unmount the floppy disk image:

```
sudo umount floppy
```

## Building the compilation tools

We will build the `dcp.bas` and `dcr.bas` compilation tools.

In the DOS virtual machine, let's test the include preprocessor first:

```
C:\> A:
A:\> cd tools
A:\TOOLS> inc-test
A:\TOOLS> qb test
Hello World!
```

If you see a `Hello World!` message, it means you've successuly build qbasic source file containing an `include` directive.

Now let's run the compilation tools build script:

```
A:\TOOLS> mktools
```

Let's test the compilation tools:

```
A:\TOOLS> qb dcp
error: one or more command line parameters are missing
usage:
qb dcp [source file] [log file] [target file] [program file]

example: in this case, 'foo.d1' is the source file, 'foo.log' is the log file, 'foo.d2' is the target file and 'foo.com' is the program file
qb dcp foo.d1 foo.log foo.d2 foo.com

A:\TOOLS> qb dcr
error: one or more command line parameters are missing

usage:
qb dcr [source file] [log file] [target file] [program file]

example: in this case, 'foo.asm' is the source file, 'debug.log' is the log file, 'debug.asm' is the target file and 'foo.com' is the final program file
qb dcr foo.asm debug.log debug.asm foo.com

```

Both tools complain about missing parameters but that means they are actualy running ok.

## Licence

GNU General Public License v3.0

